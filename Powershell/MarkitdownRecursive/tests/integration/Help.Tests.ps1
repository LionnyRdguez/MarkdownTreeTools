BeforeAll {
    $scriptPath = Join-Path $PSScriptRoot '../../MarkitdownRecursive.ps1'
    $scriptPath = (Resolve-Path -LiteralPath $scriptPath).ProviderPath

    $powershellExecutable = if ($PSVersionTable.PSEdition -eq 'Core') {
        'pwsh.exe'
    }
    else {
        'powershell.exe'
    }

    $testDirectory = Join-Path `
        ([System.IO.Path]::GetTempPath()) `
        "MarkitdownRecursive-Pester-$([guid]::NewGuid().ToString('N'))"

    New-Item -ItemType Directory -Path $testDirectory -Force |
        Out-Null

    $standardOutputPath = Join-Path $testDirectory 'stdout.txt'
    $standardErrorPath = Join-Path $testDirectory 'stderr.txt'

    # Invoke the script through the call operator.
    # EncodedCommand avoids the UNC path limitations of -File.
    $escapedScriptPath = $scriptPath.Replace("'", "''")
    $command = "& '$escapedScriptPath' -Help"

    $encodedCommand = [Convert]::ToBase64String(
        [Text.Encoding]::Unicode.GetBytes($command)
    )

    $processArguments = @(
        '-NoLogo'
        '-NoProfile'
        '-NonInteractive'
        '-ExecutionPolicy Bypass'
        "-EncodedCommand $encodedCommand"
    ) -join ' '

    $process = Start-Process `
        -FilePath $powershellExecutable `
        -ArgumentList $processArguments `
        -RedirectStandardOutput $standardOutputPath `
        -RedirectStandardError $standardErrorPath `
        -Wait `
        -PassThru

    $standardOutput = if (Test-Path -LiteralPath $standardOutputPath) {
        Get-Content -LiteralPath $standardOutputPath -Raw
    }
    else {
        ''
    }

    $standardError = if (Test-Path -LiteralPath $standardErrorPath) {
        Get-Content -LiteralPath $standardErrorPath -Raw
    }
    else {
        ''
    }

    $processDiagnostics = @"
Executable: $powershellExecutable
Script: $scriptPath
Exit code: $($process.ExitCode)

Standard output:
$standardOutput

Standard error:
$standardError
"@
}

AfterAll {
    if ($testDirectory -and (Test-Path -LiteralPath $testDirectory)) {
        Remove-Item -LiteralPath $testDirectory -Recurse -Force
    }
}

Describe 'MarkitdownRecursive - Help' {
    It 'exits successfully when the help option is requested' {
        $process.ExitCode | Should -Be 0 -Because $processDiagnostics
    }

    It 'provides the script help content' {
        $standardOutput | Should -Match '(?i)MarkitdownRecursive'
    }
}
