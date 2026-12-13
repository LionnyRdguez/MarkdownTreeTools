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
        param([Parameter(Mandatory = $true)][string]$Value)

        # Test arguments are paths or options and do not contain embedded quotes.
        return '"' + $Value + '"'
    }

    function Invoke-MergerProcess {
        param(
            [Parameter(Mandatory = $true)][string[]]$Arguments,
            [Parameter(Mandatory = $true)][string]$WorkingDirectory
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
            if ($argument -match '\s') {
                $commandArguments += ConvertTo-WindowsProcessArgument -Value $argument
            }
            else {
                $commandArguments += $argument
            }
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
                ExitCode      = $process.ExitCode
                StandardOutput = $stdoutTask.GetAwaiter().GetResult()
                StandardError  = $stderrTask.GetAwaiter().GetResult()
            }
        }
        finally {
            $process.Dispose()
        }
    }
}

Describe 'MarkdownMerger help integration' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.Help.Tests." + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)
    }

    AfterEach {
        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'displays the complete help text when invoked with --help' {
        $result = Invoke-MergerProcess `
            -Arguments @('--help') `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty

        $result.StandardOutput | Should -Match 'Usage:'
        $result.StandardOutput | Should -Match 'Arguments:'
        $result.StandardOutput | Should -Match 'DIRECTORY'
        $result.StandardOutput | Should -Match 'Options:'
        $result.StandardOutput | Should -Match '--tree'
        $result.StandardOutput | Should -Match '--continue'
        $result.StandardOutput | Should -Match '-h, --help'
        $result.StandardOutput |
            Should -Match 'Existing output paths are never overwritten or reused\.'

        @(Get-ChildItem -LiteralPath $script:TestRoot -Force).Count |
            Should -Be 0
    }

    It 'displays the same help text when invoked with -h' {
        $result = Invoke-MergerProcess `
            -Arguments @('-h') `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty

        $result.StandardOutput | Should -Match 'Usage:'
        $result.StandardOutput | Should -Match '--tree'
        $result.StandardOutput | Should -Match '--continue'
        $result.StandardOutput | Should -Match 'Examples:'

        @(Get-ChildItem -LiteralPath $script:TestRoot -Force).Count |
            Should -Be 0
    }
}
