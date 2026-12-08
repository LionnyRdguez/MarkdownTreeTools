# MarkitdownRecursive — PowerShell User Manual

[![Shell: PowerShell](https://img.shields.io/badge/Shell-PowerShell-5391FE?style=flat-square)](https://learn.microsoft.com/powershell/)
[![Converter: MarkItDown](https://img.shields.io/badge/Converter-MarkItDown-blue?style=flat-square)](https://github.com/microsoft/markitdown)
[![Download](https://img.shields.io/badge/Download-Latest%20Release-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1)

**Install the requirements, download one PowerShell script, and convert files into Markdown.**

This manual explains how to install the requirements on Windows, download MarkitdownRecursive and use the tool.

You do **not** need to install Git or clone the complete repository to use the script. You only need the PowerShell script and a working MarkItDown installation.

> **Platform:** Windows only. The script requires Windows PowerShell 5.1 or later and has been tested with Windows PowerShell 5.1 and PowerShell 7.7.0.

---

## Get started

1. Install Python. Version 3.14 was used when preparing this manual.
2. Install MarkItDown and its optional dependencies.
3. Make sure the `markitdown` command is available in PowerShell.
4. Download `MarkitdownRecursive.ps1` from the latest GitHub Release.
5. (Recommended) Create the `mark-rec` alias so you can run the tool with a short command.
6. Open a terminal in the folder you want to process and run the script.

The script creates a Markdown output folder **inside the source folder**. It does not modify or delete the original files.

## 1. Requirements

### 1.1 Operating system

- Windows 10 or Windows 11.
- An internet connection for the initial installation of Python and MarkItDown.

This PowerShell implementation uses Windows filesystem APIs.

### 1.2 PowerShell

Windows PowerShell 5.1 is included with supported Windows installations. PowerShell 7 can also be used.

### 1.3 Python

MarkItDown is a Python application. Python 3.14 was used for the installation described in this manual. This is the version used during preparation; follow the official project instructions if its supported Python version changes.

## 2. Install Python

Download the Windows installer from the official [Python downloads for Windows](https://www.python.org/downloads/windows/) page. Select the Python 3.14 Windows installer (64-bit), which is the version used when preparing this manual.

Run the installer. Make sure the Python Launcher is included, and enable **Add python.exe to PATH** when that option is shown.

When the installation finishes, close PowerShell and open a new terminal. Verify the installation with:

```powershell
py --version
```

The version should report Python 3.14.x.

## 3. Install and configure MarkItDown

MarkItDown performs the actual document conversion. MarkitdownRecursive calls the `markitdown` command-line application; it does not bundle the converter or its Python packages.

### Step 1 — Upgrade pip

```powershell
py -m pip install --upgrade pip
```

### Step 2 — Install MarkItDown

For the broadest format support, install the `all` extra:

```powershell
py -m pip install "markitdown[all]"
```

This installs MarkItDown and its optional dependencies for a broad range of formats and integrations. It is the installation option used for the recorded Windows setup.

**Why install `all`?** MarkItDown uses optional packages for different document types and features. Installing all extras reduces the chance of discovering later that a particular format needs an additional package.

#### Optional — Install only selected format support

You can instead install only the extras for the formats you expect to convert. For example:

```powershell
py -m pip install "markitdown[pdf,docx,pptx,xlsx,xls]"
```

This example requests support for PDF, Word, PowerPoint, and Excel formats. It does not provide the full set of optional integrations installed by `markitdown[all]`.

The available formats and extras may change between MarkItDown releases. Check the [official MarkItDown project](https://github.com/microsoft/markitdown) for its current installation instructions and supported formats.

### Step 3 — Restart PowerShell

Close the current PowerShell window and open a new one so the session loads the updated environment settings.

### Step 4 — Verify MarkItDown

Run:

```powershell
Get-Command markitdown
markitdown --help
```

The first command should return the path to `markitdown.exe`. The second should display the converter's help information.

**Important:** MarkitdownRecursive does not search Python environments or activate one for you. It checks whether an executable named `markitdown` is available in the current PowerShell session's `PATH`. The command must work in the same session from which you launch the script.

### If `markitdown` is not found

Find the Scripts directory associated with the Python installation:

```powershell
py -c "import sysconfig; print(sysconfig.get_path('scripts'))"
```

Check whether that directory contains `markitdown.exe`. If it does, add the printed Scripts directory to your Windows user `Path`:

1. Open **Start** and search for **Edit environment variables for your account**.
2. Select the `Path` entry under User variables and choose **Edit**.
3. Add the Scripts directory printed by the previous command.
4. Save the changes and close all PowerShell windows.
5. Open a new PowerShell window and run `Get-Command markitdown` again.

Do not add the `site-packages` directory to `Path`. The executable is normally located in Python's `Scripts` directory.

### Approximate installation size

The PowerShell script is approximately **65 KB**. The full MarkItDown installation using `markitdown[all]` required about **120 MB of package downloads** in the installation log used for this manual. The final installed size can vary by package versions and installation environment.

## 4. Download MarkitdownRecursive

You only need the PowerShell script:

`MarkitdownRecursive.ps1`

### Step 1 — Create a scripts folder

```powershell
New-Item -ItemType Directory -Force -Path "$HOME\Scripts"
```

### Step 2 — Download the script

Use the direct download link for the latest published GitHub Release:

[**⬇️ Download MarkitdownRecursive.ps1**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1)

Save the downloaded file in:

```text
%USERPROFILE%\Scripts\MarkitdownRecursive.ps1
```

If you download it using a browser, make sure the file extension is `.ps1`, not `.txt`.

### Step 3 — Unblock the downloaded script

Windows may mark browser-downloaded scripts as files from the internet. Unblock the script:

```powershell
Unblock-File -LiteralPath "$HOME\Scripts\MarkitdownRecursive.ps1"
```

This removes the downloaded-file mark from this script. It does not change the machine-wide or user-wide PowerShell execution policy.

### Step 4 — Verify the file

```powershell
Test-Path -LiteralPath "$HOME\Scripts\MarkitdownRecursive.ps1"
```

The result should be `True`.

You can inspect the script's built-in help before running a conversion:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -Help
```

If PowerShell blocks script execution because of the configured execution policy, do not set the policy to `Unrestricted` as a general workaround. Check the policy with:

```powershell
Get-ExecutionPolicy -List
```

Follow your organization's policy if the computer is managed. On a personal computer, use a policy appropriate for your environment and only run scripts whose source you trust.

## 5. Run the script manually

Before running the script, verify that MarkItDown is available in the current PowerShell session:

```powershell
Get-Command markitdown
```

If this command fails, return to Section 3.

### 5.1 Display help

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -Help
```

The help output describes the parameters and the main processing rules.

### 5.2 Run it in the current folder

This is the usual way to use the tool:

1. Open the folder you want to process in File Explorer.
2. Right-click an empty area inside that folder.
3. Select **Open in Terminal**.
4. In the terminal, confirm that the current location is the folder you want to process:

```powershell
Get-Location
```

5. Run the script without specifying a path:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1"
```

The current PowerShell filesystem directory is automatically used as the source folder. By default, only the files directly inside that folder are processed; its subfolders are not included.

To include the subfolders as well, add `-Tree`:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -Tree
```

### 5.3 Process a folder by specifying its path

You can also process a folder without opening a terminal in that folder. Provide its path with `-SourcePath`:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -SourcePath "D:\Work\Reports"
```

To include subfolders:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -SourcePath "D:\Work\Reports" -Tree
```

The source folder can also be passed as the first positional argument:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" "D:\Work\Reports"
```

Always put quotation marks around paths containing spaces. For example:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -SourcePath "$HOME\My Documents\Research Papers" -Tree
```

### 5.4 Available parameters

| Parameter | Description |
|---|---|
| `-SourcePath` | Source folder. If omitted, the current PowerShell filesystem directory is used. |
| `-Tree` | Process the source folder and all visible subfolders recursively. |
| `-Help` | Display the built-in help information. |

The source folder can be supplied positionally as the first argument. Only one source folder is accepted. The script does not provide a custom destination parameter or an overwrite option.

## 6. Create the `mark-rec` alias

Typing the full script path every time is not necessary. You can create a PowerShell alias named `mark-rec` and then run the tool by entering that command.

The alias below is saved in your PowerShell profile, so it is loaded automatically when you open a new PowerShell session.

### Step 1 — Open or create your PowerShell profile

Run these commands:

```powershell
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $PROFILE) | Out-Null

if (-not (Test-Path -LiteralPath $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
}

notepad $PROFILE
```

This creates the profile folder and file if they do not already exist, then opens the profile in Notepad.

### Step 2 — Add the alias

Add this line to the profile:

```powershell
Set-Alias -Name mark-rec -Value "$HOME\Scripts\MarkitdownRecursive.ps1"
```

Save the file and close Notepad.

### Step 3 — Restart PowerShell and verify the alias

Close the current terminal and open a new PowerShell window. Run:

```powershell
Get-Alias mark-rec
```

PowerShell should show that `mark-rec` points to `MarkitdownRecursive.ps1`.

You can now run the tool with:

```powershell
mark-rec
```

To include the visible subfolders:

```powershell
mark-rec -Tree
```

The alias accepts the same parameters as the script. For example:

```powershell
mark-rec -SourcePath "D:\Work\Reports" -Tree
```

**Note:** PowerShell profiles are specific to the PowerShell host. If you use both Windows PowerShell 5.1 and PowerShell 7, add the alias to the profile of each host in which you want to use it.

## 7. Understand the output

The output folder is created **inside the source folder**. Its name is the source folder's name followed by ` Markdown`.

For example, processing:

```text
C:\Users\Alex\Documents
```

creates:

```text
C:\Users\Alex\Documents\Documents Markdown
```

The original source files are not modified or deleted.

### 7.1 Default mode — current folder only

Suppose the source folder contains:

```text
Documents\
├── report.pdf
├── notes.md
└── Projects\
    └── presentation.pptx
```

After running without `-Tree`:

```text
Documents\
├── report.pdf
├── notes.md
├── Projects\
│   └── presentation.pptx
└── Documents Markdown\
    ├── report.md
    └── notes.md
```

The `Projects` folder is not processed in default mode.

### 7.2 Recursive mode — `-Tree`

After running with `-Tree`:

```text
Documents\
├── report.pdf
├── notes.md
├── Projects\
│   └── presentation.pptx
└── Documents Markdown\
    ├── report.md
    ├── notes.md
    └── Projects Markdown\
        └── presentation.md
```

The output reproduces visible subdirectories. Each replicated subdirectory receives the suffix ` Markdown`. Empty visible subdirectories are also reproduced.

### 7.3 File handling rules

| Source entry | What happens |
|---|---|
| Visible regular non-Markdown file | Sent to MarkItDown for conversion, if it is within the selected processing scope. |
| Existing `.md` file | Copied byte-for-byte without conversion. |
| `.MD` or another case variant of `.md` | Treated as Markdown and copied; the destination extension is `.md`. |
| Hidden file | Skipped. |
| Hidden directory | Skipped, including its contents. |
| Symbolic link | Skipped; the target is not processed through the link. |
| Junction | Skipped; the target is not traversed through the junction. |
| Special filesystem entry | Skipped. |
| Existing destination file | Never overwritten. |
| Filename collision | The first successful result is kept; later collisions are skipped. |

The script considers an entry hidden if its name begins with a dot or Windows reports the Hidden attribute.

Other reparse-point entries, such as some cloud placeholders, are not automatically treated as symbolic links. Reading an online-only file may cause its cloud provider to download the file.

### 7.4 Output filenames

The script removes only the final extension and adds `.md`:

| Source filename | Output filename |
|---|---|
| `report.pdf` | `report.md` |
| `presentation.pptx` | `presentation.md` |
| `data.v2.xlsx` | `data.v2.md` |
| `README` | `README.md` |
| `notes.MD` | `notes.md` |

Existing Markdown files are copied without conversion. Other visible regular files are passed to MarkItDown without filtering by extension. Whether a file can actually be converted depends on the installed MarkItDown version and the optional dependencies available.

### 7.5 Existing files and filename collisions

The script never overwrites an existing destination file. This protects results from previous runs.

Two different source files may map to the same Markdown filename. For example:

```text
report.docx
report.pdf
```

Both would produce `report.md`. The script processes entries in deterministic ordinal order. The first candidate that successfully creates the destination is kept, and a later candidate with the same destination is skipped.

If you need to regenerate a result, inspect and back up the existing output before removing or moving it. The script intentionally has no automatic overwrite mode.

### 7.6 Temporary files

During processing, the script creates a uniquely named temporary directory inside the relevant destination directory. The temporary Markdown file is validated before it is moved into its final destination.

The script attempts to remove temporary directories after each file and performs a final cleanup pass if necessary. If Windows or another process prevents cleanup, the script reports a temporary-cleanup error. Check the reported path if that happens.

## 8. Read the final summary

At the end of a run, the script prints a summary similar to:

```text
================ MarkItDown Summary ================
Source:                        C:\Users\Alex\Documents
Source path resolution:        Physical filesystem path
Mode:                          Tree (-Tree)
Destination:                   C:\Users\Alex\Documents\Documents Markdown
Regular files found:           12
Successfully converted:        8
Failed conversions:            1
Existing Markdown copied:      2
Skipped (destination exists):  1
Skipped (name collision):      0
Skipped symbolic links/junctions: 0
Skipped special files:         0
Folder creation errors:        0
Traversal errors:              0
Temporary cleanup errors:      0
=====================================================
Process finished with errors. Review the messages above.
```

The numbers above are illustrative. Your actual summary depends on the source folder and the conversion results.

Important counters:

- **Regular files found:** regular files included in the selected processing scope.
- **Successfully converted:** non-Markdown files converted successfully.
- **Failed conversions:** files that could not be read, converted, validated, or saved.
- **Existing Markdown copied:** Markdown files copied without conversion.
- **Skipped (destination exists):** output paths that already existed.
- **Skipped (name collision):** a source file whose destination name was already generated during the current run.
- **Folder creation errors:** destination directories that could not be created or validated.
- **Traversal errors:** source entries or directories that could not be inspected.
- **Temporary cleanup errors:** temporary directories that could not be removed successfully.

A conversion failure does not automatically stop the remaining files from being processed. Review the messages and final summary to identify files that need attention.

## 9. Exit codes

| Code | Meaning |
|---:|---|
| `0` | Processing completed successfully. |
| `1` | Processing completed with one or more file, directory, traversal, or temporary-cleanup errors. |
| `2` | Invalid arguments, invalid source path, missing MarkItDown command, invalid output path, or another startup problem prevented processing. |
| `130` | Processing was interrupted with Ctrl+C. |

If a command is launched from another script or automation, its exit code can be read from `$LASTEXITCODE` when the script is invoked as a separate PowerShell process. For an interactive run, review the final summary and error messages.

## 10. Common workflows

The examples below first show the command using the full script path. When the `mark-rec` alias has been configured, the shorter equivalent is shown immediately after it.

### Workflow A — Convert the folder opened in Terminal

This is the recommended everyday workflow. In File Explorer, open the folder you want to process, right-click an empty area inside it, and choose **Open in Terminal**.

To convert only the files directly inside that folder:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1"
```

With the alias:

```powershell
mark-rec
```

No folder path is needed because the script automatically uses the terminal's current directory.

### Workflow B — Convert the folder and all its visible subfolders

Use this when you want to process a complete project, collection of reports, or directory tree:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -Tree
```

With the alias:

```powershell
mark-rec -Tree
```

The directory hierarchy is reproduced in the Markdown output.

### Workflow C — Process a different folder by path

Use this when the terminal is open somewhere else and you want to specify the source folder directly:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -SourcePath "D:\Projects\Research" -Tree
```

With the alias:

```powershell
mark-rec -SourcePath "D:\Projects\Research" -Tree
```

### Workflow D — Process a folder whose path contains spaces

Put the complete path in quotation marks:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1" -SourcePath "D:\My Documents\Research Papers" -Tree
```

With the alias:

```powershell
mark-rec -SourcePath "D:\My Documents\Research Papers" -Tree
```

### Workflow E — Convert a folder containing existing Markdown files

Run the script normally. Existing `.md` files are copied byte-for-byte; other supported files are converted. This lets you create a combined Markdown output without converting existing Markdown files again.

From a terminal opened in the source folder:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1"
```

With the alias:

```powershell
mark-rec
```

### Workflow F — Re-run after correcting failed files

1. Read the final summary and identify failed conversions.
2. Check that the required MarkItDown format support is installed.
3. Correct the source file if it is damaged or unreadable.
4. Inspect the existing output folder.
5. Back up or move any existing result that you intentionally want to regenerate.
6. Run the script again.

For a folder opened in Terminal:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1"
```

With the alias:

```powershell
mark-rec
```

Remember that existing destination files are not overwritten automatically.

## 11. Troubleshooting

### `markitdown` was not found in PATH

The script cannot locate the MarkItDown command in the current PowerShell session.

Check:

```powershell
Get-Command markitdown
py -m pip show markitdown
py -c "import sysconfig; print(sysconfig.get_path('scripts'))"
```

If `markitdown.exe` is in the printed Scripts directory, add that directory to the user `Path` and open a new PowerShell window.

### A document could not be converted

The format may not be supported by the installed MarkItDown version, or an optional dependency may be missing.

- Read the error printed for that file.
- Check the [official MarkItDown documentation](https://github.com/microsoft/markitdown).
- Install the required optional extra using `py -m pip`.
- Run the script again after verifying that the `markitdown` command works.

### An existing file was skipped

This is intentional. The script never overwrites an existing destination file. Inspect and back up the existing result before moving or deleting it.

### A file inside a hidden folder was not processed

Hidden files and folders are excluded. A folder is considered hidden if its name begins with a dot or it has the Windows Hidden attribute.

### A symbolic link or junction was skipped

This is intentional. The script does not follow symbolic links or junctions inside the source tree. Process the real target directory directly if you want its files included.

### The output folder could not be created or validated

The output root and nested destination directories must be real directories, not files, symbolic links, or junctions. Check the path reported by the script and verify that you have permission to create folders there.

### The script is blocked by PowerShell

Check the effective execution policies:

```powershell
Get-ExecutionPolicy -List
```

If the script was downloaded from a browser, first verify its source and use `Unblock-File` on that file. Do not weaken execution policy globally just to run an unfamiliar script. Follow organizational policy on managed computers.

### The `mark-rec` alias is not recognized

- Confirm that the `Set-Alias` line was saved in the profile shown by `$PROFILE`.
- Close and reopen the PowerShell window.
- If you use both Windows PowerShell and PowerShell 7, make sure the alias is added to the profile for the shell you opened.

You can also create the alias for the current session by running:

```powershell
Set-Alias -Name mark-rec -Value "$HOME\Scripts\MarkitdownRecursive.ps1"
```

### Temporary cleanup failed

The script attempts to remove temporary files and directories automatically. If cleanup fails, the final summary reports the number of cleanup errors and the console warning identifies the affected path. Close applications that may be holding files open, then inspect and remove the reported temporary directory if it is safe to do so.

## 12. Update the script and its dependencies

### Update MarkItDown

To update MarkItDown and its dependencies:

```powershell
py -m pip install --upgrade "markitdown[all]"
```

If you originally installed only selected extras, update using the same extras selection instead of switching to `all` unintentionally.

Verify the command afterwards:

```powershell
Get-Command markitdown
markitdown --help
```

### Update MarkitdownRecursive

Download the latest published script using the direct [MarkitdownRecursive.ps1 release download](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1) and replace your existing copy at:

```text
%USERPROFILE%\Scripts\MarkitdownRecursive.ps1
```

The alias continues to work because it points to this file path. If you saved the script somewhere else, update the alias in your PowerShell profile to match the new location.

## Additional resources

- [MarkdownTreeTools repository](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [GitHub Releases — download MarkitdownRecursive.ps1](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1)
- [Microsoft MarkItDown — installation and supported formats](https://github.com/microsoft/markitdown)
- [Python downloads for Windows](https://www.python.org/downloads/windows/)
- [Microsoft — using PowerShell aliases](https://learn.microsoft.com/powershell/scripting/learn/shell/using-aliases)
- [Microsoft — PowerShell profiles](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_profiles)
- [Microsoft — about PowerShell execution policies](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_execution_policies)

---

**For contributors:** The complete repository contains the PowerShell source code, automated tests, and development documentation. Those files are not required to use the standalone script.
