[CmdletBinding()]
param(
    [ValidateSet('All', 'Unit', 'Integration')]
    [string]$TestType = 'All'
)

$ErrorActionPreference = 'Stop'

$testsRoot = $PSScriptRoot
$resultsDirectory = Join-Path $testsRoot 'results'

if (-not (Test-Path -LiteralPath $resultsDirectory -PathType Container)) {
    New-Item -ItemType Directory -Path $resultsDirectory -Force | Out-Null
}

# Require the exact Pester version used by this project.
Import-Module Pester -RequiredVersion 6.2.0 -Force

# Resolve the test directories selected for this run.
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
                Select-Object -ExpandProperty FullName
        }
    }
)

if ($testFiles.Count -eq 0) {
    throw "No Pester test files were found for test type '$TestType'."
}

Write-Host ''
Write-Host '========================================' -ForegroundColor Cyan
Write-Host ' MarkitdownRecursive - Pester Test Suite' -ForegroundColor Cyan
Write-Host '========================================' -ForegroundColor Cyan
Write-Host "PowerShell: $($PSVersionTable.PSVersion)"
Write-Host "Pester:     $((Get-Module Pester).Version)"
Write-Host "Test type:  $TestType"
Write-Host "Test files: $($testFiles.Count)"
Write-Host ''

$result = Invoke-Pester -Path $testFiles -Output Detailed -PassThru

$summary = [PSCustomObject]@{
    ExecutedAt  = (Get-Date).ToString('o')
    PowerShell  = $PSVersionTable.PSVersion.ToString()
    PSEdition   = $PSVersionTable.PSEdition
    Pester      = (Get-Module Pester).Version.ToString()
    TestType    = $TestType
    TotalCount  = $result.TotalCount
    PassedCount = $result.PassedCount
    FailedCount = $result.FailedCount
    SkippedCount = $result.SkippedCount
}

$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$reportPath = Join-Path $resultsDirectory "test-results-$timestamp.json"

$summary |
    ConvertTo-Json -Depth 4 |
    Set-Content -LiteralPath $reportPath -Encoding UTF8

Write-Host ''
Write-Host "Results saved to: $reportPath" -ForegroundColor Cyan

if ($result.FailedCount -gt 0) {
    exit 1
}

exit 0
