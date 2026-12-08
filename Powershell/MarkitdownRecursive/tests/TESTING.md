# PowerShell Testing Guide

## 1. Purpose

This document describes the testing strategy, tools, execution environments, configuration, and technical decisions used to test `MarkitdownRecursive.ps1`.

Its purpose is to make the testing process reproducible, explain why certain implementation choices were made, and provide guidance for maintaining and extending the test suite.

This document should be updated whenever a relevant change is made to the testing architecture, environment, tooling, or execution procedures.

## 2. Testing architecture

The project uses a development and testing arrangement that combines Linux through WSL with native Windows PowerShell execution.

The responsibilities are divided as follows:

- **Development environment:** Ubuntu running through WSL.
- **Repository location:** The project files are stored in the Linux filesystem.
- **Test files:** Pester test files are stored in the repository, inside the `tests` directory.
- **Execution environment:** Tests are executed using PowerShell installed on Windows.
- **Target script:** `MarkitdownRecursive.ps1` is intended to run on Windows PowerShell and PowerShell 7.

Windows accesses the repository through the WSL network path:

``` text
\\wsl.localhost\Ubuntu\home\<linux-user>\Programing\Proyectos\MarkdownTreeTools\Powershell\MarkitdownRecursive
```

This arrangement allows development files to remain in the Linux filesystem while testing the actual script with native Windows PowerShell environments.

## 3. Supported environments and tools

### 3.1. Operating system and shells

The current development and testing setup includes:

| Component             | Version / Configuration |
|:----------------------|:------------------------|
| Host operating system | Windows 11              |
| Linux environment     | Ubuntu through WSL      |
| Windows PowerShell    | 5.1.26100.9818          |
| PowerShell            | 7.7.0                   |
| Test framework        | Pester 6.2.0            |

Both PowerShell editions are used to verify compatibility.

### 3.2. Pester

The project uses **Pester 6.2.0** as its testing framework.

The test runner explicitly imports this version:

``` powershell
Import-Module Pester -RequiredVersion 6.2.0 -Force
```

The exact version is specified to ensure consistent test execution and avoid accidentally loading a different installed version.

Pester 3.4.0 is also present in the Windows system installation, but it is not used by this project. The runner explicitly loads Pester 6.2.0.

The project does not require modifying or removing the system installation of Pester 3.4.0.

## 4. Test directory structure

The current test directory is organized as follows:

``` text
tests/
├── integration/
│   ├── Help.Tests.ps1
│   └── Processing.Tests.ps1
├── results/                         # Local test reports; ignored by Git
├── unit/
│   ├── Get-EntryReparseTag.Tests.ps1
│   ├── Get-ExistingPathItem.Tests.ps1
│   ├── Initialize-DestinationDirectory.Tests.ps1
│   ├── New-TemporaryDirectory.Tests.ps1
│   ├── Remove-CurrentTemporaryDirectory.Tests.ps1
│   ├── Remove-TemporaryDirectory.Tests.ps1
│   ├── Remove-TemporaryEntry.Tests.ps1
│   ├── Test-IsHiddenEntry.Tests.ps1
│   ├── Test-IsInsideOutputRoot.Tests.ps1
│   ├── Test-IsRegularFileReadable.Tests.ps1
│   ├── Test-IsSpecialReparseEntry.Tests.ps1
│   ├── Test-IsSymbolicLinkOrJunction.Tests.ps1
│   └── Write-ConsoleLine.Tests.ps1
├── run-tests.ps1
└── TESTING.md
```

The directories and files have the following responsibilities:

| Directory / File       | Purpose                                                                                                              |
|:-----------------------|:---------------------------------------------------------------------------------------------------------------------|
| `unit/`                | Tests individual functions and isolated pieces of logic.                                                             |
| `integration/`         | Tests complete script behavior and interactions with the execution environment.                                      |
| `results/`             | Stores timestamped JSON test reports locally. Its entire contents are ignored by the repository’s `.gitignore`.      |
| `run-tests.ps1`        | Central entry point for executing the test suite.                                                                    |
| `Help.Tests.ps1`       | Integration tests for the script’s help interface.                                                                   |
| `Processing.Tests.ps1` | Integration tests for file processing, recursive traversal, collisions, filesystem entries, and conversion failures. |
| `TESTING.md`           | Documents the testing architecture, procedures, decisions, and verified coverage.                                    |

Test data and directory structures are created in isolated temporary locations by the tests that need them. A shared `fixtures/` directory is not part of the current test architecture.

## 5. Running the tests

The test runner supports three execution modes:

- `All`: Runs unit and integration tests.
- `Unit`: Runs only unit tests.
- `Integration`: Runs only integration tests.

The default mode is `All`.

### 5.1. Windows PowerShell 5.1

Open Windows PowerShell and define the repository path. Replace `<linux-user>` with your Ubuntu username:

``` powershell
$repo = '\\wsl.localhost\Ubuntu\home\<linux-user>\Programing\Proyectos\MarkdownTreeTools\Powershell\MarkitdownRecursive'
```

Run all tests:

``` powershell
& "$repo\tests\run-tests.ps1"
```

Run only unit tests:

``` powershell
& "$repo\tests\run-tests.ps1" -TestType Unit
```

Run only integration tests:

``` powershell
& "$repo\tests\run-tests.ps1" -TestType Integration
```

### 5.2. PowerShell 7

Open PowerShell 7 and define the repository path. Replace `<linux-user>` with your Ubuntu username:

``` powershell
$repo = '\\wsl.localhost\Ubuntu\home\<linux-user>\Programing\Proyectos\MarkdownTreeTools\Powershell\MarkitdownRecursive'
```

Run all tests:

``` powershell
pwsh.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$repo\tests\run-tests.ps1"
```

Run only unit tests:

``` powershell
pwsh.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$repo\tests\run-tests.ps1" -TestType Unit
```

Run only integration tests:

``` powershell
pwsh.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$repo\tests\run-tests.ps1" -TestType Integration
```

The `-ExecutionPolicy Bypass` parameter applies to the launched PowerShell process. It is used to execute the runner without changing the system’s global execution policy.

## 6. Technical decisions and compatibility considerations

### 6.1. Accessing the repository through WSL UNC paths

The repository is stored in the Linux filesystem, but the tests run in Windows PowerShell.

Consequently, Windows accesses the repository through a UNC path beginning with:

``` text
\\wsl.localhost\Ubuntu\
```

This introduces some path-handling differences compared with running PowerShell directly from a local Windows directory.

Paths must be resolved carefully, especially when launching another PowerShell process or executing the main script from an integration test.

### 6.2. Avoiding `-File` when launching the main script from an UNC path

During the implementation of the integration tests, launching the main script through a child PowerShell process using `-File` caused path-related errors.

The behavior was observed in both Windows PowerShell 5.1 and PowerShell 7 when the target script was accessed through the WSL UNC path.

For this reason, the integration test uses a different approach.

First, it resolves the script path:

``` powershell
$scriptPath = (Resolve-Path -LiteralPath $scriptPath).ProviderPath
```

Then it constructs a PowerShell command using the call operator:

``` powershell
$command = "& '$escapedScriptPath' -Help"
```

Finally, the command is encoded as UTF-16LE and passed to the child process through `-EncodedCommand`:

``` powershell
$encodedCommand = [Convert]::ToBase64String(
    [Text.Encoding]::Unicode.GetBytes($command)
)
```

This avoids the UNC path limitations encountered with `-File` when launching the main script.

**Important:** This is an intentional compatibility decision. Do not replace this execution mechanism with a direct `-File` invocation without first validating it in both PowerShell editions.

### 6.3. Why the tests use a separate PowerShell process

The integration tests launch the script in a child PowerShell process instead of executing it directly inside the Pester test session.

This allows the tests to verify behavior closer to an actual script invocation, including:

- The script’s exit code.
- Standard output.
- Standard error.
- Behavior when an argument such as `-Help` is supplied.

The test captures these outputs so that failures can include useful diagnostic information.

### 6.4. Temporary files used by integration tests

The help integration test creates a temporary directory using a unique name.

It stores the child process’s standard output and standard error in separate files.

These files are read after the process finishes and the temporary directory is removed during test cleanup.

This avoids leaving unnecessary temporary files on the system after a test execution.

## 7. Test reports

The test runner creates the `results/` directory if it does not already exist.

After each execution, it generates a JSON report containing:

- Execution date and time.
- PowerShell version.
- PowerShell edition.
- Pester version.
- Selected test type.
- Total number of tests.
- Number of passed tests.
- Number of failed tests.
- Number of skipped tests.

Reports use a timestamped filename:

``` text
test-results-YYYYMMDD-HHmmss.json
```

For example:

``` text
test-results-20261207-010034.json
```

The reports are saved inside:

``` text
tests/results/
```

The repository-level `.gitignore` excludes the entire directory:

``` gitignore
/Powershell/MarkitdownRecursive/tests/results/
```

Reports are local execution artifacts and are not committed to version control. The report directory is created by the runner when needed; individual JSON files remain available locally for inspection.

The runner returns a nonzero exit code when one or more tests fail. This makes it possible to detect failures when running the test suite from scripts or automated workflows.

## 8. Current test coverage

The current suite contains 15 Pester test files:

- **13 unit test files** under `tests/unit/`.
- **2 integration test files** under `tests/integration/`.

Unit tests load the actual function definitions from `MarkitdownRecursive.ps1` through PowerShell AST parsing. Integration tests execute the actual script in a separate PowerShell process. Processing integration tests use the installed MarkItDown application rather than a mocked converter.

### Unit test coverage

The unit tests cover:

- Hidden-entry detection, including dot-prefixed names and the Windows Hidden attribute.
- Output-root containment and path comparison.
- Retrieval of existing filesystem items.
- Reparse-tag retrieval and identification of symbolic links, junctions, and special reparse entries.
- Readability checks for regular files.
- Destination-directory initialization.
- Temporary directory creation, entry removal, and cleanup, including retry and orphan handling.
- Console output to standard output and standard error.

The symbolic-link creation test is conditionally skipped when the environment does not permit creating a directory symbolic link. Junction behavior is tested separately.

### Integration test coverage

`tests/integration/Help.Tests.ps1` verifies that the script exits successfully and displays the expected help content.

`tests/integration/Processing.Tests.ps1` verifies:

1.  Default processing of files in the source root without processing nested files.
2.  Recursive processing with `-Tree`, including replication of nested and empty directories.
3.  Copying existing Markdown files without changing their bytes.
4.  Exclusion of dot-prefixed files and directories.
5.  Avoidance of overwriting existing destination files.
6.  Handling of destination filename collisions.
7.  Case-insensitive collision detection.
8.  Avoidance of directory junction traversal.
9.  Exclusion of files and directories with the Windows Hidden attribute.
10. Handling of a conversion failure while continuing to process valid files and cleaning temporary data.

The processing integration suite requires MarkItDown to be installed and available through the system `PATH`. The test setup resolves the actual application executable; the suite does not substitute a mock converter.

### Latest verified results — December 7, 2026

The complete test suite was executed in both supported PowerShell environments.

| Environment                       | Unit passed | Integration passed | Total passed | Failed | Skipped |
|:----------------------------------|------------:|-------------------:|--------------|-------:|--------:|
| Windows PowerShell 5.1.26100.9818 |          59 |                 12 | 71           |      0 |       1 |
| PowerShell 7.7.0                  |          59 |                 12 | 71           |      0 |       1 |

The single skipped test in each environment is the conditional directory symbolic-link creation test. The remaining tests passed.

These results represent the latest verified run recorded for this documentation. Run the complete suite again after relevant changes before treating these figures as current.

## 9. Guidelines for adding tests

When adding new tests:

1.  Use the `.Tests.ps1` filename convention.
2.  Place isolated function tests in `unit/`.
3.  Place tests that verify interactions or complete script behavior in `integration/`.
4.  Create test files and directory structures inside isolated temporary directories; do not rely on a shared `fixtures/` directory.
5.  Avoid modifying the actual user files or directories during tests.
6.  Use temporary directories for tests that create or modify files.
7.  Include meaningful assertions that verify the expected behavior, not merely that some output was produced.
8.  Ensure failures provide enough information to diagnose the problem.
9.  Verify compatibility with both Windows PowerShell 5.1 and PowerShell 7.7.
10. Run the complete test suite after making relevant changes.

The test suite should validate actual behavior and edge cases, rather than merely confirming that the script executes without errors.

## 10. Maintenance

This document is part of the project’s technical documentation.

Update it whenever any of the following changes:

- Supported PowerShell versions.
- Pester version or installation requirements.
- Test directory structure.
- Test execution commands.
- Runner behavior.
- UNC path handling or process invocation.
- Report format or storage location.
- Testing conventions or compatibility requirements.

Only document behavior and decisions that have actually been implemented or verified. Planned improvements should be identified as plans, not as existing functionality.

## 11. Initial documentation baseline — December 7, 2026

The initial testing documentation was created to record the project’s testing architecture, environment, tools, execution procedures, and compatibility decisions.

The following elements were documented:

- Development files are stored in the Ubuntu WSL filesystem, while tests are executed using native Windows PowerShell.
- Pester 6.2.0 is the required testing framework version.
- Windows PowerShell 5.1 and PowerShell 7.7.0 are the two environments used for compatibility testing.
- The test runner supports `All`, `Unit`, and `Integration` execution modes.
- Integration tests use `Resolve-Path`, `.ProviderPath`, and `-EncodedCommand` to avoid UNC path problems encountered with `-File`.
- Child processes capture standard output, standard error, and exit codes.
- Test execution reports are generated in JSON format under `tests/results/`.

The initial verification confirmed that both help integration tests passed in both PowerShell environments:

- PowerShell 7.7.0: 2 passed, 0 failed.
- Windows PowerShell 5.1: 2 passed, 0 failed.

At that historical point, unit tests had not yet been implemented. This statement describes the initial baseline only and does not represent the current test coverage documented in Section 8.

## 12. First unit tests — December 7, 2026

The first unit test file was implemented:

``` text
tests/unit/Test-IsHiddenEntry.Tests.ps1
```

### 12.1. Isolated function loading through the PowerShell AST

The main script performs its normal execution flow when loaded. Directly dot-sourcing the entire script would therefore execute application logic during unit testing.

To avoid this, unit tests use the PowerShell Abstract Syntax Tree (AST) parser:

1.  Parse the main script using `System.Management.Automation.Language.Parser.ParseFile()`.
2.  Locate the required `FunctionDefinitionAst` node by function name.
3.  Verify that exactly one matching definition exists.
4.  Load only that function using `Invoke-Expression` and its source extent.

This approach tests the actual function definition from the main script without executing the complete application.

The approach was successfully verified in both Windows PowerShell 5.1 and PowerShell 7.7.0.

### 12.2. Test coverage: Test-IsHiddenEntry

Four unit test cases were implemented:

| Test case                                | Expected result |
|:-----------------------------------------|:----------------|
| Regular file name with normal attributes | False           |
| File name beginning with a dot           | True            |
| Entry with the Windows Hidden attribute  | True            |
| Directory name beginning with a dot      | True            |

The tests use representative paths and explicitly supplied file attributes. They do not need to create actual files or directories.

### 12.3. Verification results

The test file was executed independently using the test runner with `-TestType Unit`.

| Environment            | Passed | Failed | Skipped |
|:-----------------------|-------:|-------:|--------:|
| Windows PowerShell 5.1 |      4 |      0 |       0 |
| PowerShell 7.7.0       |      4 |      0 |       0 |

The isolated AST-based loading approach and the four test cases were successfully verified in both environments.

## 13. Test coverage: Test-IsInsideOutputRoot — December 7, 2026

The `Test-IsInsideOutputRoot` function is covered by five unit tests.

The tests load the actual function definition from the main script using PowerShell’s Abstract Syntax Tree (AST), without executing the main script.

The test cases verify that:

- The function returns true when the candidate path is exactly the output root.
- The function returns true for a directory inside the output root.
- The function returns true for a file inside the output root.
- The function returns false when a candidate path only shares the output root’s name prefix.
- Path comparison is case-insensitive.

The tests initialize the script-scoped `$OutputRoot` variable before each test.

Validation results:

| Environment            | Passed | Failed |
|:-----------------------|-------:|-------:|
| Windows PowerShell 5.1 |      5 |      0 |
| PowerShell 7.7.0       |      5 |      0 |

Both environments completed the full unit test suite successfully:

- Windows PowerShell 5.1: 9 passed, 0 failed.
- PowerShell 7.7.0: 9 passed, 0 failed.

## 14. Test coverage: Get-ExistingPathItem — December 7, 2026

The `Get-ExistingPathItem` function is covered by four unit tests.

The tests load the actual function definition from the main script using PowerShell’s Abstract Syntax Tree (AST), without executing the main script.

The test cases verify that:

- An existing file returns an object containing `FullName`, `PSIsContainer`, and `Attributes`.
- An existing directory returns an object correctly identifying it as a container.
- A missing file returns `$null`.
- A path with a missing parent directory returns `$null`.

Test files and directories are created in an isolated temporary directory and removed after the tests.

Validation results:

| Environment            | Passed | Failed |
|:-----------------------|-------:|-------:|
| Windows PowerShell 5.1 |      4 |      0 |
| PowerShell 7.7.0       |      4 |      0 |

Both environments completed the full unit test suite successfully:

- Windows PowerShell 5.1: 13 passed, 0 failed.
- PowerShell 7.7.0: 13 passed, 0 failed.

## 15. Test coverage: Get-EntryReparseTag — December 7, 2026

The `Get-EntryReparseTag.Tests.ps1` unit test validates the retrieval of reparse tags from filesystem entries.

The test loads the actual `Get-EntryReparseTag` function and the `Initialize-NativeDirectoryHelper` function from the main script using PowerShell AST parsing. It then initializes the native C# helper required to retrieve reparse tags through the Windows API.

The test creates isolated filesystem fixtures, including a real directory junction, to cover the following cases:

1.  Returns `UInt32` zero when a regular file does not have the `ReparsePoint` attribute.
2.  Returns `UInt32` zero when a regular directory does not have the `ReparsePoint` attribute.
3.  Returns the expected native reparse tag (`0xA0000003`) for an existing directory junction.

**Verified results:**

- Windows PowerShell 5.1: 16 passed, 0 failed.
- PowerShell 7.7.0: 16 passed, 0 failed.

The native reparse-tag retrieval was successfully tested in both PowerShell environments.

## 16. Test coverage: Test-IsSymbolicLinkOrJunction — December 7, 2026

The `Test-IsSymbolicLinkOrJunction.Tests.ps1` unit test validates the identification of filesystem entries whose reparse tags contain the Windows Name Surrogate bit.

The test loads the actual `Test-IsSymbolicLinkOrJunction` function and its required dependencies from the main script using PowerShell AST parsing.

The following cases are covered:

1.  Returns `False` for a regular file.
2.  Returns `False` for a regular directory.
3.  Returns `True` for an existing directory junction.
4.  Attempts to verify an existing directory symbolic link. This test is conditionally skipped when the environment does not permit symbolic link creation.

**Verified results:**

- Windows PowerShell 5.1: 19 passed, 0 failed, 1 skipped.
- PowerShell 7.7.0: 19 passed, 0 failed, 1 skipped.

The symbolic link test was skipped in both environments because creating a directory symbolic link required administrator privileges. Junction detection was successfully verified in both environments.

## 17. Test-IsSpecialReparseEntry

Se validó la función `Test-IsSpecialReparseEntry` mediante siete pruebas unitarias:

- Devuelve `false` cuando la entrada no tiene el atributo `ReparsePoint`.
- Devuelve `true` para la etiqueta de reparseo de ejecución de aplicaciones (`0x8000001B`).
- Reconoce las etiquetas especiales de WSL `0x80000023`, `0x80000024`, `0x80000025` y `0x80000026`.
- Devuelve `false` para una etiqueta de reparseo no reconocida (`0xA0000003`).

**Resultados de ejecución:**

| Motor                  | Passed | Failed | Skipped |
|:-----------------------|-------:|-------:|--------:|
| Windows PowerShell 5.1 |     26 |      0 |       1 |
| PowerShell 7.7         |     26 |      0 |       1 |

La prueba omitida corresponde a la creación de un enlace simbólico de directorio, operación que requiere privilegios de administrador en el entorno de pruebas.

La función y sus siete casos quedaron validados en ambos motores.

## 18. Test-IsRegularFileReadable

Se validó la función `Test-IsRegularFileReadable` mediante cinco pruebas unitarias:

- Devuelve `true` para un archivo existente y legible.
- Devuelve `false` para un archivo inexistente.
- Devuelve `false` cuando la ruta corresponde a un directorio.
- Devuelve `true` cuando otro flujo mantiene abierto el archivo con permisos de uso compartido compatibles.
- Devuelve `false` cuando otro flujo mantiene abierto el archivo sin permitir el acceso compartido.

**Resultados de ejecución:**

| Motor                  | Passed | Failed | Skipped |
|:-----------------------|-------:|-------:|--------:|
| Windows PowerShell 5.1 |     31 |      0 |       1 |
| PowerShell 7.7         |     31 |      0 |       1 |

La prueba omitida corresponde a la creación de un enlace simbólico de directorio, operación que requiere privilegios de administrador en el entorno de pruebas.

La función y sus cinco casos quedaron validados en ambos motores.

## 19. Initialize-DestinationDirectory

The `Initialize-DestinationDirectory` tests validate the creation and validation of destination directories that mirror the source directory structure.

The tests cover the following scenarios:

1.  Returns the output root when the source directory is the source root.
2.  Creates the destination directory for a direct source subdirectory.
3.  Creates the destination structure for nested source directories.
4.  Returns null when the source directory is outside the source root.
5.  Returns null when the source path only shares the source root prefix.
6.  Returns null when the output root does not exist.
7.  Returns null when an intermediate destination path is a file.
8.  Returns null when an intermediate destination path is a junction.

The tests use temporary directories and the native directory creation helper. Each test receives a clean source and output directory structure to prevent interference between test cases.

**Validation results:**

- Windows PowerShell 5.1: 8 passed, 0 failed.
- PowerShell 7.7: 8 passed, 0 failed.

## 20. New-TemporaryDirectory

The `New-TemporaryDirectory` tests validate the creation of unique temporary directories inside a specified parent directory.

The tests cover the following scenarios:

1.  Creates a temporary directory inside the specified parent directory.
2.  Generates different directory names on successive calls.
3.  Returns null and records an error when the parent directory does not exist.
4.  Returns null and records an error when the parent path is a file.

The tests use the native directory creation helper and temporary test directories. The test environment is cleaned up after execution.

**Validation results:**

- Windows PowerShell 5.1: 4 passed, 0 failed.
- PowerShell 7.7: 4 passed, 0 failed.

## 21. Remove-TemporaryEntry

The `Remove-TemporaryEntry` tests validate the safe removal of temporary files, directories, and reparse-point entries.

The tests cover the following scenarios:

1.  Deletes a regular file.
2.  Recursively deletes a directory and its contents.
3.  Removes the ReadOnly attribute before deleting a file.
4.  Deletes a directory junction without deleting its target or contents.

The junction test verifies that the function removes the link itself without traversing into the target directory.

**Validation results:**

- Windows PowerShell 5.1: 4 passed, 0 failed.
- PowerShell 7.7: 4 passed, 0 failed.

## 22. Remove-TemporaryDirectory

The `Remove-TemporaryDirectory` tests validate temporary directory cleanup, error handling, and retry behavior.

The tests cover the following scenarios:

1.  Successfully removes a temporary directory and its contents.
2.  Returns true when the temporary directory does not exist.
3.  Returns false and records an error when the specified path is a file.
4.  Does not increment the cleanup error counter again after a failed removal is successfully completed using the retry option.

The retry test uses an exclusively locked file to trigger a real filesystem deletion failure. After releasing the file handle, the test verifies that the retry succeeds without incrementing the cleanup error counter a second time.

**Validation results:**

- Windows PowerShell 5.1: 4 passed, 0 failed.
- PowerShell 7.7: 4 passed, 0 failed.

## 23. Remove-CurrentTemporaryDirectory

**File:** `unit/Remove-CurrentTemporaryDirectory.Tests.ps1`

Validates the cleanup of the currently active temporary directory and the reset of the script-scoped temporary file and directory references.

Test cases:

1.  Deletes the current temporary directory and clears both current references.
2.  Clears current references when there is no active temporary directory.
3.  Registers the directory as an orphan when cleanup fails.
4.  Does not register an orphan when the current directory is removed successfully.

The cleanup failure is simulated by keeping a file open with exclusive sharing. The resulting warning is expected and confirms that the directory is registered for a later cleanup attempt.

## 24. Write-InfoLine and Write-ErrorLine

**Test file:** `unit/Write-ConsoleLine.Tests.ps1`

Validates the console output functions:

- `Write-InfoLine` writes the provided message to standard output.
- `Write-InfoLine` writes an empty line when the message is empty.
- `Write-ErrorLine` writes the provided message to standard error.
- `Write-ErrorLine` declares `Message` as a mandatory parameter.

**Validation results:**

| PowerShell version     | Passed | Failed | Skipped |
|:-----------------------|-------:|-------:|--------:|
| Windows PowerShell 5.1 |     59 |      0 |       1 |
| PowerShell 7.7         |     59 |      0 |       1 |

## 25. MarkitdownRecursive - Help

**Test file:** `integration/Help.Tests.ps1`

Validates the script help interface:

- The script exits successfully when the help option is requested.
- The script provides its help content.

**Validation results:**

| PowerShell version     | Passed | Failed | Skipped |
|:-----------------------|-------:|-------:|--------:|
| Windows PowerShell 5.1 |      2 |      0 |       0 |
| PowerShell 7.7         |      2 |      0 |       0 |

## 26. Processing integration tests

The integration tests in `integration/Processing.Tests.ps1` execute the actual `MarkitdownRecursive.ps1` script using the installed MarkItDown application. No mocked converter or simulated executable is used.

The tests verify the following behaviors:

1.  **Default processing mode:** Converts files located directly in the source directory without processing files in nested directories.
2.  **Recursive processing mode (`-Tree`):** Converts nested files and replicates the directory structure, including empty directories. Replicated directories receive the `Markdown` suffix.
3.  **Existing Markdown files:** Copies existing `.md` files without modifying their original bytes.
4.  **Hidden entries:** Ignores dot-prefixed files and directories during recursive processing.
5.  **Existing destinations:** Does not overwrite files that already exist in the destination directory.

The tests create isolated temporary source directories and remove them after each test.

The integration suite requires MarkItDown to be installed and accessible through the system `PATH`.

## 27. Name collision integration test

The integration tests in `integration/Processing.Tests.ps1` verify how the script handles source files that would generate the same destination Markdown filename.

The test creates two files with the same base name but different extensions (`.txt` and `.html`) and processes them using the actual MarkItDown application.

The test verifies the following behaviors:

1.  **Single destination file:** Only one Markdown file is generated for the colliding source files.
2.  **No overwriting:** The first successfully generated destination is preserved.
3.  **Collision accounting:** The second source file is skipped and counted in the `Skipped (name collision)` summary.
4.  **Successful processing:** The script exits with code `0` because a name collision is a handled condition, not a conversion failure.

The test does not assume which source file is processed first, since filesystem enumeration order is not guaranteed.

## 28. Case-insensitive name collision integration test

The integration tests in `integration/Processing.Tests.ps1` verify that destination filename collisions are detected without distinguishing uppercase and lowercase letters.

The test creates two source files with different extensions and casing (`Report.txt` and `report.html`). Both would generate the same destination filename on a case-insensitive filesystem.

The test verifies the following behaviors:

1.  **Case-insensitive collision detection:** Files whose destination names differ only by letter casing are treated as a collision.
2.  **Single destination file:** Only one Markdown file is generated.
3.  **Collision accounting:** The skipped source file is counted in the `Skipped (name collision)` summary.
4.  **Successful processing:** The script exits with code `0` because the collision is handled successfully.

The test uses the actual MarkItDown application and does not assume which source file is processed first.

## 29. Directory junction integration test

The integration tests in `integration/Processing.Tests.ps1` verify that directory junctions are not traversed during recursive processing.

The test creates a real Windows directory junction inside the source directory, pointing to an external directory containing a test file. It then executes the script in recursive mode using the actual MarkItDown application.

The test verifies the following behaviors:

1.  **No junction traversal:** Files inside the junction target are not processed.
2.  **No destination replication:** The junction is not reproduced as a destination directory.
3.  **Junction accounting:** The entry is counted in the `Skipped symbolic links/junctions` summary.
4.  **Target preservation:** The external directory and its contents remain intact after processing.
5.  **Successful processing:** The script exits with code `0`.

The junction is created using the Windows `mklink /J` command and removed independently of its target during test cleanup.

## 30. Windows Hidden attribute integration test

The integration tests in `integration/Processing.Tests.ps1` verify that files and directories marked with the Windows Hidden attribute are excluded from recursive processing.

The test creates a hidden file, a hidden directory containing a file, and a regular visible file. It applies the actual Windows Hidden attribute using the .NET file system API and executes the script with `-Tree` and the installed MarkItDown application.

The test verifies the following behaviors:

1.  **Hidden file exclusion:** A file with the Hidden attribute is not converted.
2.  **Hidden directory exclusion:** A hidden directory is not replicated, and its contents are not processed.
3.  **Visible file processing:** A regular visible file is converted successfully.
4.  **File accounting:** Only the visible regular file is included in the processing summary.
5.  **Successful processing:** The script exits with code `0`.

This test complements the dot-prefixed entry tests by verifying the native Windows Hidden attribute independently of entry names.

## 31. Conversion failure integration test

The integration tests in `integration/Processing.Tests.ps1` verify that a conversion failure is handled without interrupting the processing of subsequent valid files.

The test uses the actual MarkItDown application and an input file containing invalid data that causes the converter to return a nonzero exit code. A separate valid input file is included to verify that processing continues.

The test verifies the following behaviors:

1.  **Failure detection:** The script detects and records the failed conversion.
2.  **No failed output publication:** A Markdown output is not published for the file whose conversion failed.
3.  **Continued processing:** The valid input file is still converted successfully.
4.  **Failure accounting:** The final summary reports the failed conversion.
5.  **Temporary cleanup:** Temporary files and directories are cleaned up, with no temporary cleanup errors.
6.  **Handled process outcome:** The script completes the processing run and reports the conversion failure rather than treating it as an unhandled termination.

This test uses the installed MarkItDown executable; it does not mock the converter.
