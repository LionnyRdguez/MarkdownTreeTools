# MarkitdownRecursive — User Guide for Zsh

[![Shell: Zsh](https://img.shields.io/badge/Shell-Zsh-4EAA25?style=flat-square)](https://www.zsh.org/)
[![Python: 3.10–3.14](https://img.shields.io/badge/Python-3.10--3.14-3776AB?style=flat-square)](https://www.python.org/)
[![Download](https://img.shields.io/badge/Download-Standalone%20File-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh)

**Install the dependencies, download a single file, and run the script.**

You do **not** need to clone the repository, install Git, or download the entire project. The standalone script is all you need, along with its external dependencies.

---

## Getting started

1. Install the dependencies for your operating system.
2. Install a compatible version of Python and MarkItDown.
3. Download `MarkitdownRecursive.zsh` to `~/Scripts/`.
4. Run it on a folder. By default, it processes only the files directly inside that folder. Add `--tree` to recursively process its visible subfolders.

> **Recommended environment:** Ubuntu on WSL2 or a native Linux distribution with GNU Findutils and GNU Coreutils. Instructions for macOS are also provided below.

## 1. Install system dependencies

Select the instructions for your operating system.

<details>
<summary><strong>Windows — WSL2 with Ubuntu</strong></summary>

### Step 1 — Install WSL2

Open PowerShell as an administrator:

```powershell
wsl --install
```

Restart Windows if prompted. Open Ubuntu from the Start menu and complete the initial setup.

If WSL is already installed, you can check the installed distributions and the version they are using:

```powershell
wsl --list --verbose
```

### Step 2 — Install the packages

In the Ubuntu terminal:

```bash
sudo apt update

sudo apt install -y \
    zsh \
    findutils \
    coreutils \
    python3 \
    curl
```

### Step 3 — Check Python

```bash
python3 --version
```

Continue to [Install Python and MarkItDown](#2-install-python-and-markitdown).

[Microsoft: Install WSL](https://learn.microsoft.com/windows/wsl/install/)

</details>

<details>
<summary><strong>Linux — Ubuntu / Debian</strong></summary>

```bash
sudo apt update

sudo apt install -y \
    zsh \
    findutils \
    coreutils \
    python3 \
    curl
```

Check the Python version:

```bash
python3 --version
```

If your distribution's default Python version is outside the range supported by MarkItDown, install a compatible interpreter before continuing.

</details>

<details>
<summary><strong>Linux — Fedora</strong></summary>

```bash
sudo dnf install -y \
    zsh \
    findutils \
    coreutils \
    python3 \
    curl
```

Check the system Python version:

```bash
python3 --version
```

On Fedora 45, if you need an interpreter within the range supported by MarkItDown, install Python 3.14:

```bash
sudo dnf install -y python3.14
python3.14 --version
```

Later, use `--python python3.14` when installing MarkItDown with pipx.

</details>

<details>
<summary><strong>Linux — Arch Linux</strong></summary>

```bash
sudo pacman -Syu --needed \
    zsh \
    findutils \
    coreutils \
    python \
    python-pip \
    curl
```

Check the Python version:

```bash
python --version
```

If the system Python version is outside the range supported by MarkItDown, install a compatible interpreter before continuing.

</details>

<details>
<summary><strong>macOS — Homebrew</strong></summary>

### Step 1 — Install Homebrew

If you do not have Homebrew installed, follow its official instructions: [brew.sh](https://brew.sh/).

### Step 2 — Install Python and GNU utilities

```bash
brew update

brew install \
    zsh \
    python@3.14 \
    findutils \
    coreutils
```

### Step 3 — Put GNU utilities at the beginning of PATH

macOS includes BSD versions of some commands. MarkitdownRecursive requires the GNU versions of `find`, `sort`, `mv`, and other utilities.

Add Homebrew's GNU command directories to your Zsh configuration:

```bash
echo 'export PATH="$(brew --prefix findutils)/libexec/gnubin:$(brew --prefix coreutils)/libexec/gnubin:$PATH"' >> "$HOME/.zshrc"
```

Reload the configuration:

```bash
source "$HOME/.zshrc"
```

If you run the script from Bash or another shell, make sure the same GNU directories are also included in that shell's `PATH`. The script inherits the environment of the shell that starts it.

### Step 4 — Verify the GNU utilities

```bash
find --version
sort --version
mv --version
```

The output must identify them as GNU implementations.

References: [Homebrew Findutils](https://formulae.brew.sh/formula/findutils) · [Homebrew Coreutils](https://formulae.brew.sh/formula/coreutils).

</details>

### Install pipx and configure it in PATH

**pipx is the official and recommended method for installing MarkItDown** for both the Zsh and PowerShell versions of MarkitdownRecursive.

pipx installs each Python application in an isolated environment, keeps its dependencies separate from those of other applications, and manages that environment automatically. It also places the application's commands in a directory included in `PATH`, allowing you to run `markitdown` from the terminal without activating a virtual environment.

Installing pipx requires Python 3.11 or later. Select the instructions for your system:

#### Windows — PowerShell

With Python installed, open PowerShell and run:

```powershell
py -m pip install --user pipx
py -m pipx ensurepath
```

`ensurepath` configures the user's `PATH` to include the pipx location and the directory where pipx exposes installed commands. Close and reopen PowerShell for the changes to take effect.

#### Linux — Ubuntu / Debian

```bash
sudo apt update
sudo apt install -y pipx
pipx ensurepath
```

#### Linux — Fedora

```bash
sudo dnf install -y pipx
pipx ensurepath
```

#### Linux — Arch Linux

```bash
sudo pacman -S --needed python-pipx
pipx ensurepath
```

On Linux, pipx usually exposes installed commands in `~/.local/bin`. `pipx ensurepath` adds that directory to `PATH` when necessary.

#### macOS — Homebrew

```bash
brew install pipx
pipx ensurepath
```

On macOS, pipx also usually exposes installed commands in `~/.local/bin`. `pipx ensurepath` configures `PATH` so the terminal can find them.

After running `pipx ensurepath`, close and reopen the terminal. Check that pipx is available:

```bash
pipx --version
```

If the command displays a version, pipx is installed and available in `PATH`. Continue with the MarkItDown installation.

Official documentation: [Install pipx](https://pipx.pypa.io/stable/how-to/install-pipx.html) · [Configure pipx paths](https://pipx.pypa.io/latest/how-to/configure-paths.html).

### Required GNU utility features

The script uses GNU-specific options:

| Command | Required options |
|---|---|
| `find` | `-samefile`, `-print0` |
| `sort` | `-z` |
| `mv` | `-nT` |

When it starts, the script checks that `sort -z` is available. You can check it manually with:

```bash
sort -z </dev/null
```

On macOS, verify that `find`, `sort`, and `mv` are the GNU versions and not the default BSD versions.

## 2. Install Python and MarkItDown

MarkItDown supports **Python 3.10 through 3.14**. pipx requires Python 3.11 or later to install and create the environments it manages; for this procedure, use an interpreter between Python 3.11 and 3.14.

### Step 1 — Install MarkItDown

To support the widest possible range of formats, install MarkItDown with all its optional dependencies:

```bash
pipx install "markitdown[all]"
```

This command installs MarkItDown with all available optional integrations.

On Fedora 45, if you installed Python 3.14 in the previous section, explicitly specify that interpreter:

```bash
pipx install --python python3.14 "markitdown[all]"
```

#### Selective installation — only the formats you need

You do not have to install every optional integration. If you only need to convert specific types of documents, you can install the corresponding extras. For example, to support PDF, Word, PowerPoint, and Excel:

```bash
pipx install "markitdown[pdf,docx,pptx,xlsx,xls]"
```

The extras in this example correspond to:

- `pdf`: PDF documents (`.pdf`).
- `docx`: Word documents (`.docx`).
- `pptx`: PowerPoint presentations (`.pptx`).
- `xlsx`: Excel spreadsheets (`.xlsx`).
- `xls`: Older-format Excel spreadsheets (`.xls`).

You can replace or remove the names inside the brackets according to the formats you need. Combine multiple extras by separating them with commas, and keep the quotation marks around the entire specification.

**Important:** use one of the two installation commands: `markitdown[all]` to install all integrations, or a selective list to install only some of them. If you have already installed MarkItDown with pipx and want to change the selected extras, first remove that installation and then run the appropriate command:

```bash
pipx uninstall markitdown
pipx install "markitdown[pdf,docx,pptx,xlsx,xls]"
```

On Fedora 45, if you need to select Python 3.14, add `--python python3.14` to the `pipx install` command.

The available formats and extras may change between MarkItDown versions. Check the [official MarkItDown project](https://github.com/microsoft/markitdown) for the current list and installation instructions.

If your system uses a default interpreter outside the supported range, install and select a compatible version of Python first.

**If you already have MarkItDown installed and can run the `markitdown` command from the terminal, you can skip the pipx and MarkItDown installation steps** and continue to the next section.

### Step 2 — Verify the installation

Open a new terminal and run:

```bash
command -v markitdown
markitdown --help
```

`command -v markitdown` should display the path to the executable, and `markitdown --help` should display its usage information. If both commands work, MarkItDown is ready to use with MarkitdownRecursive.

Check the [official MarkItDown documentation](https://github.com/microsoft/markitdown) for more information about its supported formats.

## 3. Download the script

You only need this file:

`MarkitdownRecursive.zsh`

Create a `Scripts` folder in your home directory:

```bash
mkdir -p "$HOME/Scripts"
```

### Option A — Download from a browser

[**⬇️ Download MarkitdownRecursive.zsh**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh)

This link downloads the script file attached to the latest GitHub Release. Use the release download to get a stable version intended for users.

Save the downloaded file here:

```text
~/Scripts/MarkitdownRecursive.zsh
```

**For WSL users downloading from a Windows browser:** the browser will usually save files in the Windows Downloads folder, not directly in the Linux home directory. From Ubuntu, you can copy the downloaded file to `~/Scripts/` with the following command (replace `<WindowsUser>` with your Windows account name):

```bash
cp "/mnt/c/Users/<WindowsUser>/Downloads/MarkitdownRecursive.zsh" \
   "$HOME/Scripts/MarkitdownRecursive.zsh"
```

You can also open your WSL distribution's `Scripts` folder from Windows File Explorer and copy and paste the downloaded file directly into that folder.

When you copy the file from Windows to the WSL folder, Windows may create an additional file next to the script named `MarkitdownRecursive.zsh:Zone.Identifier`. This is a helper file containing information that indicates the script was downloaded from the Internet. It is not part of the script, and you can delete it without affecting how the script works.

### Option B — Download from the terminal

Run:

```bash
curl -fL \
    "https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh" \
    -o "$HOME/Scripts/MarkitdownRecursive.zsh"
```

`curl -fL` follows redirects and fails if an HTTP error occurs; `-o` saves the file to the specified location.

### Make the script executable

Run this command regardless of which download method you chose:

```bash
chmod +x "$HOME/Scripts/MarkitdownRecursive.zsh"
```

Your installation should now have this structure:

```text
Home directory
└── Scripts/
    └── MarkitdownRecursive.zsh
```

Common locations are:

- Linux / WSL2: `/home/your-user/Scripts/MarkitdownRecursive.zsh`
- macOS: `/Users/your-user/Scripts/MarkitdownRecursive.zsh`

> **You can now run the script.**

## 4. Run the script

### Create a permanent alias

To avoid typing the full script path every time you want to use it, create the permanent `mark-rec` alias. This allows you to run it from any directory by typing only the alias.

In Zsh, add the alias to your `~/.zshrc` configuration file:

```zsh
touch "$HOME/.zshrc"
if ! grep -q '^alias mark-rec=' "$HOME/.zshrc"; then
    cat >> "$HOME/.zshrc" <<'EOF'
alias mark-rec='"$HOME/Scripts/MarkitdownRecursive.zsh"'
EOF
fi

source "$HOME/.zshrc"
```

The change is permanent and will be applied automatically in new Zsh terminals. The `source` command also activates it in the current terminal.

All examples in this section use `mark-rec`. If you choose not to create the alias, the equivalent full path is `"$HOME/Scripts/MarkitdownRecursive.zsh"`.

### Display the help

```bash
mark-rec --help
```

You can also use `-h`:

```bash
mark-rec -h
```

### Process a specific folder — default mode

For example, to process your Documents folder:

```bash
mark-rec "$HOME/Documents"
```

By default, the script processes only regular files directly inside the source folder. It does **not** process files in subfolders or create corresponding subfolders in the output directory.

### Process a folder and all its visible subfolders — recursive mode

Add `--tree` to process the source folder and all its visible subfolders recursively:

```bash
mark-rec "$HOME/Documents" --tree
```

The option can also appear before the folder argument:

```bash
mark-rec --tree "$HOME/Documents"
```

Both forms have the same effect. In recursive mode, the output reproduces the visible directory structure, including empty subfolders.

### Process the current folder

Move to the folder you want to process:

```bash
cd "$HOME/Documents"
```

Run the alias without specifying a folder:

```bash
mark-rec
```

The current working directory will be used as the source. To process it recursively:

```bash
mark-rec --tree
```

### Process a folder whose name begins with a hyphen

Use `--` to tell the script that the next argument is the folder path, not an option:

```bash
mark-rec -- "-source-folder"
```

You can combine it with recursive mode:

```bash
mark-rec --tree -- "-source-folder"
```

### Available arguments

| Argument | Description |
|---|---|
| `folder` | Optional source directory. If omitted, the current working directory is used. |
| `--tree` | Processes the source folder and all its visible subfolders recursively. |
| `-h` | Displays the help. |
| `--help` | Displays the help. |
| `--` | Treats the next argument as the source folder, even if its name begins with `-`. |

The `--tree` option can appear before or after the source folder. Only one source directory can be specified. Unknown or repeated options are rejected. The script does not provide an argument for customizing the destination or an option to overwrite files.

## 5. Understand the results

The output folder is created **inside the source folder**. Its name is the source folder's name followed by ` Markdown`.

The processing mode determines which source items are included in the output:

### Default mode — current folder only

The script processes files directly inside the source folder. It does not process or reproduce subfolders.

**Before**

```text
Documents/
├── report.pdf
├── notes.md
└── Projects/
    └── presentation.pptx
```

**After running without `--tree`**

```text
Documents/
├── report.pdf
├── notes.md
├── Projects/
│   └── presentation.pptx
└── Documents Markdown/
    ├── report.md
    └── notes.md
```

### Recursive mode — `--tree`

The script processes files in the source folder and all its visible subfolders. It reproduces the directory structure and appends ` Markdown` to the name of each output subfolder. Visible empty subfolders are also reproduced.

**After running with `--tree`**

```text
Documents/
├── report.pdf
├── notes.md
├── Projects/
│   └── presentation.pptx
└── Documents Markdown/
    ├── report.md
    ├── notes.md
    └── Projects Markdown/
        └── presentation.md
```

The original files in the source folder are not modified or deleted.

### File processing rules

| Source item | What happens |
|---|---|
| Visible regular file that is not Markdown | It is sent to MarkItDown for conversion, provided it is within the scope of the selected processing mode. |
| Existing `.md` file | It is copied byte for byte, without conversion. |
| `.MD` and other uppercase/lowercase variants of `.md` | They are copied, and the extension is normalized to `.md`. |
| Hidden file or directory | It is skipped, including the contents of hidden directories. |
| Symbolic link | It is skipped; the target is not processed through the link. |
| Special filesystem entry | It is skipped. |
| Existing destination file | It is never overwritten. |
| Filename collision | The first successful result is kept; subsequent collisions are skipped. |

Only the final extension is removed:

```text
report.pdf       → report.md
data.v2.xlsx     → data.v2.md
README           → README.md
```

The script recognizes `.md` files without distinguishing between uppercase and lowercase. Other visible regular files are sent to MarkItDown without filtering by extension. Whether they can actually be converted depends on the installed version of MarkItDown and the optional dependencies you installed.

### Existing results and filename collisions

The script never overwrites an existing destination file. This applies both to files left over from previous runs and to collisions that occur during the same run.

For example, `report.docx` and `report.pdf` generate the same destination: `report.md`. Files are processed in deterministic lexicographic order; the first candidate that successfully creates the destination is kept, and any later file with the same destination is skipped.

If you need to generate a file again, review and back up the existing result before deleting or moving it.

### Understanding the final execution summary

When it finishes, MarkitdownRecursive displays a summary containing the processed folder, the selected mode, and the execution results. For example:

```text
================ MarkItDown Summary ================
Source:                        /home/alex/Documents
Mode:                          Tree (--tree)
Destination:                   /home/alex/Documents/Documents Markdown
Regular files found:           12
Successfully converted:        8
Failed conversions:            1
Existing Markdown copied:      2
Skipped (destination exists):  1
Skipped (name collision):      0
Skipped symlinks:              0
Skipped special files:          0
Folder creation errors:        0
Traversal errors:              0
Temporary cleanup errors:      0
====================================================
Process finished with errors. Review the messages above.
```

The values are illustrative. The actual summary depends on the files found and the results of the run.

The main fields mean the following:

- **Source:** absolute path of the source folder.
- **Mode:** processing mode. `Current folder only` means that only the source folder was processed; `Tree (--tree)` means that its visible subfolders were also traversed.
- **Destination:** path of the folder where the Markdown results are saved.
- **Regular files found:** number of visible regular files included within the scope of processing.
- **Successfully converted:** number of files that MarkItDown converted successfully and whose results were saved.
- **Failed conversions:** number of files that could not be processed successfully. This may include read errors, conversion errors, destination-folder preparation errors, result validation errors, or save errors.
- **Existing Markdown copied:** number of existing Markdown files copied without conversion.
- **Skipped (destination exists):** number of files skipped because their destination already existed, either before the run started or because it appeared during conversion. The script does not overwrite these files.
- **Skipped (name collision):** number of files skipped because another file processed during the same run had already generated the same destination filename.
- **Skipped symlinks:** number of symbolic links skipped. The script does not follow these links or process their targets.
- **Skipped special files:** number of entries that are not regular files, such as sockets, pipes, or devices, which are skipped to avoid unwanted reads.
- **Folder creation errors:** number of errors while creating or validating destination directories, especially when reproducing subfolders in `--tree` mode.
- **Traversal errors:** indicates whether problems occurred while traversing the source tree. A nonzero value means that `find` could not complete the traversal; therefore, some files may not have been detected.
- **Temporary cleanup errors:** number of errors detected while attempting to remove temporary directories. The script retries cleaning up pending directories when it finishes; if a warning appears, check the path indicated in the terminal.

A conversion error does not necessarily stop the processing of the remaining files. Therefore, some files may be converted successfully while others are counted under `Failed conversions`. Also review the individual messages displayed during execution to identify which files need attention.

If the summary reports errors, the exit code will normally be `1`. See the next section for all exit codes and what they mean.

## 6. Exit codes

| Code | Meaning |
|---:|---|
| `0` | Processing completed successfully. |
| `1` | Processing completed with one or more file, directory, tree traversal, or cleanup errors. |
| `2` | Invalid arguments, source path, missing dependency, or invalid output directory prevented execution from starting. |
| `130` | Interrupted with Ctrl+C (SIGINT). |
| `143` | Terminated by SIGTERM. |

A conversion error does not necessarily stop the processing of the remaining files. When the exit code is not zero, review the final summary displayed in the terminal.

## 7. Troubleshooting

<details>
<summary><strong>markitdown: command not found</strong></summary>

If you installed MarkItDown using pipx, configure `PATH` again:

```bash
pipx ensurepath
```

Close and reopen the terminal. Then check that the command is available:

```bash
command -v markitdown
```

If you installed it using another method, check that the location of its executable is included in `PATH`.

</details>

<details>
<summary><strong>sort: invalid option -- z</strong></summary>

The script requires GNU Coreutils. Install it and make sure the GNU version of `sort` comes first in `PATH`. On macOS, check the Homebrew `gnubin` configuration.

</details>

<details>
<summary><strong>find: unknown predicate -samefile</strong></summary>

The script requires GNU Findutils. Install it and check the version:

```bash
find --version
```

</details>

<details>
<summary><strong>mv does not recognize -nT</strong></summary>

The script requires GNU Coreutils. Verify that `mv --version` reports GNU Coreutils and not BSD `mv`.

</details>

<details>
<summary><strong>A document could not be converted</strong></summary>

The format may not be supported by the installed version of MarkItDown, or the optional dependencies for that format may be missing. Check the error displayed in the terminal and consult the [official MarkItDown documentation](https://github.com/microsoft/markitdown).

</details>

<details>
<summary><strong>An existing file was skipped</strong></summary>

This behavior is intentional: existing destination files are never overwritten. Review and back up the existing result before deleting or moving it.

</details>

<details>
<summary><strong>The output directory was rejected</strong></summary>

The output root folder cannot be a symbolic link or a non-directory file. Nested destination directories are also checked. Review the indicated path before modifying it.

</details>

## 8. Update the script

To install or update the script to the latest version published in a GitHub Release, run:

```bash
curl -fL \
    "https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh" \
    -o "$HOME/Scripts/MarkitdownRecursive.zsh" \
    && chmod +x "$HOME/Scripts/MarkitdownRecursive.zsh"
```

This downloads the standalone script file attached to the latest release. Development changes are not intended for regular user installations.

## Additional resources

- [MarkdownTreeTools repository](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [MarkItDown — installation and supported formats](https://github.com/microsoft/markitdown)
- [Microsoft — Install WSL](https://learn.microsoft.com/windows/wsl/install/)
- [Homebrew](https://brew.sh/)
- [GNU Findutils](https://www.gnu.org/software/findutils/)
- [GNU Coreutils](https://www.gnu.org/software/coreutils/)

**For contributors:** the full repository contains the source tree, automated tests, sample files, and reference outputs. You do not need any of these to use the standalone script.
