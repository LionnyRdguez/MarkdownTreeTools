# Markdown Merger — User Manual

[![Shell: Zsh](https://img.shields.io/badge/Shell-Zsh-4EAA25?style=flat-square)](https://www.zsh.org/)
[![Platforms: Linux / macOS / WSL2](https://img.shields.io/badge/Platforms-Linux%20%7C%20macOS%20%7C%20WSL2-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools)
[![Download](https://img.shields.io/badge/Download-Single%20File-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)

**Install the system dependencies, download a single script, and run it on a folder containing Markdown files.**

You do not need to clone the repository or install Git, Python, or MarkItDown. Markdown Merger is a standalone script written in Zsh. It combines existing Markdown files; it does not convert PDF, Word, PowerPoint, Excel, or other non-Markdown documents.

> **Recommended environment:** Ubuntu on WSL2 or a Linux distribution with Zsh, GNU Findutils, and GNU Coreutils. It can also be used on macOS after installing the GNU utilities. On Windows, the script must be run inside WSL2; it is not a native PowerShell script.

## Getting Started

1. Install Zsh, GNU Findutils, and GNU Coreutils for your operating system.
2. Download `MarkdownMerger.zsh` directly using the [download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh).
3. Save the script in the `~/Scripts/` folder.
4. Grant the file execution permission.
5. Create the `mark-mer` alias by following the instructions in the [Download the Script](#2-download-the-script) section.
6. Run the program by typing `mark-mer` followed by the appropriate arguments.
7. Add `--tree` before the directory argument when you want to search recursively.

[**Download MarkdownMerger.zsh**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)

This link directly downloads the `MarkdownMerger.zsh` file attached to the release.

## 1. Install the System Dependencies

Markdown Merger requires Zsh and the GNU versions of Findutils and Coreutils. It uses GNU-specific options to traverse directories, sort paths, and safely publish the document. It does not require Python or any document-conversion packages.

Select the instructions for your operating system.

### Windows — WSL2 with Ubuntu

Markdown Merger runs inside Linux, not directly from PowerShell or Command Prompt. WSL2 provides an Ubuntu environment within Windows.

**Step 1 — Install WSL2 and Ubuntu**

The simplified `wsl --install` command used in this guide requires Windows 10 version 2004 (build 19041) or later, or Windows 11. To check your Windows version and build number, press `Win + R`, type `winver`, and select OK. If your system is older, see Microsoft's [manual WSL installation steps](https://learn.microsoft.com/en-us/windows/wsl/install-manual); requirements for earlier Windows versions depend on the system architecture and build.

Open PowerShell as an administrator and run:

```powershell
wsl --install -d Ubuntu
```

Restart Windows if prompted. Open Ubuntu from the Start menu and complete the initial setup. If you already have WSL installed, check the available distributions and their WSL versions:

```powershell
wsl --list --verbose
```

See Microsoft's official guide: [Install WSL](https://learn.microsoft.com/en-us/windows/wsl/install).

**Step 2 — Install the dependencies inside Ubuntu**

Run these commands in the Ubuntu terminal:

```bash
sudo apt update
sudo apt install -y zsh findutils coreutils curl
```

**Step 3 — Verify the tools**

```bash
zsh --version
find --version
sort --version
mv --version
```

`find`, `sort`, and `mv` must display GNU implementations. Continue to [Download the Script](#2-download-the-script).

### Linux — Ubuntu / Debian

Open a terminal and install the required packages:

```bash
sudo apt update
sudo apt install -y zsh findutils coreutils curl
```

Check the installations:

```bash
zsh --version
find --version
sort --version
mv --version
```

### Linux — Fedora

Install Zsh, GNU Findutils, GNU Coreutils, and `curl`:

```bash
sudo dnf install -y zsh findutils coreutils curl
```

Check the installations:

```bash
zsh --version
find --version
sort --version
mv --version
```

### Linux — Arch Linux

Update the system and install the required packages:

```bash
sudo pacman -Syu --needed zsh findutils coreutils curl
```

Check the installations:

```bash
zsh --version
find --version
sort --version
mv --version
```

### macOS — Homebrew

macOS includes Zsh, but its filesystem utilities are BSD versions. Markdown Merger requires GNU Findutils and GNU Coreutils.

**Step 1 — Install Homebrew**

If you do not have Homebrew, follow the official instructions at [brew.sh](https://brew.sh/).

**Step 2 — Install the GNU utilities**

```bash
brew install findutils coreutils
```

Homebrew installs several GNU commands with the `g` prefix to avoid replacing the macOS commands. Add the GNU `gnubin` directories to the beginning of `PATH` so the script can use the usual command names. This command checks whether the configuration line already exists before adding it. The Zsh `typeset -U` option also keeps the elements of the `path` array unique, preventing duplicate paths to the GNU utilities when the configuration is reloaded:

```zsh
touch "$HOME/.zshrc"
PATH_LINE='typeset -U path; path=("$(brew --prefix findutils)/libexec/gnubin" "$(brew --prefix coreutils)/libexec/gnubin" $path)'
grep -qxF "$PATH_LINE" "$HOME/.zshrc" || printf '\n%s\n' "$PATH_LINE" >> "$HOME/.zshrc"
source "$HOME/.zshrc"
```

**Step 3 — Verify the GNU utilities**

```bash
command -v find
command -v sort
command -v mv
find --version
sort --version
mv --version
```

The commands must resolve to the Homebrew GNU utilities and display their GNU versions. If you run the script from another shell or application, make sure that process also has the same directories in `PATH`.

Useful references: [Homebrew Findutils](https://formulae.brew.sh/formula/findutils) · [Homebrew Coreutils](https://formulae.brew.sh/formula/coreutils).

### Required GNU Features

The script uses the following GNU-specific features:

| Command | Required features |
|---|---|
| `find` | `-mindepth`, `-maxdepth`, `-iname`, `-print0`, and `-prune` |
| `sort` | `-z` to sort NUL-delimited paths |
| `mv` | `-nT` to safely publish without overwriting an existing destination |

The script checks that the required commands are available and tests `sort -z` at startup. On macOS, do not use the default BSD versions of these tools.

## 2. Download the Script

You only need one file:

`MarkdownMerger.zsh`

**Step 1 — Create the Scripts folder**

```bash
mkdir -p "$HOME/Scripts"
```

**Step 2 — Download the script**

Use the [direct download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh) to download `MarkdownMerger.zsh`.

Save or move it to this location:

```text
~/Scripts/MarkdownMerger.zsh
```

**For WSL users downloading from a Windows browser:** browser downloads are usually saved in the Windows file system. From Ubuntu, copy the file to your Linux home directory. Replace `YourWindowsUser` with your Windows account name:

```bash
cp "/mnt/c/Users/YourWindowsUser/Downloads/MarkdownMerger.zsh" \
   "$HOME/Scripts/MarkdownMerger.zsh"
```

You can also download the script directly from WSL:

```bash
curl -fL \
  "https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh" \
  -o "$HOME/Scripts/MarkdownMerger.zsh"
```

**Step 3 — Grant execution permission**

```bash
chmod +x "$HOME/Scripts/MarkdownMerger.zsh"
```

**Step 4 — Create a command alias**

Create the `mark-mer` alias so you can run Markdown Merger without typing the full script path. This is the command used throughout the examples in this manual. The instructions assume that you saved the script at `~/Scripts/MarkdownMerger.zsh`.

Choose the instructions for the shell you use.

**For Zsh**, add the alias to `~/.zshrc`:

```zsh
touch "$HOME/.zshrc"
ALIAS_LINE="alias mark-mer='\"\$HOME/Scripts/MarkdownMerger.zsh\"'"
grep -qxF "$ALIAS_LINE" "$HOME/.zshrc" || printf '%s\n' "$ALIAS_LINE" >> "$HOME/.zshrc"
source "$HOME/.zshrc"
```

**For Bash**, add the alias to `~/.bashrc`:

```bash
touch "$HOME/.bashrc"
ALIAS_LINE="alias mark-mer='\"\$HOME/Scripts/MarkdownMerger.zsh\"'"
grep -qxF "$ALIAS_LINE" "$HOME/.bashrc" || printf '%s\n' "$ALIAS_LINE" >> "$HOME/.bashrc"
source "$HOME/.bashrc"
```

These commands add the alias only if it does not already exist and then reload the shell configuration. The script path is enclosed in quotes, so it also works if the home directory contains spaces.

**Step 5 — Verify the installation**

```bash
mark-mer --help
```

The usage information should appear in the terminal. If the command cannot be run, check the file permissions, make sure Zsh is installed, and verify that you created the alias in the configuration file for the shell you are using.

The installation should look like this:

```text
Home directory
└── Scripts/
    └── MarkdownMerger.zsh
```

Aliases belong to the interactive shell. They will be available in new interactive terminals after the configuration is loaded, but they are not automatically included in non-interactive shell scripts. You can always run the program using its full path.

## 3. Run Markdown Merger

The command syntax is:

```bash
mark-mer [OPTIONS] [DIRECTORY]
```

- `DIRECTORY` is optional. If omitted, the current working directory is used.
- Both absolute and relative paths are supported.
- Only one directory argument is accepted.
- Options must appear **before** the directory argument.
- Paths containing spaces must be enclosed in quotes.

The available options are:

| Option | Description |
|---|---|
| `--tree` | Recursively searches valid subdirectories. |
| `--continue` | Continues after recoverable processing errors and skips the affected items. |
| `-h`, `--help` | Displays usage information. The help option must be used by itself. |

Unknown or repeated options are rejected. The script does not support the `--` separator to indicate the end of options. If a directory name begins with a hyphen, use an absolute path or a relative path beginning with `./`.

### Display the Help

```bash
mark-mer --help
```

### Process a Specific Folder — Default Mode

For example, process the Markdown files located directly inside Documents:

```bash
mark-mer "$HOME/Documents"
```

The default mode is **non-recursive**. It collects only regular `.md` and `.markdown` files located directly inside the source directory. It does not examine subdirectories.

### Process a Folder and Its Subdirectories — Recursive Mode

Place `--tree` before the directory argument:

```bash
mark-mer --tree "$HOME/Documents"
```

Recursive mode examines the source directory and its valid subdirectories. It excludes hidden directories, symbolic links, and previously generated output directories.

### Continue After Recoverable Errors

Use `--continue` when you want the program to skip certain unreadable, unavailable, or problematic files or subdirectories and continue processing the remaining items:

```bash
mark-mer --continue "$HOME/Documents"
```

Combine both options when you need recursive collection with error recovery:

```bash
mark-mer --tree --continue "$HOME/Documents"
```

The options can be provided in any order, as long as they appear before the directory:

```bash
mark-mer --continue --tree "$HOME/Documents"
```

`--continue` cannot recover from temporary storage failures or errors while writing or publishing the document. Those errors remain fatal.

### Process the Current Directory

Change to the directory you want to process:

```bash
cd "$HOME/Documents"
```

Run the script without specifying a directory:

```bash
mark-mer
```

The current working directory will be used. To collect its contents recursively:

```bash
mark-mer --tree
```

## 4. Understanding the Results

Markdown Merger creates **an output directory inside the source directory**. It then writes **a single combined Markdown document** inside that directory. It does not convert files individually or reproduce the source directory tree in the output.

### Default Mode — Files in the Source Directory

Assume the source directory is named `Documents`:

```text
Documents/
├── notes.md
├── meeting.markdown
├── Projects/
│   └── plan.md
└── Documents Markdown Merged/
    └── Documents Context.md
```

Without `--tree`, `notes.md` and `meeting.markdown` are included. `Projects/plan.md` is not included because it is inside a subdirectory.

### Recursive Mode — `--tree`

With `--tree`, files from valid subdirectories are also included in the same combined document:

```text
Documents/
├── notes.md
├── meeting.markdown
├── Projects/
│   └── plan.md
└── Documents Markdown Merged/
    └── Documents Context_Tree.md
```

The nested file `Projects/plan.md` is included in the combined document. The result is still a single Markdown file; the original directory tree is not recreated.

### Output Naming Rules

The output directory name and the document name are based on the name of the source directory.

If the source directory name does **not** end with `Markdown` (case-insensitive), the output directory is:

```text
SOURCE_NAME Markdown Merged
```

If the source directory name already ends with `Markdown`, the output directory is:

```text
SOURCE_NAME Merged
```

The document name is built from the original source directory name. Its spelling is preserved in full, including spaces and any occurrence of the word `Markdown`.

The document name does not remove spaces or automatically add the word `Markdown`. Only the suffix corresponding to the execution mode is added:

- **Default mode:** ` Context.md`.
- **Recursive mode (`--tree`):** ` Context_Tree.md`.

| Source directory | Output directory | Default document | Recursive document |
|---|---|---|---|
| `Research Notes` | `Research Notes Markdown Merged` | `Research Notes Context.md` | `Research Notes Context_Tree.md` |
| `Research Markdown` | `Research Markdown Merged` | `Research Markdown Context.md` | `Research Markdown Context_Tree.md` |
| `ProjectMarkdown` | `ProjectMarkdown Merged` | `ProjectMarkdown Context.md` | `ProjectMarkdown Context_Tree.md` |
| `Markdown` | `Markdown Merged` | `Markdown Context.md` | `Markdown Context_Tree.md` |
| `Research markdown` | `Research markdown Merged` | `Research markdown Context.md` | `Research markdown Context_Tree.md` |

Recursive mode uses the ` Context_Tree.md` suffix, with an underscore between `Context` and `Tree`.

### File Collection Rules

| Source item | Behavior |
|---|---|
| Regular `.md` file | Included without modifying the original file. |
| Regular `.markdown` file | Included without modifying the original file. |
| `.MD` or `.Markdown` extension, in uppercase or mixed case | Included; extension matching is case-insensitive. |
| Other extensions, such as `.txt` or `.mdx` | Ignored. |
| Hidden file or directory | Excluded, including the contents of hidden directories. |
| Symbolic link | Excluded. The source directory itself cannot be a symbolic link either. |
| Special filesystem entry | Not included; only regular files are collected. |
| Existing output directory | Never reused or overwritten. |

In recursive mode, directories whose names end with `Markdown Merged` are excluded from traversal, case-insensitively. This prevents results from previous Markdown Merger runs from being collected again.

### File Order and Document Structure

Files are sorted by path using the C locale before they are combined. Each included file receives a sequential number padded with leading zeros to a minimum of six digits, starting at `000001`.

The combined document begins with a summary containing the source directory name, collection mode, collection status, and the number of included or skipped files and directories. Each source file is delimited by `MARKDOWNMERGER - BEGIN FILE` and `MARKDOWNMERGER - END FILE` markers. A `SOURCE` metadata record identifies the relative path of each included file.

The original Markdown content is read and copied into the combined document. Source files are not modified or deleted.

### Existing Output Directories

Markdown Merger never reuses or overwrites an existing output path. If the expected output directory already exists, the program stops rather than replacing its contents.

To run the script again on the same source directory, first move or archive the previous output directory outside the source directory, or use a different source directory.

## 5. Warnings and Partial Collections

By default, Markdown Merger uses strict error handling: if it cannot add an eligible file to the final document because of a recoverable processing error, it stops execution. This behavior prevents the creation of a document that appears complete but is missing information because one or more files could not be included.

The `--continue` mode exists for situations where you do not mind omitting information from specific files that produce errors. When this mode is used, Markdown Merger records recoverable errors as warnings, skips the affected files or subdirectories, and continues including the remaining items it can process successfully. The result may be a partial collection; therefore, review the warnings and collection status when the process finishes.

When a partial document is successfully generated, it includes a `Collection Warnings` section with JSON Lines records. Each record contains:

- `path`: relative path of the affected file or directory.
- `type`: warning category.
- `message`: description of the problem.

Possible warning types include:

- `directory-unavailable`
- `directory-enumeration-error`
- `file-disappeared`
- `not-a-regular-file`
- `file-unreadable`
- `file-read-error`

The final status depends on what could be collected:

- **Complete collection:** all eligible files were processed; the document indicates `Collection status: COMPLETE`, and the program exits with code `0`.
- **Partial collection with at least one file included:** a document is generated with `Collection status: PARTIAL`; the program exits with code `1`.
- **Incomplete collection with no files included:** no document is generated; the terminal displays `Collection status: PARTIAL`, and the program exits with code `1`.
- **No eligible Markdown files and no traversal errors:** no output directory or document is created; the program exits with code `0`.

Errors while writing temporary content or publishing the final document cannot be recovered with `--continue`.

## 6. Exit Codes

| Code | Meaning |
|---:|---|
| `0` | Successful completion, including a search with no eligible Markdown files when traversal finishes without errors. |
| `1` | Processing error, partial collection, or cleanup/publishing problem. |
| `2` | Startup or validation error, such as invalid arguments, missing dependencies, invalid source directory, occupied output path, or inability to create the output directory. |
| `130` | Process interrupted by SIGINT, usually by pressing Ctrl+C. |
| `143` | Process terminated by SIGTERM. |

A non-zero exit code does not necessarily mean that no document was generated. With `--continue`, a partial document may have been created successfully even though some items were skipped. Check the final terminal summary and any generated warnings section.

## 7. Troubleshooting

<details>
<summary><strong>zsh: command not found</strong></summary>

Install Zsh using your operating system's package manager. It is usually already included on macOS; check with `zsh --version`.

</details>

<details>
<summary><strong>find: unsupported option or predicate</strong></summary>

Markdown Merger requires GNU Findutils. On macOS, install it with Homebrew and place Homebrew's `findutils` `gnubin` directory before the system directories in `PATH`. Check with `find --version` and `command -v find`.

</details>

<details>
<summary><strong>sort does not support -z</strong></summary>

The script requires GNU Coreutils `sort` with support for sorting NUL-delimited entries. Install GNU Coreutils and make sure the GNU version appears first in `PATH`. Verify with `sort --version`.

</details>

<details>
<summary><strong>mv does not recognize -nT</strong></summary>

The script requires GNU Coreutils `mv` with support for `-nT`. On macOS, configure Homebrew's Coreutils `gnubin` directory in `PATH`. Check with `mv --version`.

</details>

<details>
<summary><strong>The output directory already exists</strong></summary>

This is intentional. Markdown Merger never reuses or overwrites an existing output directory. Move or archive the previous output directory outside the source directory before running the program again.

</details>

<details>
<summary><strong>No Markdown files were found</strong></summary>

Make sure the source directory contains regular files with `.md` or `.markdown` extensions. The default mode examines only the source directory itself. Use `--tree` to include valid subdirectories. Hidden files, hidden directories, symbolic links, and unsupported extensions are excluded.

</details>

<details>
<summary><strong>The collection is partial or a file was skipped</strong></summary>

Use `--continue` to skip certain recoverable errors and continue with the remaining items. Review the terminal warnings and, if a document was generated, its `Collection Warnings` section. Temporary storage failures and errors while writing or publishing the document remain fatal.

</details>

<details>
<summary><strong>The source directory is rejected</strong></summary>

Make sure the path exists, is a directory, has read and search permissions, is not a symbolic link, and is not the filesystem root. If the directory name begins with a hyphen, use an absolute path or prepend `./` to the relative path.

</details>

## 8. Update the Script

To install a newer version, download the script directly using the [MarkdownMerger.zsh download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh) and replace the copy you have in `~/Scripts/`. Then make sure it retains execution permission:

```bash
chmod +x "$HOME/Scripts/MarkdownMerger.zsh"
```

## Additional Resources

- [MarkdownTreeTools Repository](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [Download MarkdownMerger.zsh](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)
- [Zsh — Official Website](https://www.zsh.org/)
- [GNU Findutils](https://www.gnu.org/software/findutils/)
- [GNU Findutils Manual](https://www.gnu.org/software/findutils/manual/)
- [GNU Coreutils](https://www.gnu.org/software/coreutils/)
- [GNU Coreutils Manual](https://www.gnu.org/software/coreutils/manual/)
- [Microsoft — Install WSL](https://learn.microsoft.com/en-us/windows/wsl/install)
- [Homebrew](https://brew.sh/)
- [Homebrew Findutils Formula](https://formulae.brew.sh/formula/findutils)
- [Homebrew Coreutils Formula](https://formulae.brew.sh/formula/coreutils)
- [Fedora — Zsh Package](https://packages.fedoraproject.org/pkgs/zsh/zsh/)
- [Fedora — Findutils Package](https://packages.fedoraproject.org/pkgs/findutils/findutils/)
- [Fedora — Coreutils Package](https://packages.fedoraproject.org/pkgs/coreutils/coreutils/)
- [Arch Linux — Zsh Package](https://archlinux.org/packages/extra/x86_64/zsh/)
- [Arch Linux — Findutils Package](https://archlinux.org/packages/core/x86_64/findutils/)
- [Arch Linux — Coreutils Package](https://archlinux.org/packages/core/x86_64/coreutils/)

**For contributors:** the complete repository contains the source code, automated tests, fixtures, and test reports. These are not required to use the standalone script.
