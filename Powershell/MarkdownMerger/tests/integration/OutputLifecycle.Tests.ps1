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
            [string]$WorkingDirectory,

            [Parameter(Mandatory = $true)]
            [string]$TemporaryDirectory
        )

        $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
        $startInfo.FileName = $script:WindowsPowerShell
        $startInfo.WorkingDirectory = $WorkingDirectory
        $startInfo.UseShellExecute = $false
        $startInfo.CreateNoWindow = $true
        $startInfo.RedirectStandardOutput = $true
        $startInfo.RedirectStandardError = $true

        # Isolate temporary workspace creation for this test process.
        $startInfo.EnvironmentVariables['TEMP'] = $TemporaryDirectory
        $startInfo.EnvironmentVariables['TMP'] = $TemporaryDirectory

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

        [System.IO.File]::WriteAllText($Path, $Content, $script:TestUtf8)
    }

    function Read-TestOutput {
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

    function Assert-TemporaryWorkspaceClean {
        $entries = @(Get-ChildItem -LiteralPath $script:TempRoot -Force)

        $entries.Count | Should -Be 0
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

Describe 'MarkdownMerger output lifecycle integration' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.Output Lifecycle Tests." + [guid]::NewGuid().ToString('N'))

        $script:TempRoot = Join-Path $script:TestRoot 'isolated-temporary-storage'
        $script:FileLock = $null

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)
        [void][System.IO.Directory]::CreateDirectory($script:TempRoot)
    }

    AfterEach {
        if ($null -ne $script:FileLock) {
            $script:FileLock.Dispose()
            $script:FileLock = $null
        }

        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'publishes the final document and removes all temporary artifacts' {
        $sourceDirectory = Join-Path $script:TestRoot 'successful-source'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'document.md') `
            -Content 'Successfully published content.'

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot `
            -TemporaryDirectory $script:TempRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Collection completed successfully\.'

        $outputDirectory = Join-Path `
            $sourceDirectory `
            'successful-source Markdown Merged'

        $outputFile = Join-Path $outputDirectory 'successful-source Context.md'

        Test-Path -LiteralPath $outputFile -PathType Leaf |
            Should -BeTrue

        $document = Read-TestOutput -Path $outputFile

        $document.HasBom | Should -BeFalse
        $document.Text | Should -Match 'Successfully published content\.'

        # The final directory must contain only the published document.
        $outputEntries = @(Get-ChildItem -LiteralPath $outputDirectory -Force)

        $outputEntries.Count | Should -Be 1
        $outputEntries[0].FullName | Should -Be $outputFile

        Assert-TemporaryWorkspaceClean
    }

    It 'removes temporary files and avoids output publication after a fatal read error' {
        $sourceDirectory = Join-Path $script:TestRoot 'strict-error-source'
        $blockedFile = Join-Path $sourceDirectory 'blocked.md'

        New-TestMarkdownFile `
            -Path $blockedFile `
            -Content 'This file will be locked.'

        $script:FileLock = Open-TestExclusiveFileLock -Path $blockedFile

        try {
            $result = Invoke-MergerProcess `
                -Arguments @($sourceDirectory) `
                -WorkingDirectory $script:TestRoot `
                -TemporaryDirectory $script:TempRoot
        }
        finally {
            $script:FileLock.Dispose()
            $script:FileLock = $null
        }

        $result.ExitCode | Should -Be 2
        $result.StandardError | Should -Match 'Error:'
        $result.StandardError | Should -Match 'blocked\.md'

        $outputDirectory = Join-Path `
            $sourceDirectory `
            'strict-error-source Markdown Merged'

        (Test-Path -LiteralPath $outputDirectory) |
            Should -BeFalse

        (Test-Path -LiteralPath $blockedFile -PathType Leaf) |
            Should -BeTrue

        Assert-TemporaryWorkspaceClean
    }

    It 'cleans temporary storage after publishing a partial collection' {
        $sourceDirectory = Join-Path $script:TestRoot 'partial-source'
        $blockedFile = Join-Path $sourceDirectory 'blocked.md'
        $validFile = Join-Path $sourceDirectory 'valid.md'

        New-TestMarkdownFile `
            -Path $blockedFile `
            -Content 'Excluded content.'

        New-TestMarkdownFile `
            -Path $validFile `
            -Content 'Included content.'

        $script:FileLock = Open-TestExclusiveFileLock -Path $blockedFile

        try {
            $result = Invoke-MergerProcess `
                -Arguments @('--continue', $sourceDirectory) `
                -WorkingDirectory $script:TestRoot `
                -TemporaryDirectory $script:TempRoot
        }
        finally {
            $script:FileLock.Dispose()
            $script:FileLock = $null
        }

        $result.ExitCode | Should -Be 1
        $result.StandardOutput | Should -Match 'Collection completed with warnings\.'
        $result.StandardOutput | Should -Match 'Collection status: PARTIAL'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'partial-source Markdown Merged') `
            'partial-source Context.md'

        Test-Path -LiteralPath $outputFile -PathType Leaf |
            Should -BeTrue

        $document = Read-TestOutput -Path $outputFile

        $document.Text | Should -Match 'Included content\.'
        $document.Text | Should -Not -Match 'Excluded content\.'
        $document.Text | Should -Match '# Collection Warnings'

        Assert-TemporaryWorkspaceClean
    }

    It 'removes temporary storage when all files fail in continue mode' {
        $sourceDirectory = Join-Path $script:TestRoot 'all-failed-source'
        $blockedFile = Join-Path $sourceDirectory 'blocked.md'

        New-TestMarkdownFile `
            -Path $blockedFile `
            -Content 'Unreadable content.'

        $script:FileLock = Open-TestExclusiveFileLock -Path $blockedFile

        try {
            $result = Invoke-MergerProcess `
                -Arguments @('--continue', $sourceDirectory) `
                -WorkingDirectory $script:TestRoot `
                -TemporaryDirectory $script:TempRoot
        }
        finally {
            $script:FileLock.Dispose()
            $script:FileLock = $null
        }

        $result.ExitCode | Should -Be 1

        $result.StandardOutput |
            Should -Match 'Collection could not be generated: no usable Markdown files remain\.'

        $outputDirectory = Join-Path `
            $sourceDirectory `
            'all-failed-source Markdown Merged'

        (Test-Path -LiteralPath $outputDirectory) |
            Should -BeFalse

        Assert-TemporaryWorkspaceClean
    }

    It 'removes temporary storage without creating output for an empty collection' {
        $sourceDirectory = Join-Path $script:TestRoot 'empty-source'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'notes.txt') `
            -Content 'Not Markdown.'

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot `
            -TemporaryDirectory $script:TempRoot

        $result.ExitCode | Should -Be 0
        $result.StandardOutput |
            Should -Match 'No Markdown files found\. No output was created\.'

        $outputDirectory = Join-Path `
            $sourceDirectory `
            'empty-source Markdown Merged'

        (Test-Path -LiteralPath $outputDirectory) |
            Should -BeFalse

        Assert-TemporaryWorkspaceClean
    }

    It 'preserves an occupied output directory and creates no temporary workspace' {
        $sourceDirectory = Join-Path $script:TestRoot 'occupied-source'
        $outputDirectory = Join-Path `
            $sourceDirectory `
            'occupied-source Markdown Merged'

        [void][System.IO.Directory]::CreateDirectory($outputDirectory)

        $sentinelFile = Join-Path $outputDirectory 'existing-result.txt'

        [System.IO.File]::WriteAllText(
            $sentinelFile,
            'Existing result must remain unchanged.',
            $script:TestUtf8
        )

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot `
            -TemporaryDirectory $script:TempRoot

        $result.ExitCode | Should -Be 2
        $result.StandardError |
            Should -Match 'Error: the output path is already occupied:'

        [System.IO.File]::ReadAllText($sentinelFile) |
            Should -Be 'Existing result must remain unchanged.'

        @(Get-ChildItem -LiteralPath $outputDirectory -Force).Count |
            Should -Be 1

        Assert-TemporaryWorkspaceClean
    }
}
