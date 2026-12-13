BeforeAll {
    $script:ProductionScript = 'C:\Users\LIONNY\Scripts\MarkdownMerger.ps1'
    $script:WindowsPowerShell = Join-Path `
        $env:WINDIR `
        'System32\WindowsPowerShell\v1.0\powershell.exe'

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
}

Describe 'MarkdownMerger source validation integration' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.Source Validation Tests." + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)
    }

    AfterEach {
        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'rejects a nonexistent source directory' {
        $missingDirectory = Join-Path $script:TestRoot 'missing'

        $result = Invoke-MergerProcess `
            -Arguments @($missingDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -BeNullOrEmpty
        $result.StandardError |
            Should -Match 'Error: the source path is invalid or cannot be resolved:'

        (Test-Path -LiteralPath $missingDirectory) | Should -BeFalse

        @(Get-ChildItem -LiteralPath $script:TestRoot -Force).Count |
            Should -Be 0
    }

    It 'rejects a regular file supplied as the source directory' {
        $sourceFile = Join-Path $script:TestRoot 'not-a-directory.md'
        [System.IO.File]::WriteAllText($sourceFile, 'Original content.')

        $originalContent = [System.IO.File]::ReadAllBytes($sourceFile)

        $result = Invoke-MergerProcess `
            -Arguments @($sourceFile) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -BeNullOrEmpty
        $result.StandardError |
            Should -Match 'Error: the path does not exist or is not a directory:'

        [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($sourceFile)) |
            Should -Be ([Convert]::ToBase64String($originalContent))

        @(Get-ChildItem -LiteralPath $script:TestRoot -Force).Count |
            Should -Be 1
    }

    It 'rejects a filesystem root as the source directory' {
        $filesystemRoot = $env:SystemDrive + '\'

        $result = Invoke-MergerProcess `
            -Arguments @($filesystemRoot) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -BeNullOrEmpty
        $result.StandardError |
            Should -Match 'Error: a filesystem root cannot be used as the source directory\.'

        @(Get-ChildItem -LiteralPath $script:TestRoot -Force).Count |
            Should -Be 0
    }

    It 'rejects a source path belonging to a non-filesystem provider' {
        $result = Invoke-MergerProcess `
            -Arguments @('HKLM:\SOFTWARE') `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -BeNullOrEmpty
        $result.StandardError |
            Should -Match 'Error: the source path must belong to the FileSystem provider\.'

        @(Get-ChildItem -LiteralPath $script:TestRoot -Force).Count |
            Should -Be 0
    }

    It 'rejects an occupied output path without modifying its contents' {
        $sourceDirectory = Join-Path $script:TestRoot 'occupied-source'
        [void][System.IO.Directory]::CreateDirectory($sourceDirectory)

        $outputDirectory = Join-Path `
            $sourceDirectory `
            'occupied-source Markdown Merged'

        [void][System.IO.Directory]::CreateDirectory($outputDirectory)

        $sentinelFile = Join-Path $outputDirectory 'preserve-me.txt'
        [System.IO.File]::WriteAllText($sentinelFile, 'Do not overwrite or delete.')

        $result = Invoke-MergerProcess `
            -Arguments @($sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -BeNullOrEmpty
        $result.StandardError |
            Should -Match 'Error: the output path is already occupied:'

        (Test-Path -LiteralPath $outputDirectory -PathType Container) |
            Should -BeTrue

        [System.IO.File]::ReadAllText($sentinelFile) |
            Should -Be 'Do not overwrite or delete.'

        @(Get-ChildItem -LiteralPath $outputDirectory -Force).Count |
            Should -Be 1

        $sourceEntries = @(Get-ChildItem -LiteralPath $sourceDirectory -Force)

        $sourceEntries.Count | Should -Be 1
        $sourceEntries[0].FullName | Should -Be $outputDirectory
    }
}
