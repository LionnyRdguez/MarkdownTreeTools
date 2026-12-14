BeforeAll {
    $script:ProductionScript = 'C:\Users\LIONNY\Scripts\MarkdownMerger.ps1'
    $script:WindowsPowerShell = Join-Path `
        $env:WINDIR `
        'System32\WindowsPowerShell\v1.0\powershell.exe'

    $script:TestUtf8 = [System.Text.UTF8Encoding]::new($false)
    $script:TestUtf8Strict = [System.Text.UTF8Encoding]::new($false, $true)

    if (-not (Test-Path -LiteralPath $script:ProductionScript -PathType Leaf)) {
        throw "Production script was not found: $script:ProductionScript"
    }

    if (-not (Test-Path -LiteralPath $script:WindowsPowerShell -PathType Leaf)) {
        throw "Windows PowerShell 5.1 was not found: $script:WindowsPowerShell"
    }

    function ConvertTo-WindowsProcessArgument {
        param(
            [Parameter(Mandatory = $true)]
            [AllowEmptyString()]
            [string]$Value
        )

        $builder = [System.Text.StringBuilder]::new()
        [void]$builder.Append('"')

        $backslashCount = 0

        foreach ($character in $Value.ToCharArray()) {
            if ($character -eq '\') {
                $backslashCount++
                continue
            }

            if ($character -eq '"') {
                [void]$builder.Append(('\' * ((2 * $backslashCount) + 1)))
                [void]$builder.Append('"')
                $backslashCount = 0
                continue
            }

            if ($backslashCount -gt 0) {
                [void]$builder.Append(('\' * $backslashCount))
                $backslashCount = 0
            }

            [void]$builder.Append($character)
        }

        if ($backslashCount -gt 0) {
            [void]$builder.Append(('\' * (2 * $backslashCount)))
        }

        [void]$builder.Append('"')
        return $builder.ToString()
    }

    function Invoke-MergerProcess {
        param(
            [Parameter(Mandatory = $true)]
            [AllowEmptyCollection()]
            [AllowEmptyString()]
            [string[]]$Arguments,

            [Parameter(Mandatory = $true)]
            [string]$WorkingDirectory
        )

        if (-not (Test-Path -LiteralPath $WorkingDirectory -PathType Container)) {
            throw "Working directory does not exist: $WorkingDirectory"
        }

        $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
        $startInfo.FileName = $script:WindowsPowerShell
        $startInfo.WorkingDirectory = $WorkingDirectory
        $startInfo.UseShellExecute = $false
        $startInfo.CreateNoWindow = $true
        $startInfo.RedirectStandardOutput = $true
        $startInfo.RedirectStandardError = $true

        $commandArguments = @(
            '-NoLogo'
            '-NoProfile'
            '-NonInteractive'
            '-ExecutionPolicy'
            'Bypass'
            '-File'
            (ConvertTo-WindowsProcessArgument -Value $script:ProductionScript)
        )

        foreach ($argument in $Arguments) {
            $commandArguments += ConvertTo-WindowsProcessArgument -Value $argument
        }

        $startInfo.Arguments = $commandArguments -join ' '

        $process = [System.Diagnostics.Process]::new()

        try {
            $process.StartInfo = $startInfo

            if (-not $process.Start()) {
                throw 'Could not start the MarkdownMerger process.'
            }

            $stdoutTask = $process.StandardOutput.ReadToEndAsync()
            $stderrTask = $process.StandardError.ReadToEndAsync()

            $process.WaitForExit()

            return [PSCustomObject]@{
                ExitCode       = $process.ExitCode
                StandardOutput = $stdoutTask.GetAwaiter().GetResult()
                StandardError  = $stderrTask.GetAwaiter().GetResult()
            }
        }
        finally {
            $process.Dispose()
        }
    }

    function New-TestMarkdownFile {
        param(
            [Parameter(Mandatory = $true)]
            [string]$Path,

            [Parameter(Mandatory = $true)]
            [AllowEmptyString()]
            [string]$Content
        )

        $parent = [System.IO.Path]::GetDirectoryName($Path)

        if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
            [void][System.IO.Directory]::CreateDirectory($parent)
        }

        [System.IO.File]::WriteAllText(
            $Path,
            $Content,
            $script:TestUtf8
        )
    }

    function Read-TestMarkdownOutput {
        param([Parameter(Mandatory = $true)][string]$Path)

        $bytes = [System.IO.File]::ReadAllBytes($Path)

        $hasBom = (
            $bytes.Length -ge 3 -and
            $bytes[0] -eq 0xEF -and
            $bytes[1] -eq 0xBB -and
            $bytes[2] -eq 0xBF
        )

        return [PSCustomObject]@{
            Bytes  = $bytes
            HasBom = $hasBom
            Text   = $script:TestUtf8Strict.GetString($bytes)
        }
    }

    function Get-TestSourceMetadataPaths {
        param([Parameter(Mandatory = $true)][string]$Document)

        $metadataLines = @(
            $Document -split "`r?`n" |
                Where-Object { $_.StartsWith('SOURCE: ') }
        )

        foreach ($line in $metadataLines) {
            $json = $line.Substring('SOURCE: '.Length)
            $record = $json | ConvertFrom-Json
            $record.path
        }
    }
}

Describe 'MarkdownMerger content integrity integration' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.Content Integrity Tests." + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)
    }

    AfterEach {
        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'preserves Unicode and original line endings without modifying the source file' {
        $sourceDirectory = Join-Path $script:TestRoot 'line-endings-source'
        $sourceFile = Join-Path $sourceDirectory 'unicode.md'

        $payload = "First line`r`nSecond line`r`nÚltima línea – café – 雪"

        New-TestMarkdownFile -Path $sourceFile -Content $payload

        $originalHash = (Get-FileHash -LiteralPath $sourceFile -Algorithm SHA256).Hash
        $originalBytes = [System.IO.File]::ReadAllBytes($sourceFile)

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Files included: 1'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'line-endings-source Markdown Merged') `
            'line-endings-source Context.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.HasBom | Should -BeFalse

        $document.Text.Contains($payload) | Should -BeTrue

        $document.Text.Contains(
            "Última línea – café – 雪`n`n" + ('=' * 60)
        ) | Should -BeTrue

        [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($sourceFile)) |
            Should -Be ([Convert]::ToBase64String($originalBytes))

        (Get-FileHash -LiteralPath $sourceFile -Algorithm SHA256).Hash |
            Should -Be $originalHash
    }

    It 'includes an empty Markdown file and produces valid segment boundaries' {
        $sourceDirectory = Join-Path $script:TestRoot 'empty-file-source'
        $sourceFile = Join-Path $sourceDirectory 'empty.md'

        New-TestMarkdownFile -Path $sourceFile -Content ''

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Files included: 1'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'empty-file-source Markdown Merged') `
            'empty-file-source Context.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.HasBom | Should -BeFalse
        $document.Text | Should -Match 'SOURCE: \{"path":"empty\.md"\}'
        $document.Text | Should -Match 'MARKDOWNMERGER - BEGIN FILE 000001'
        $document.Text | Should -Match 'MARKDOWNMERGER - END FILE 000001'

        $document.Text.Contains(
            "`n`n`n`n" + ('=' * 60)
        ) | Should -BeTrue

        $document.Text | Should -Match 'Files included: 1'
        $document.Text | Should -Match 'Collection status: COMPLETE'
    }

    It 'preserves content larger than multiple internal stream buffers' {
        $sourceDirectory = Join-Path $script:TestRoot 'large-file-source'
        $sourceFile = Join-Path $sourceDirectory 'large.md'

        # 200,000 ASCII characters exceed three 65,536-byte buffers.
        $payload = '0123456789ABCDEF' * 12500

        $payload.Length | Should -Be 200000

        New-TestMarkdownFile -Path $sourceFile -Content $payload

        $originalHash = (Get-FileHash -LiteralPath $sourceFile -Algorithm SHA256).Hash

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Files included: 1'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'large-file-source Markdown Merged') `
            'large-file-source Context.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.HasBom | Should -BeFalse
        $document.Text.Contains($payload) | Should -BeTrue

        (Get-FileHash -LiteralPath $sourceFile -Algorithm SHA256).Hash |
            Should -Be $originalHash

        $document.Text | Should -Match 'MARKDOWNMERGER - BEGIN FILE 000001'
        $document.Text | Should -Match 'MARKDOWNMERGER - END FILE 000001'
    }

    It 'preserves Unicode and spaces in relative paths and quoted content' {
        $sourceDirectory = Join-Path $script:TestRoot 'json-source'

        $relativeDirectory = 'folder café'
        $fileName = 'guide v1 雪.md'
        $relativePath = $relativeDirectory + '/' + $fileName

        $sourceFile = Join-Path `
            (Join-Path $sourceDirectory $relativeDirectory) `
            $fileName

        New-TestMarkdownFile `
            -Path $sourceFile `
            -Content 'Content with "quoted text" from a Unicode path.'

        $result = Invoke-MergerProcess `
            -Arguments @('--tree', $sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Files included: 1'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'json-source Markdown Merged') `
            'json-source Context_Tree.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $paths = @(Get-TestSourceMetadataPaths -Document $document.Text)

        $paths.Count | Should -Be 1
        $paths[0] | Should -Be $relativePath

        $document.Text | Should -Match 'Content with "quoted text" from a Unicode path\.'

        $document.Text |
            Should -Not -Match ([regex]::Escape($sourceDirectory))
    }

    It 'sorts relative paths according to UTF-8 byte ordering' {
        $sourceDirectory = Join-Path $script:TestRoot 'sorting-source'

        $fileNames = @(
            'éclair.md'
            'z.md'
            'a2.md'
            'A.md'
            '2.md'
            '10.md'
        )

        foreach ($fileName in $fileNames) {
            $marker = 'CONTENT MARKER: ' + $fileName

            New-TestMarkdownFile `
                -Path (Join-Path $sourceDirectory $fileName) `
                -Content $marker
        }

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Files included: 6'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'sorting-source Markdown Merged') `
            'sorting-source Context.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $actualPaths = @(Get-TestSourceMetadataPaths -Document $document.Text)

        $expectedPaths = @(
            '10.md'
            '2.md'
            'A.md'
            'a2.md'
            'z.md'
            'éclair.md'
        )

        $actualPaths.Count | Should -Be $expectedPaths.Count

        ($actualPaths -join '|') |
            Should -Be ($expectedPaths -join '|')

        for ($index = 0; $index -lt $expectedPaths.Count; $index++) {
            $document.Text |
                Should -Match ('MARKDOWNMERGER - BEGIN FILE ' + ($index + 1).ToString('D6'))
        }

        $document.HasBom | Should -BeFalse
        $document.Text | Should -Match 'Collection status: COMPLETE'
    }
}
