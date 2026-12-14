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
}

Describe 'MarkdownMerger collection integration' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.Collection Tests." + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)
    }

    AfterEach {
        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'generates a complete Markdown document with ordered file segments' {
        $sourceDirectory = Join-Path $script:TestRoot 'source with spaces'
        [void][System.IO.Directory]::CreateDirectory($sourceDirectory)

        $alphaPath = Join-Path $sourceDirectory 'alpha.md'
        $betaPath = Join-Path $sourceDirectory 'beta.markdown'

        New-TestMarkdownFile -Path $alphaPath -Content "Alpha content.`nCafé and 雪."
        New-TestMarkdownFile -Path $betaPath -Content 'Beta content.'

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty

        $outputDirectory = Join-Path $sourceDirectory 'source with spaces Markdown Merged'
        $outputFile = Join-Path $outputDirectory 'source with spaces Context.md'

        Test-Path -LiteralPath $outputFile -PathType Leaf |
            Should -BeTrue

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.HasBom | Should -BeFalse
        $document.Text | Should -Match '# Combined Markdown Context'
        $document.Text | Should -Match 'Generated by: Markdown Merger'
        $document.Text | Should -Match 'Source directory: source with spaces'
        $document.Text | Should -Match 'Collection mode: Non-recursive'
        $document.Text | Should -Match 'Collection status: COMPLETE'
        $document.Text | Should -Match 'Files included: 2'
        $document.Text | Should -Match 'Files skipped: 0'
        $document.Text | Should -Match 'Directories skipped: 0'

        $document.Text | Should -Match 'MARKDOWNMERGER - BEGIN FILE 000001'
        $document.Text | Should -Match 'MARKDOWNMERGER - END FILE 000001'
        $document.Text | Should -Match 'MARKDOWNMERGER - BEGIN FILE 000002'
        $document.Text | Should -Match 'MARKDOWNMERGER - END FILE 000002'

        $document.Text | Should -Match 'SOURCE: \{"path":"alpha\.md"\}'
        $document.Text | Should -Match 'SOURCE: \{"path":"beta\.markdown"\}'
        $document.Text | Should -Match 'Alpha content\.'
        $document.Text | Should -Match 'Café and 雪\.'
        $document.Text | Should -Match 'Beta content\.'

        $firstIndex = $document.Text.IndexOf('MARKDOWNMERGER - BEGIN FILE 000001')
        $secondIndex = $document.Text.IndexOf('MARKDOWNMERGER - BEGIN FILE 000002')

        $firstIndex | Should -BeGreaterThan -1
        $secondIndex | Should -BeGreaterThan $firstIndex

        $result.StandardOutput | Should -Match 'Files included: 2'
        $result.StandardOutput | Should -Match 'Collection status: COMPLETE'
        $result.StandardOutput | Should -Match 'Collection completed successfully\.'

        @(Get-ChildItem -LiteralPath $outputDirectory -Force).Count |
            Should -Be 1

        [System.IO.File]::ReadAllText($alphaPath, $script:TestUtf8) |
            Should -Be "Alpha content.`nCafé and 雪."

        [System.IO.File]::ReadAllText($betaPath, $script:TestUtf8) |
            Should -Be 'Beta content.'
    }

    It 'does not collect nested Markdown files without the --tree option' {
        $sourceDirectory = Join-Path $script:TestRoot 'ordinary-source'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'root.md') `
            -Content 'Root-level content.'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'nested\child.md') `
            -Content 'Nested content that must be excluded.'

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Files included: 1'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'ordinary-source Markdown Merged') `
            'ordinary-source Context.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.Text | Should -Match 'Collection mode: Non-recursive'
        $document.Text | Should -Match 'Root-level content\.'
        $document.Text | Should -Not -Match 'Nested content that must be excluded'
        $document.Text | Should -Match 'Files included: 1'
    }

    It 'collects nested Markdown files when the --tree option is enabled' {
        $sourceDirectory = Join-Path $script:TestRoot 'recursive-source'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'root.md') `
            -Content 'Root-level content.'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'nested\child.md') `
            -Content 'Nested content.'

        $result = Invoke-MergerProcess `
            -Arguments @('--tree', $sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Mode: Recursive'
        $result.StandardOutput | Should -Match 'Files included: 2'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'recursive-source Markdown Merged') `
            'recursive-source Context_Tree.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.Text | Should -Match 'Collection mode: Recursive'
        $document.Text | Should -Match 'SOURCE: \{"path":"root\.md"\}'
        $document.Text | Should -Match 'SOURCE: \{"path":"nested/child\.md"\}'
        $document.Text | Should -Match 'Root-level content\.'
        $document.Text | Should -Match 'Nested content\.'
        $document.Text | Should -Match 'Files included: 2'
        $document.HasBom | Should -BeFalse
    }

    It 'excludes dot-prefixed files and non-Markdown extensions' {
        $sourceDirectory = Join-Path $script:TestRoot 'filter-source'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'keep.md') `
            -Content 'Visible Markdown.'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'guide.markdown') `
            -Content 'Markdown extension.'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'UPPER.MD') `
            -Content 'Uppercase Markdown extension.'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory '.hidden.md') `
            -Content 'Hidden content.'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'notes.txt') `
            -Content 'Text file content.'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'backup.md.bak') `
            -Content 'Backup content.'

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Files included: 3'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'filter-source Markdown Merged') `
            'filter-source Context.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.Text | Should -Match 'Visible Markdown\.'
        $document.Text | Should -Match 'Markdown extension\.'
        $document.Text | Should -Match 'Uppercase Markdown extension\.'

        $document.Text | Should -Not -Match 'Hidden content\.'
        $document.Text | Should -Not -Match 'Text file content\.'
        $document.Text | Should -Not -Match 'Backup content\.'

        $document.Text | Should -Match 'Files included: 3'
        $document.Text | Should -Match 'Collection status: COMPLETE'
    }

    It 'returns success without creating output when no Markdown files are found' {
        $sourceDirectory = Join-Path $script:TestRoot 'empty-source'
        [void][System.IO.Directory]::CreateDirectory($sourceDirectory)

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'notes.txt') `
            -Content 'Not a Markdown document.'

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput |
            Should -Match 'No Markdown files found\. No output was created\.'

        $outputDirectory = Join-Path $sourceDirectory 'empty-source Markdown Merged'

        (Test-Path -LiteralPath $outputDirectory) |
            Should -BeFalse

        @(Get-ChildItem -LiteralPath $sourceDirectory -Force).Count |
            Should -Be 1
    }

    It 'uses the alternate output directory suffix when the source name ends in Markdown' {
        $sourceDirectory = Join-Path $script:TestRoot 'ProjectMarkdown'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'overview.md') `
            -Content 'Project overview.'

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty

        $outputDirectory = Join-Path $sourceDirectory 'ProjectMarkdown Merged'
        $outputFile = Join-Path $outputDirectory 'ProjectMarkdown Context.md'

        Test-Path -LiteralPath $outputFile -PathType Leaf |
            Should -BeTrue

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.Text | Should -Match 'Source directory: ProjectMarkdown'
        $document.Text | Should -Match 'Project overview\.'

        $result.StandardOutput |
            Should -Match 'Output: ProjectMarkdown Merged/'
    }
}
