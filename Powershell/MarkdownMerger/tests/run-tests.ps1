[CmdletBinding()]
param(
    [ValidateSet('All', 'Unit', 'Integration')]
    [string]$TestType = 'All'
)

$ErrorActionPreference = 'Stop'

$testsRoot = $PSScriptRoot
$resultsDirectory = Join-Path $testsRoot 'results'

if (-not (Test-Path -LiteralPath $resultsDirectory -PathType Container)) {
    New-Item -ItemType Directory -Path $resultsDirectory -Force |
        Out-Null
}

Import-Module Pester -RequiredVersion 6.2.0 -Force

$testDirectories = switch ($TestType) {
    'Unit' {
        @(Join-Path $testsRoot 'unit')
    }
    'Integration' {
        @(Join-Path $testsRoot 'integration')
    }
    default {
        @(
            (Join-Path $testsRoot 'unit')
            (Join-Path $testsRoot 'integration')
        )
    }
}

$testFiles = @(
    foreach ($directory in $testDirectories) {
        if (Test-Path -LiteralPath $directory -PathType Container) {
            Get-ChildItem -LiteralPath $directory -Filter '*.Tests.ps1' -File -Recurse |
                Sort-Object -Property FullName |
                Select-Object -ExpandProperty FullName
        }
    }
)

if ($testFiles.Count -eq 0) {
    throw "No Pester test files were found for test type '$TestType'."
}

Write-Host ''
Write-Host '========================================' -ForegroundColor Cyan
Write-Host ' MarkdownMerger - Pester Test Suite' -ForegroundColor Cyan
Write-Host '========================================' -ForegroundColor Cyan
Write-Host "PowerShell: $($PSVersionTable.PSVersion)"
Write-Host "Edition:    $($PSVersionTable.PSEdition)"
Write-Host "Pester:     $((Get-Module Pester).Version)"
Write-Host "Test type:  $TestType"
Write-Host "Test files: $($testFiles.Count)"
Write-Host ''

$result = $null
$runnerError = $null
$locationPushed = $false

try {
    # Pester 6.2.0 on Windows PowerShell 5.1 cannot resolve
    # its repository root when the current location is a WSL UNC path.
    # The test files themselves remain in WSL and are passed by full path.
    Push-Location -LiteralPath $env:TEMP
    $locationPushed = $true

    $result = Invoke-Pester `
        -Path $testFiles `
        -Output Detailed `
        -PassThru

    if ($null -eq $result) {
        throw 'Pester did not return a test result.'
    }

    if ($result.TotalCount -eq 0) {
        throw 'Pester did not execute any tests.'
    }
}
catch {
    $runnerError = $_.Exception.ToString()
    Write-Host ''
    Write-Host 'Pester execution failed:' -ForegroundColor Red
    Write-Host $runnerError -ForegroundColor Red
}
finally {
    if ($locationPushed) {
        Pop-Location -ErrorAction SilentlyContinue
    }
}

$summary = [PSCustomObject]@{
    ExecutedAt   = (Get-Date).ToString('o')
    PowerShell   = $PSVersionTable.PSVersion.ToString()
    PSEdition    = $PSVersionTable.PSEdition
    Pester       = (Get-Module Pester).Version.ToString()
    TestType     = $TestType
    TestFiles    = $testFiles.Count
    TotalCount   = if ($null -ne $result) { $result.TotalCount } else { 0 }
    PassedCount  = if ($null -ne $result) { $result.PassedCount } else { 0 }
    FailedCount  = if ($null -ne $result) { $result.FailedCount } else { 0 }
    SkippedCount = if ($null -ne $result) { $result.SkippedCount } else { 0 }
    RunnerError  = $runnerError
}

$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$reportPath = Join-Path $resultsDirectory "test-results-$timestamp.json"

$summary |
    ConvertTo-Json -Depth 4 |
    Set-Content -LiteralPath $reportPath -Encoding UTF8

Write-Host ''
Write-Host '========================================' -ForegroundColor Cyan
Write-Host ' Test execution summary' -ForegroundColor Cyan
Write-Host '========================================' -ForegroundColor Cyan
Write-Host "Total:   $($summary.TotalCount)"
Write-Host "Passed:  $($summary.PassedCount)" -ForegroundColor Green
Write-Host "Failed:  $($summary.FailedCount)" -ForegroundColor Red
Write-Host "Skipped: $($summary.SkippedCount)"
Write-Host "Results saved to: $reportPath" -ForegroundColor Cyan

if ($null -ne $runnerError) {
    exit 2
}

if ($result.FailedCount -gt 0) {
    exit 1
}

exit 0
