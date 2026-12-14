# MarkitdownRecursive — User Guide for PowerShell

[![Shell: PowerShell](https://img.shields.io/badge/Shell-PowerShell-5391FE?style=flat-square)](https://learn.microsoft.com/powershell/)
[![Converter: MarkItDown](https://img.shields.io/badge/Converter-MarkItDown-blue?style=flat-square)](https://github.com/microsoft/markitdown)
[![Download](https://img.shields.io/badge/Download-Latest%20Release-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1)

**Install the requirements, download a single PowerShell script, and convert your files to Markdown.**

This guide explains how to install the requirements on Windows, download MarkitdownRecursive, and use the tool.

**You do not need to install Git or clone the entire repository** to use the script. You only need the PowerShell script and a working installation of MarkItDown.

> **Platform:** Windows only. The script requires Windows PowerShell 5.1 or later and has been tested with Windows PowerShell 5.1 and PowerShell 7.7.0.

---

## Getting started

1. Install Python 3.14 if you do not already have Python 3.11 or later on your computer.
2. Install `pipx` and configure it in `PATH` by following the instructions in this guide.
3. Install MarkItDown using `pipx`.
4. Verify that the `markitdown` command is available in PowerShell.
5. Download `MarkitdownRecursive.ps1` from the latest release published on GitHub Releases.
6. Create the permanent `mark-rec` alias to run the tool with a shorter command.
7. Open a terminal in the folder you want to process and run `mark-rec`.

**Already have MarkItDown installed?** If you can run `markitdown` from the terminal and it works correctly, you can skip installing Python, `pipx`, and MarkItDown. You do not need to change your current installation; proceed directly to downloading the script.

The script creates a Markdown output folder **inside the source folder**. It does not modify or delete the original files.

## 1. Requirements

### 1.1 Operating system

- Windows 10 or Windows 11.
- An Internet connection for the initial installation of Python and MarkItDown.

This PowerShell implementation uses the Windows file system APIs.

### 1.2 PowerShell

Windows PowerShell 5.1 is included in supported Windows installations. You can also use PowerShell 7.

### 1.3 Python

MarkItDown is a Python application. Version 3.14 was used for the installation described in this guide. This was the version used while preparing the guide; follow the project's official instructions if the supported Python versions change.

## 2. Installing Python

You need Python 3.11 or later to install `pipx`. This guide uses Python 3.14.

You can install Python in either of the following two ways:

### Option A — Install from PowerShell using WinGet

If the WinGet package manager is available, open PowerShell and run:

```powershell
winget install --id Python.Python.3.14 -e
```

When the installation is complete, close PowerShell and open a new terminal. Check that Python is available:

```powershell
py --version
```

The displayed version should be Python 3.14.x.

### Option B — Use the Python installer

Download the installer for Windows from the official [Python downloads for Windows](https://www.python.org/downloads/windows/) page. Select the Python 3.14 installer for Windows (64-bit), which is the version used when preparing this guide.

Run the installer. Make sure to include Python Launcher and enable the **Add python.exe to PATH** option when it appears.

When the installation is complete, close PowerShell and open a new terminal. Check that Python was installed correctly:

```powershell
py --version
```

The displayed version should be Python 3.14.x.

> If you installed Python from the Microsoft Store and the `py` command is not available, use `python` instead in the installation commands in this guide.

## 3. Installing and configuring MarkItDown

MarkItDown converts documents. MarkitdownRecursive runs the `markitdown` command-line application; it does not include the converter or its Python packages.

**`pipx` is the official installation method for MarkItDown for MarkitdownRecursive**, in both the PowerShell and Zsh versions. `pipx` installs MarkItDown and its dependencies in an isolated environment, manages that environment automatically, and makes the `markitdown` command available in `PATH` without requiring you to activate or manually manage any virtual environment.

If you already have MarkItDown installed and the `markitdown` command works from the terminal, you can skip the installation steps in this section.

### Step 1 — Install pipx

The procedure depends on your operating system. Follow the instructions for your computer.

#### Windows — PowerShell

Install `pipx` for your user:

```powershell
py -m pip install --user pipx
```

Next, locate the directory where `pipx.exe` was installed and run `ensurepath` to add the required paths to your user `PATH`:

```powershell
$PipxScripts = py -c "import sysconfig; print(sysconfig.get_path('scripts', scheme='nt_user'))"
& (Join-Path $PipxScripts "pipx.exe") ensurepath
```

Close PowerShell and open a new window for the `PATH` changes to take effect.

#### macOS — Terminal (Zsh)

If you have [Homebrew](https://brew.sh/) installed, run:

```zsh
brew install pipx
pipx ensurepath
```

Close and reopen the terminal after running the commands.

#### Linux — Terminal

On Ubuntu 23.04 or later and Debian 12 or later, use:

```bash
sudo apt update
sudo apt install pipx
pipx ensurepath
```

On Fedora, use:

```bash
sudo dnf install pipx
pipx ensurepath
```

For other distributions, consult the official [`pipx` installation instructions](https://pipx.pypa.io/stable/how-to/install-pipx.html) and use the package provided by the distribution when available.

### Step 2 — Verify pipx

Open a new terminal and run:

```powershell
pipx --version
```

The installed version number should be displayed. If the command is not recognized, check that you ran `pipx ensurepath` and restart the terminal.

### Step 3 — Install MarkItDown

To support the widest possible range of formats, install MarkItDown together with all its optional dependencies:

```powershell
pipx install "markitdown[all]"
```

This is the standard procedure for new installations. Alternative installations using `pip` are not documented to avoid different configurations among users.

#### Selective installation — only the formats you need

If you do not need every format, you can install only the optional dependencies corresponding to the file types you intend to convert. For example, to support PDF, Word, PowerPoint, and Excel:

```powershell
pipx install "markitdown[pdf,docx,pptx,xlsx,xls]"
```

The extras in this example correspond to:

- `pdf`: PDF documents (`.pdf`).
- `docx`: Word documents (`.docx`).
- `pptx`: PowerPoint presentations (`.pptx`).
- `xlsx`: Excel spreadsheets (`.xlsx`).
- `xls`: Older-format Excel spreadsheets (`.xls`).

Replace or remove the names inside the brackets according to the formats you need. You can combine several extras by separating them with commas, but keep the quotation marks around the entire specification.

**Important:** Use one of the two installation commands: `markitdown[all]` to install all integrations, or the selective list to install only some of them. If you previously installed MarkItDown with a different selection of extras and want to change it, first uninstall that `pipx` installation and then install the new selection:

```powershell
pipx uninstall markitdown
pipx install "markitdown[pdf,docx,pptx,xlsx,xls]"
```

The available formats and extras may change between MarkItDown versions. Consult the [official MarkItDown project](https://github.com/microsoft/markitdown) for the current list and installation instructions.

### Step 4 — Verify MarkItDown

In PowerShell, run:

```powershell
Get-Command markitdown
markitdown --help
```

The first command should display the location of the `markitdown` executable. The second should display the converter's help information.

If both commands work, MarkItDown is ready to be used by MarkitdownRecursive.

## 4. Downloading MarkitdownRecursive

You only need the PowerShell script:

`MarkitdownRecursive.ps1`

### Step 1 — Create a folder for scripts

```powershell
New-Item -ItemType Directory -Force -Path "$HOME\Scripts"
```

### Step 2 — Download the script

Use the direct download link for the latest version published on GitHub Releases:

[**⬇️ Download MarkitdownRecursive.ps1**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1)

Save the file to:

```text
%USERPROFILE%\Scripts\MarkitdownRecursive.ps1
```

If you download it using a browser, make sure the file extension is `.ps1`, not `.txt`.

### Step 3 — Unblock the downloaded script

Windows may mark scripts downloaded from a browser as files originating from the Internet. Unblock the script:

```powershell
Unblock-File -LiteralPath "$HOME\Scripts\MarkitdownRecursive.ps1"
```

This removes the downloaded-file mark from this script. It does not change the PowerShell execution policy at the computer or user level.

### Step 4 — Check the file

```powershell
Test-Path -LiteralPath "$HOME\Scripts\MarkitdownRecursive.ps1"
```

The result should be `True`.

The script's built-in help (`-Help`) will be available after you create the `mark-rec` alias, as explained in section 5.

If PowerShell blocks the script because of the configured execution policy, do not set `Unrestricted` as a general solution. Check the policy with:

```powershell
Get-ExecutionPolicy -List
```

If the computer is managed by an organization, follow its policies. On a personal computer, use an execution policy appropriate for your environment and run only scripts from trusted sources.

## 5. Running the script manually

### 5.1 Creating the permanent `mark-rec` alias

To avoid typing the full script path every time you want to use it, create a permanent PowerShell alias named `mark-rec`. The alias will be saved in your PowerShell profile and loaded automatically whenever you open a new session.

#### Step 1 — Open or create your PowerShell profile

Run these commands:

```powershell
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $PROFILE) | Out-Null

if (-not (Test-Path -LiteralPath $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
}

notepad $PROFILE
```

This creates the profile folder and file if they do not already exist, and then opens the profile in Notepad.

#### Step 2 — Add the alias

Add this line to the profile:

```powershell
Set-Alias -Name mark-rec -Value "$HOME\Scripts\MarkitdownRecursive.ps1"
```

Save the file and close Notepad.

#### Step 3 — Restart PowerShell and verify the alias

Close the current terminal and open a new PowerShell window. Run:

```powershell
Get-Alias mark-rec
```

PowerShell should show that `mark-rec` points to `MarkitdownRecursive.ps1`.

From now on, use `mark-rec` to run the tool. If you choose not to create the alias, you can start the script by typing its path directly:

```powershell
& "$HOME\Scripts\MarkitdownRecursive.ps1"
```

The remaining examples in this guide use the `mark-rec` alias.

> PowerShell profiles are specific to each runtime environment. If you use both Windows PowerShell 5.1 and PowerShell 7, add the alias to each one's profile so that you can use it in both.

### 5.2 Displaying the help

```powershell
mark-rec -Help
```

The help displays the parameters and the main processing rules.

### 5.3 Running it in the current folder

This is the usual way to use the tool:

1. In File Explorer, open the folder you want to process.
2. Right-click an empty area inside that folder.
3. Select **Open in Terminal**.
4. In the terminal, confirm that the current location is the folder you want to process:

```powershell
Get-Location
```

5. Run the script:

```powershell
mark-rec
```

PowerShell's current file system directory is automatically used as the source folder. By default, only files directly inside that folder are processed; subfolders are not included.

To include subfolders as well, add `-Tree`:

```powershell
mark-rec -Tree
```

### 5.4 Processing a folder by specifying its path

You can also process a folder without opening a terminal inside it. Provide its path using `-SourcePath`:

```powershell
mark-rec -SourcePath "D:\Work\Reports"
```

To include subfolders:

```powershell
mark-rec -SourcePath "D:\Work\Reports" -Tree
```

The source folder can also be passed as the first positional argument:

```powershell
mark-rec "D:\Work\Reports"
```

Always use quotation marks around paths that contain spaces. For example:

```powershell
mark-rec -SourcePath "$HOME\My Documents\Research Papers" -Tree
```

### 5.5 Available parameters

| Parameter | Description |
|---|---|
| `-SourcePath` | Source folder. If omitted, the current PowerShell file system directory is used. |
| `-Tree` | Recursively processes the source folder and all its visible subfolders. |
| `-Help` | Displays the built-in help information. |

The source folder can be provided as the first positional argument. Only one source folder is accepted. The script does not provide a parameter for specifying a custom destination or an option to overwrite files.

## 6. Understanding the results

The output folder is created **inside the source folder**. Its name is the source folder's name followed by ` Markdown`.

For example, when processing:

```text
C:\Users\Alex\Documents
```

the following folder is created:

```text
C:\Users\Alex\Documents\Documents Markdown
```

The original files are not modified or deleted.

### 6.1 Default mode — Current folder only

Suppose the source folder contains:

```text
Documents\
├── report.pdf
├── notes.md
└── Projects\
    └── presentation.pptx
```

After running the script without `-Tree`:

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

The `Projects` folder is not processed in the default mode.

### 6.2 Recursive mode — `-Tree`

After running the script with `-Tree`:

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

The output reproduces the visible subdirectories. Each reproduced subdirectory receives the ` Markdown` suffix. Visible empty subdirectories are also reproduced.

### 6.3 File processing rules

| Source entry | Behavior |
|---|---|
| Visible regular file that is not Markdown | Sent to MarkItDown for conversion, if it is within the scope of the selected processing mode. |
| Existing `.md` file | Copied byte for byte, without conversion. |
| `.MD` or another uppercase/lowercase variation of `.md` | Recognized as Markdown and copied; the destination extension is normalized to `.md`. |
| Hidden file | Skipped. |
| Hidden directory | Skipped, including its contents. |
| Symbolic link | Skipped; its target is not processed through the link. |
| Junction | Skipped; its target is not traversed. |
| Special file system entry | Skipped. |
| Existing destination file | Never overwritten. |
| Name collision | The first successful result is kept; subsequent collisions are skipped. |

The script considers an entry hidden if its name begins with a dot or if Windows reports that it has the Hidden attribute.

Other `reparse point` entries, such as some cloud storage service placeholders, are not automatically treated as symbolic links. Reading a file that is available online only may cause the cloud storage provider to download it.

### 6.4 Output file names

The script removes only the last extension and adds `.md`:

| Source file name | Output file name |
|---|---|
| `report.pdf` | `report.md` |
| `presentation.pptx` | `presentation.md` |
| `data.v2.xlsx` | `data.v2.md` |
| `README` | `README.md` |
| `notes.MD` | `notes.md` |

Existing Markdown files are copied without conversion. The other visible regular files are sent to MarkItDown without filtering by extension. Whether they can be converted depends on the installed version of MarkItDown and the available optional dependencies.

### 6.5 Existing files and name collisions

The script never overwrites an existing destination file. This protects the results of previous runs.

Two different source files may generate the same Markdown file name. For example:

```text
report.docx
report.pdf
```

Both would produce `report.md`. The script processes entries in a deterministic ordinal order. The first candidate file that successfully creates the destination is kept, while any subsequent candidate with the same destination is skipped.

If you need to generate a result again, review and back up the existing file before deleting or moving it. The script intentionally does not include an automatic overwrite mode.

### 6.6 Temporary files

During processing, the script creates a uniquely named temporary directory inside the corresponding destination directory. The temporary Markdown file is validated before being moved to its final destination.

The script attempts to delete the temporary directories after processing each file and performs a final cleanup if necessary. If Windows or another process prevents cleanup, the script reports a temporary-file cleanup error. If this happens, check the specified path.

## 7. Interpreting the final summary

When a run finishes, the script displays a summary similar to the following:

```text
================ MarkItDown Summary ================
Source:                         C:\Users\Alex\Documents
Source path resolution:         Physical filesystem path
Mode:                           Tree (-Tree)
Destination:                    C:\Users\Alex\Documents\Documents Markdown
Regular files found:            12
Successfully converted:         8
Failed conversions:             1
Existing Markdown copied:       2
Skipped (destination exists):   1
Skipped (name collision):        0
Skipped symbolic links/junctions: 0
Skipped special files:           0
Folder creation errors:          0
Traversal errors:                0
Temporary cleanup errors:        0
=====================================================
Process finished with errors. Review the messages above.
```

The values above are illustrative. The actual summary will depend on the source folder and the conversion results.

Important counters:

- **Regular files found:** Regular files included within the scope of the selected processing mode.
- **Successfully converted:** Files that were not Markdown and were converted successfully.
- **Failed conversions:** Files that could not be read, converted, validated, or saved.
- **Existing Markdown copied:** Markdown files copied without conversion.
- **Skipped (destination exists):** Output paths that already existed.
- **Skipped (name collision):** A source file whose destination name had already been generated during the current run.
- **Folder creation errors:** Destination directories that could not be created or validated.
- **Traversal errors:** Source entries or directories that could not be inspected.
- **Temporary cleanup errors:** Temporary directories that could not be deleted successfully.

A conversion error does not automatically stop the processing of the remaining files. Review the messages and the final summary to identify the files that require attention.

## 8. Exit codes

| Code | Meaning |
|---:|---|
| `0` | Processing completed successfully. |
| `1` | Processing completed with one or more file, directory, traversal, or temporary-file cleanup errors. |
| `2` | The arguments, source path, or destination path were invalid, the MarkItDown command was not found, or another initial problem prevented processing from starting. |
| `130` | Processing was interrupted using Ctrl+C. |

If you run the command from another script or automation process, the exit code can be retrieved using `$LASTEXITCODE` when the script is launched as a separate PowerShell process. In an interactive run, review the final summary and error messages.

## 9. Common workflows

The following examples use the permanent `mark-rec` alias created at the beginning of section 5.

### Workflow A — Convert the folder opened in Terminal

This is the recommended workflow for everyday use. In File Explorer, open the folder you want to process, right-click an empty area inside it, and select **Open in Terminal**.

To convert only the files directly inside that folder:

```powershell
mark-rec
```

You do not need to specify a path because the script automatically uses the terminal's current directory.

### Workflow B — Convert the folder and all its visible subfolders

Use this option when you want to process an entire project, a collection of reports, or a directory tree:

```powershell
mark-rec -Tree
```

The directory hierarchy is reproduced in the Markdown output folder.

### Workflow C — Process another folder by specifying its path

Use this option when the terminal is open in another location and you want to specify the source folder directly:

```powershell
mark-rec -SourcePath "D:\Projects\Research" -Tree
```

### Workflow D — Process a folder whose path contains spaces

Enclose the full path in quotation marks:

```powershell
mark-rec -SourcePath "D:\My Documents\Research Papers" -Tree
```

### Workflow E — Convert a folder that contains existing Markdown files

Run the script normally. Existing `.md` files are copied byte for byte; the other compatible files are converted. This lets you create a combined Markdown output without converting existing Markdown files again.

From a terminal opened in the source folder:

```powershell
mark-rec
```

### Workflow F — Run again after fixing files that failed

1. Read the final summary and identify the failed conversions.
2. Check that MarkItDown has the required support installed for the corresponding format.
3. Fix the source file if it is damaged or cannot be read.
4. Inspect the existing output folder.
5. Back up or move any existing result that you want to generate again.
6. Run the script again.

For a folder opened in Terminal:

```powershell
mark-rec
```

Remember that existing destination files are not overwritten automatically.

## 10. Troubleshooting

### `markitdown` was not found in PATH

The script cannot locate the MarkItDown command in the current PowerShell session.

Check:

```powershell
Get-Command markitdown
pipx list
pipx ensurepath
```

Check that `pipx list` shows MarkItDown. If it does not, install it using `pipx install "markitdown[all]"` or use the selective installation described in step 3. After running `pipx ensurepath`, close and reopen PowerShell.

### A document could not be converted

The format may not be supported by the installed version of MarkItDown, or an optional dependency may be missing.

- Read the error displayed for that file.
- Consult the [official MarkItDown documentation](https://github.com/microsoft/markitdown) to check which extra that format requires.
- If an extra is missing, change the installation selection by following the instructions in step 3. Include all the extras you want to keep in the new command.
- Run the script again after verifying that the `markitdown` command works.

### An existing file was skipped

This behavior is intentional. The script never overwrites an existing destination file. Inspect and back up the result before moving or deleting it.

### A file inside a hidden folder was not processed

Hidden files and directories are excluded. A folder is considered hidden if its name begins with a dot or it has the Windows Hidden attribute.

### A symbolic link or junction was skipped

This behavior is intentional. The script does not follow symbolic links or junctions inside the source tree. Process the actual target directory directly if you want to include its files.

### The output folder could not be created or validated

The root output folder and nested destination directories must be real directories, not files, symbolic links, or junctions. Check the path reported by the script and make sure you have permission to create folders there.

### PowerShell blocks the script

Check the effective execution policies:

```powershell
Get-ExecutionPolicy -List
```

If you downloaded the script using a browser, first verify its source and use `Unblock-File` on that file. Do not globally weaken the execution policy just to run an unknown script. On managed computers, follow your organization's policies.

### The `mark-rec` alias is not recognized

- Check that the `Set-Alias` line was saved in the profile indicated by `$PROFILE`.
- Close and reopen the PowerShell window.
- If you use Windows PowerShell and PowerShell 7, make sure the alias has been added to the profile corresponding to the environment you opened.

You can also create the alias for the current session only by running:

```powershell
Set-Alias -Name mark-rec -Value "$HOME\Scripts\MarkitdownRecursive.ps1"
```

### Temporary-file cleanup failed

The script attempts to automatically delete temporary files and directories. If cleanup fails, the final summary reports the number of errors, and a warning in the console identifies the affected path. Close any applications that may be using those files, then inspect and delete the specified temporary directory if it is safe to do so.

## 11. Updating the script and its dependencies

### Updating MarkItDown

To update MarkItDown to the latest available version:

```powershell
pipx upgrade markitdown
```

Then check that the command still works:

```powershell
Get-Command markitdown
markitdown --help
```

### Updating MarkitdownRecursive

Download the latest script published using the direct [MarkitdownRecursive.ps1 download link from Releases](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1) and replace your current copy at:

```text
%USERPROFILE%\Scripts\MarkitdownRecursive.ps1
```

The alias will continue to work because it points to this file path. If you saved the script in another location, update the alias in your PowerShell profile to match the new path.

## Additional resources

- [MarkdownTreeTools repository](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [GitHub Releases — Download MarkitdownRecursive.ps1](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1)
- [Microsoft MarkItDown — Installation and supported formats](https://github.com/microsoft/markitdown)
- [pipx — Official installation instructions](https://pipx.pypa.io/stable/how-to/install-pipx.html)
- [Python downloads for Windows](https://www.python.org/downloads/windows/)
- [Microsoft Learn — Install Python from the terminal using WinGet](https://learn.microsoft.com/en-us/windows/dev-environment/python)
- [Microsoft — Using aliases in PowerShell](https://learn.microsoft.com/powershell/scripting/learn/shell/using-aliases)
- [Microsoft — PowerShell profiles](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_profiles)
- [Microsoft — PowerShell execution policies](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_execution_policies)

---

**For contributors:** The complete repository contains the PowerShell source code, automated tests, and development documentation. These files are not required to use the standalone script.
