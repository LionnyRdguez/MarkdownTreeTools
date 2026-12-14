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

        return '"' + $Value + '"'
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

    function Assert-NoOutputArtifacts {
        $entries = @(Get-ChildItem -LiteralPath $script:TestRoot -Force)

        $entries.Count | Should -Be 0
    }
}

Describe 'MarkdownMerger argument validation integration' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.Argument Validation Tests." + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)
    }

    AfterEach {
        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'rejects an unknown option with exit code 2' {
        $result = Invoke-MergerProcess `
            -Arguments @('--unknown') `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -Match 'Usage:'
        $result.StandardError | Should -Match 'Error: unknown option: --unknown'

        Assert-NoOutputArtifacts
    }

    It 'rejects a repeated --tree option' {
        $result = Invoke-MergerProcess `
            -Arguments @('--tree', '--tree') `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -Match 'Usage:'
        $result.StandardError |
            Should -Match 'Error: the --tree option was repeated\.'

        Assert-NoOutputArtifacts
    }

    It 'rejects a repeated --continue option' {
        $result = Invoke-MergerProcess `
            -Arguments @('--continue', '--continue') `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -Match 'Usage:'
        $result.StandardError |
            Should -Match 'Error: the --continue option was repeated\.'

        Assert-NoOutputArtifacts
    }

    It 'rejects the help option when it is combined with another option' {
        $result = Invoke-MergerProcess `
            -Arguments @('--tree', '-h') `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -Match 'Usage:'
        $result.StandardError |
            Should -Match 'Error: the help option must be used on its own\.'

        Assert-NoOutputArtifacts
    }

    It 'rejects options placed after the directory argument' {
        $result = Invoke-MergerProcess `
            -Arguments @($script:TestRoot, '--tree') `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -Match 'Usage:'
        $result.StandardError |
            Should -Match 'Error: options must appear before the directory argument: --tree'

        Assert-NoOutputArtifacts
    }

    It 'rejects more than one directory argument' {
        $secondDirectory = Join-Path $script:TestRoot 'another directory'

        $result = Invoke-MergerProcess `
            -Arguments @($script:TestRoot, $secondDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -Match 'Usage:'
        $result.StandardError |
            Should -Match 'Error: more than one directory argument was received\.'

        Assert-NoOutputArtifacts
    }

    It 'treats option names as case-sensitive' {
        $result = Invoke-MergerProcess `
            -Arguments @('--TREE') `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -Match 'Usage:'
        $result.StandardError | Should -Match 'Error: unknown option: --TREE'

        Assert-NoOutputArtifacts
    }

    It 'rejects an explicitly empty directory argument' {
        $result = Invoke-MergerProcess `
            -Arguments @('') `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 2
        $result.StandardOutput | Should -BeNullOrEmpty
        $result.StandardError |
            Should -Match 'Error: the source directory argument cannot be empty\.'

        Assert-NoOutputArtifacts
    }
}
