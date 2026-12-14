# MarkdownMerger — PowerShell Testing Guide

## 1. Purpose

This document describes the testing architecture, tools, execution
environments, conventions, and verified test coverage used to validate
`MarkdownMerger.ps1`.

The test suite must verify the actual PowerShell implementation, including
its functions, workflows, error handling, filesystem operations, safety
mechanisms, and cleanup behavior.

Only implemented and verified behavior should be documented as established
fact. Planned tests must not be reported as passed tests.

## 2. Testing architecture

Development and test files are maintained in Ubuntu through WSL.
Tests are executed using native Windows PowerShell.

- **Test framework:** Pester 6.2.0.
- **Execution environments:** Windows PowerShell 5.1 and PowerShell 7.
- **Production script:** `C:\Users\LIONNY\Scripts\MarkdownMerger.ps1`.
- **Repository:** Linux filesystem through WSL.

During validation, tests must execute the actual production script at its
Windows location. No duplicate or copied production script is used.

## 3. Test directory structure

The test directory follows the organization established in MarkitdownRecursive:

    tests/
    ├── integration/
    ├── results/
    ├── unit/
    ├── run-tests.ps1
    └── TESTING.md

Responsibilities:

| Path | Purpose |
|:--|:--|
| `unit/` | Tests individual production functions and isolated logic. |
| `integration/` | Tests complete script workflows and filesystem interactions. |
| `results/` | Stores local test execution reports. |
| `run-tests.ps1` | Central entry point for executing Pester. |
| `TESTING.md` | Documents testing architecture, procedures, and coverage. |

Test files use the `.Tests.ps1` filename convention.

Unit tests load actual function definitions from the production script using
the PowerShell Abstract Syntax Tree (AST), without executing the complete
application.

Integration tests execute the actual production script in a separate
Windows PowerShell process.

Each test file manages its own preparation, test data, helper functions,
and cleanup when required. A shared test-support script is not part of
this architecture.

## 4. Test execution modes

The central runner supports three execution modes:

| Mode | Description |
|:--|:--|
| `All` | Runs unit and integration tests. |
| `Unit` | Runs only unit tests. |
| `Integration` | Runs only integration tests. |

The default mode is `All`.

Pester 6.2.0 is explicitly imported by the runner to ensure consistent
test execution across both supported PowerShell environments.

## 5. Running the tests

The test runner is executed from native Windows PowerShell.

### 5.1. Windows PowerShell 5.1

Define the repository path:

    $repo = '\\wsl.localhost\Ubuntu\home\lionny\Programing\Proyectos\MarkdownTreeTools\Powershell\MarkdownMerger'

Run the complete test suite:

    & "$repo\tests\run-tests.ps1"

Run only unit tests:

    & "$repo\tests\run-tests.ps1" -TestType Unit

Run only integration tests:

    & "$repo\tests\run-tests.ps1" -TestType Integration

### 5.2. PowerShell 7

Define the same repository path:

    $repo = '\\wsl.localhost\Ubuntu\home\lionny\Programing\Proyectos\MarkdownTreeTools\Powershell\MarkdownMerger'

Run the complete test suite:

    pwsh.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$repo\tests\run-tests.ps1"

Run only unit tests:

    pwsh.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$repo\tests\run-tests.ps1" -TestType Unit

Run only integration tests:

    pwsh.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$repo\tests\run-tests.ps1" -TestType Integration

The -ExecutionPolicy Bypass parameter applies to the launched PowerShell
process and does not change the system-wide execution policy.

## 6. Test reports

The runner creates the results directory if it does not already exist.

Each execution generates a timestamped JSON report containing:

- Execution date and time.
- PowerShell version and edition.
- Pester version.
- Selected test type.
- Number of discovered test files.
- Total number of tests.
- Passed, failed, and skipped test counts.

Report filenames follow this format:

    test-results-YYYYMMDD-HHmmss-fff.json

Reports are stored in the results directory.

Reports are local execution artifacts. They must not be treated as production
source files or included in normal project commits.

The runner returns exit code 1 when one or more tests fail and exit code 0
when no tests fail.

## 7. Test development conventions

The following conventions apply when implementing or extending the suite:

1. Use the `.Tests.ps1` filename convention.
2. Organize unit tests around actual production functions or closely related
   responsibilities.
3. Load production functions through AST parsing when direct execution of
   the complete script is not appropriate.
4. Use integration tests to verify complete application workflows.
5. Execute the actual production script rather than a copy or reimplementation.
6. Create isolated temporary test data.
7. Restore modified permissions and remove temporary filesystem entries.
8. Test successful, unsuccessful, and boundary execution paths.
9. Verify expected values, document contents, exit codes, and filesystem effects.
10. Include useful diagnostics in integration test assertions.
11. Verify compatibility with both supported PowerShell environments.
12. Update this document as testing coverage and procedures evolve.

Each integration test file manages its own setup, helper functions, test data,
and cleanup. A shared test-support script is not part of this architecture.

Tests must be derived from the actual PowerShell implementation. Other
implementations may provide functional context, but their test cases must
not be copied without establishing that the behavior is relevant to the
PowerShell script.

## 8. Verification status

### 8.1. Unit test verification — December 12, 2026

The following 20 unit test files have been executed successfully:

| Test file | Test cases |
|:--|--:|
| `Add-SegmentToBody.Tests.ps1` | 7 |
| `Add-WarningRecord.Tests.ps1` | 8 |
| `Assert-WorkspaceDirectory.Tests.ps1` | 13 |
| `ConvertTo-JsonString.Tests.ps1` | 7 |
| `ConvertTo-RelativePathMessage.Tests.ps1` | 8 |
| `Copy-StreamChecked.Tests.ps1` | 5 |
| `Get-RelativePath.Tests.ps1` | 8 |
| `Invoke-DirectoryError.Tests.ps1` | 7 |
| `New-ResetTemporaryFileStream.Tests.ps1` | 12 |
| `New-TemporaryWorkspace.Tests.ps1` | 6 |
| `Remove-TemporaryWorkspace.Tests.ps1` | 15 |
| `Test-IsHiddenEntry.Tests.ps1` | 7 |
| `Test-IsMarkdownFile.Tests.ps1` | 8 |
| `Test-IsPreviousOutputDirectory.Tests.ps1` | 6 |
| `Test-IsReparsePoint.Tests.ps1` | 5 |
| `Test-PathEntryExists.Tests.ps1` | 5 |
| `Test-SourceParentDirectories.Tests.ps1` | 13 |
| `Write-FileSegment.Tests.ps1` | 9 |
| `Write-TemporaryFileContent.Tests.ps1` | 10 |
| `Write-Utf8Text.Tests.ps1` | 4 |
| **Total** | **163** |

The complete unit test suite was executed through `run-tests.ps1 -TestType Unit`.

| Environment | Test files | Passed | Failed | Skipped |
|:--|--:|--:|--:|--:|
| Windows PowerShell 5.1.26100.10248 | 20 | 163 | 0 | 0 |
| PowerShell 7.7.1 | 20 | 163 | 0 | 0 |

Both executions completed successfully, with exit code 0.

Execution reports:

- Windows PowerShell 5.1: `results/test-results-20261212-204742-793.json`
- PowerShell 7.7.1: `results/test-results-20261212-204754-885.json`

The `FullPath` parameter of `ConvertTo-RelativePathMessage` was updated to
allow empty strings, matching the function's existing internal validation.

The test runner works with the repository accessed through the WSL UNC path.
Windows PowerShell 5.1 requires Pester to execute from a local Windows
working directory while test files remain in WSL.

These results establish the current verified unit test coverage. They do not
mean that every production function or possible behavior has been covered.
Integration test results are documented in Section 8.2.

## 8.2 Integration Test Results (December 12, 2026)

The integration test suite contains 8 test files and 39 test cases.

| Test file | Test cases |
|---|---:|
| ArgumentValidation.Tests.ps1 | 8 |
| Collection.Tests.ps1 | 6 |
| ContentIntegrity.Tests.ps1 | 5 |
| ContinueMode.Tests.ps1 | 3 |
| Help.Tests.ps1 | 2 |
| OutputLifecycle.Tests.ps1 | 6 |
| SourceValidation.Tests.ps1 | 5 |
| Traversal.Tests.ps1 | 4 |
| **Total** | **39** |

### Execution results

The integration suite was executed independently using both supported PowerShell environments.

| Environment | Passed | Failed | Skipped |
|---|---:|---:|---:|
| Windows PowerShell 5.1.26100.10248 | 39 | 0 | 0 |
| PowerShell 7.7.1 | 39 | 0 | 0 |

Both executions completed successfully with exit code 0.

Reports:

- `results/test-results-20261212-212331-285.json`
- `results/test-results-20261212-212400-853.json`

### Overall test status

| Test type | Test files | Test cases |
|---|---:|---:|
| Unit | 20 | 163 |
| Integration | 8 | 39 |
| **Total** | **28** | **202** |

All 202 test cases passed in both PowerShell environments, resulting in 404 successful test executions with no failures or skipped tests.

## 8.3 Full Test Suite Verification (December 12, 2026)

The complete test suite was executed using the `All` test mode.
Pester discovered and executed all 28 test files.

### Execution results

| Environment | Test files | Passed | Failed | Skipped | Exit code |
|:--|--:|--:|--:|--:|--:|
| Windows PowerShell 5.1.26100.10248 | 28 | 202 | 0 | 0 | 0 |
| PowerShell 7.7.1 | 28 | 202 | 0 | 0 | 0 |

Both full-suite executions completed successfully.

Execution reports:

- Windows PowerShell 5.1: `results/test-results-20261212-212852-753.json`
- PowerShell 7.7.1: `results/test-results-20261212-212938-146.json`

This verification confirms that the test runner correctly discovers and executes
both unit and integration tests together through the `All` mode.
