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

        return [PSCustomObject]@{
            HasBom = (
                $bytes.Length -ge 3 -and
                $bytes[0] -eq 0xEF -and
                $bytes[1] -eq 0xBB -and
                $bytes[2] -eq 0xBF
            )
            Text = $script:TestUtf8Strict.GetString($bytes)
        }
    }

    function Open-TestExclusiveFileLock {
        param([Parameter(Mandatory = $true)][string]$Path)

        return [System.IO.File]::Open(
            $Path,
            [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::ReadWrite,
            [System.IO.FileShare]::None
        )
    }
}

Describe 'MarkdownMerger continue mode integration' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.Continue Mode Tests." + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)
    }

    AfterEach {
        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'terminates with exit code 2 when a source file is locked in strict mode' {
        $sourceDirectory = Join-Path $script:TestRoot 'strict-source'
        $blockedFile = Join-Path $sourceDirectory 'blocked.md'

        New-TestMarkdownFile `
            -Path $blockedFile `
            -Content 'Content that cannot be read.'

        $lock = Open-TestExclusiveFileLock -Path $blockedFile

        try {
            $result = Invoke-MergerProcess `
                -Arguments @($sourceDirectory) `
                -WorkingDirectory $script:TestRoot
        }
        finally {
            $lock.Dispose()
        }

        $result.ExitCode | Should -Be 2
        $result.StandardError | Should -Match 'Error:'
        $result.StandardError | Should -Match 'blocked\.md'

        $outputDirectory = Join-Path `
            $sourceDirectory `
            'strict-source Markdown Merged'

        (Test-Path -LiteralPath $outputDirectory) |
            Should -BeFalse

        (Test-Path -LiteralPath $blockedFile -PathType Leaf) |
            Should -BeTrue
    }

    It 'skips a locked file and includes readable files in continue mode' {
        $sourceDirectory = Join-Path $script:TestRoot 'partial-source'

        $blockedFile = Join-Path $sourceDirectory 'blocked.md'
        $validFile = Join-Path $sourceDirectory 'valid.md'

        New-TestMarkdownFile `
            -Path $blockedFile `
            -Content 'This content must be excluded.'

        New-TestMarkdownFile `
            -Path $validFile `
            -Content 'This content must be included.'

        $lock = Open-TestExclusiveFileLock -Path $blockedFile

        try {
            $result = Invoke-MergerProcess `
                -Arguments @('--continue', $sourceDirectory) `
                -WorkingDirectory $script:TestRoot
        }
        finally {
            $lock.Dispose()
        }

        $result.ExitCode | Should -Be 1
        $result.StandardOutput |
            Should -Match 'Collection completed with warnings\.'
        $result.StandardOutput | Should -Match 'Files included: 1'
        $result.StandardOutput | Should -Match 'Files skipped: 1'
        $result.StandardOutput | Should -Match 'Collection status: PARTIAL'

        $result.StandardError |
            Should -Match 'Warning: skipped file: blocked\.md'

        $outputDirectory = Join-Path `
            $sourceDirectory `
            'partial-source Markdown Merged'

        $outputFile = Join-Path $outputDirectory 'partial-source Context.md'

        Test-Path -LiteralPath $outputFile -PathType Leaf |
            Should -BeTrue

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.HasBom | Should -BeFalse
        $document.Text | Should -Match 'Collection status: PARTIAL'
        $document.Text | Should -Match 'Files included: 1'
        $document.Text | Should -Match 'Files skipped: 1'
        $document.Text | Should -Match 'This content must be included\.'
        $document.Text | Should -Not -Match 'This content must be excluded\.'

        $document.Text | Should -Match '# Collection Warnings'
        $document.Text | Should -Match '```jsonl'

        $warningLines = @(
            $document.Text -split "`r?`n" |
                Where-Object { $_ -match '^\{"path":' }
        )

        $warningLines.Count | Should -Be 1

        $warning = $warningLines[0] | ConvertFrom-Json

        $warning.path | Should -Be 'blocked.md'
        $warning.type | Should -Be 'file-read-error'
        $warning.message | Should -Not -BeNullOrEmpty
        $warning.message |
            Should -Not -Match ([regex]::Escape($sourceDirectory))

        $result.StandardOutput | Should -Match 'Exit code: 1'

        @(Get-ChildItem -LiteralPath $outputDirectory -Force).Count |
            Should -Be 1
    }

    It 'does not create output when every candidate file fails in continue mode' {
        $sourceDirectory = Join-Path $script:TestRoot 'all-failed-source'
        $blockedFile = Join-Path $sourceDirectory 'locked.md'

        New-TestMarkdownFile `
            -Path $blockedFile `
            -Content 'No readable content.'

        $lock = Open-TestExclusiveFileLock -Path $blockedFile

        try {
            $result = Invoke-MergerProcess `
                -Arguments @('--continue', $sourceDirectory) `
                -WorkingDirectory $script:TestRoot
        }
        finally {
            $lock.Dispose()
        }

        $result.ExitCode | Should -Be 1

        $result.StandardOutput |
            Should -Match 'Collection could not be generated: no usable Markdown files remain\.'

        $result.StandardOutput | Should -Match 'Files skipped: 1'
        $result.StandardOutput | Should -Match 'Collection status: PARTIAL'
        $result.StandardOutput | Should -Match 'Exit code: 1'

        $result.StandardError |
            Should -Match 'Warning: skipped file: locked\.md'

        $outputDirectory = Join-Path `
            $sourceDirectory `
            'all-failed-source Markdown Merged'

        (Test-Path -LiteralPath $outputDirectory) |
            Should -BeFalse

        (Test-Path -LiteralPath $blockedFile -PathType Leaf) |
            Should -BeTrue
    }
}
