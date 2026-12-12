# Markdown Merger — User Manual

[![Shell: Zsh](https://img.shields.io/badge/Shell-Zsh-4EAA25?style=flat-square)](https://www.zsh.org/)
[![Platform: Linux / macOS / WSL2](https://img.shields.io/badge/Platform-Linux%20%7C%20macOS%20%7C%20WSL2-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools)
[![Download](https://img.shields.io/badge/Download-Single%20file-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)

**Install the system dependencies, download one script, and run it on a folder containing Markdown files.**

You do **not** need to clone the repository, install Git, Python, or MarkItDown. Markdown Merger is a standalone Zsh script. It combines existing Markdown files; it does not convert PDF, Word, PowerPoint, Excel, or other non-Markdown documents.

> **Recommended environment:** Ubuntu on WSL2 or a native Linux distribution with Zsh, GNU Findutils, and GNU Coreutils. macOS is also supported after installing the GNU utilities. Windows users must run the script inside WSL2; it is not a native PowerShell script.

## Get started

1. Install Zsh, GNU Findutils, and GNU Coreutils for your operating system.
2. Download `MarkdownMerger.zsh` directly using the [download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh).
3. Save the script in a convenient location, such as `~/scripts/`.
4. Make it executable and run it on a directory.
5. Add `--tree` before the directory argument when you want to search recursively.

[**Download MarkdownMerger.zsh**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)

This link downloads the `MarkdownMerger.zsh` release asset directly.

## 1. Install system dependencies

Markdown Merger needs Zsh and GNU versions of Findutils and Coreutils. It uses GNU-specific options for safe traversal, sorting, and publication. No Python runtime or document-conversion package is required.

Choose the instructions for your operating system.

### Windows — WSL2 with Ubuntu (recommended)

Markdown Merger runs inside Linux, not directly in PowerShell or Command Prompt. WSL2 provides an Ubuntu environment on Windows.

**Step 1 — Install WSL2 and Ubuntu**

The simplified `wsl --install` command used in this guide requires Windows 10 version 2004 (Build 19041) or later, or Windows 11. To check your Windows version and build number, press `Win + R`, enter `winver`, and select OK. If your system is older, use Microsoft's [manual WSL installation instructions](https://learn.microsoft.com/en-us/windows/wsl/install-manual); the requirements for older Windows versions depend on the system architecture and build.

Open PowerShell as Administrator and run:

```powershell
wsl --install -d Ubuntu
```

Restart Windows if requested. Open Ubuntu from the Start menu and complete its first-time setup. If WSL is already installed, check the available distributions and their WSL versions:

```powershell
wsl --list --verbose
```

Make sure the Ubuntu distribution uses WSL version 2. See Microsoft's [Install WSL guide](https://learn.microsoft.com/en-us/windows/wsl/install) for other installation methods and troubleshooting.

**Step 2 — Install the dependencies inside Ubuntu**

Run these commands in the Ubuntu terminal, not in PowerShell:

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

`find`, `sort`, and `mv` should report GNU implementations. Continue to [Download the script](#2-download-the-script).

### Linux — Ubuntu / Debian

Open a terminal and install the required packages:

```bash
sudo apt update
sudo apt install -y zsh findutils coreutils curl
```

Verify the installations:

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

Verify the installations:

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

Verify the installations:

```bash
zsh --version
find --version
sort --version
mv --version
```

### macOS — Homebrew

macOS includes Zsh, but its built-in filesystem utilities are BSD versions. Markdown Merger requires GNU Findutils and GNU Coreutils.

**Step 1 — Install Homebrew**

If Homebrew is not installed, follow the official instructions at [brew.sh](https://brew.sh/).

**Step 2 — Install GNU utilities**

```bash
brew install findutils coreutils
```

Homebrew installs several GNU commands with a `g` prefix to avoid replacing macOS commands. Add the GNU `gnubin` directories to the front of your Zsh `PATH` so the script can call the expected command names. This command checks whether the configuration line is already present before adding it. The Zsh `typeset -U` option also keeps the `path` array unique, preventing duplicate GNU utility paths when the configuration is sourced more than once:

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

The commands should resolve to Homebrew's GNU utilities and report GNU versions. If you launch the script from another shell or application, make sure the same directories are present in that process's `PATH` too.

Useful references: [Homebrew Findutils](https://formulae.brew.sh/formula/findutils) · [Homebrew Coreutils](https://formulae.brew.sh/formula/coreutils).

### Required GNU utility features

The script uses these GNU-specific features:

| Command | Required features |
|---|---|
| `find` | `-mindepth`, `-maxdepth`, `-iname`, `-print0`, and `-prune` |
| `sort` | `-z` for NUL-delimited paths |
| `mv` | `-nT` for safe publication without overwriting an existing destination |

The script checks that the required commands are available and tests `sort -z` during startup. On macOS, do not rely on the default BSD versions of these utilities.

## 2. Download the script

You only need one file:

`MarkdownMerger.zsh`

You do **not** need to download the tests, fixtures, repository history, or the complete project.

**Step 1 — Create a scripts folder**

```bash
mkdir -p "$HOME/scripts"
```

**Step 2 — Download the script**

Use the [direct download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh) to download `MarkdownMerger.zsh`. The link downloads the script file itself.

Save or move it to:

```text
~/scripts/MarkdownMerger.zsh
```

**WSL users downloading through a Windows browser:** Windows browser downloads are usually stored on the Windows filesystem. From Ubuntu, copy the downloaded file into your Linux home directory. Replace `YourWindowsUsername` with your Windows account name:

```bash
cp "/mnt/c/Users/YourWindowsUsername/Downloads/MarkdownMerger.zsh" \
   "$HOME/scripts/MarkdownMerger.zsh"
```

You can also download the script directly from inside WSL:

```bash
curl -fL \
  "https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh" \
  -o "$HOME/scripts/MarkdownMerger.zsh"
```

**Step 3 — Make the script executable**

```bash
chmod +x "$HOME/scripts/MarkdownMerger.zsh"
```

**Step 4 — Verify the download**

```bash
"$HOME/scripts/MarkdownMerger.zsh" --help
```

The usage information should appear in the terminal. If the command is not executable, check the file permissions and confirm that Zsh is installed.

Your installation should now look like this:

```text
Home directory
└── scripts/
    └── MarkdownMerger.zsh
```

### Optional — Create a command alias

You can create a short command alias so you do not have to type the full script path every time. The examples below use `mark-mer` and assume that the script is saved at `~/scripts/MarkdownMerger.zsh`.

Choose the instructions for the shell you use.

**For Zsh**, add the alias to `~/.zshrc`:

```zsh
touch "$HOME/.zshrc"
ALIAS_LINE="alias mark-mer='\"\$HOME/scripts/MarkdownMerger.zsh\"'"
grep -qxF "$ALIAS_LINE" "$HOME/.zshrc" || printf '%s\n' "$ALIAS_LINE" >> "$HOME/.zshrc"
source "$HOME/.zshrc"
```

**For Bash**, add the alias to `~/.bashrc`:

```bash
touch "$HOME/.bashrc"
ALIAS_LINE="alias mark-mer='\"\$HOME/scripts/MarkdownMerger.zsh\"'"
grep -qxF "$ALIAS_LINE" "$HOME/.bashrc" || printf '%s\n' "$ALIAS_LINE" >> "$HOME/.bashrc"
source "$HOME/.bashrc"
```

The commands add the alias only if it is not already present, then reload the shell configuration. The alias keeps the script path quoted, so it also works when your home directory contains spaces.

You can now run Markdown Merger using the shorter command:

```bash
# Display help
mark-mer --help

# Process a directory
mark-mer "$HOME/Documents"

# Recursively process a directory
mark-mer --tree "$HOME/Documents"

# Continue after recoverable errors
mark-mer --continue "$HOME/Documents"
```

If you saved the script somewhere other than `~/scripts/MarkdownMerger.zsh`, replace that path in the `ALIAS_LINE` definition with its actual location. If `mark-mer` is already used by another command or alias, choose a different alias name in the same line.

Aliases are provided by the interactive shell. They are available in new interactive terminals after the configuration is loaded, but they are not automatically available to non-interactive shell scripts. You can always run the script using its full path instead.

## 3. Run Markdown Merger

The command syntax is:

```bash
MarkdownMerger.zsh [OPTIONS] [DIRECTORY]
```

- `DIRECTORY` is optional. If omitted, the current working directory is used.
- Absolute and relative directory paths are accepted.
- Only one directory argument is accepted.
- Options must appear **before** the directory argument.
- Paths containing spaces should be enclosed in quotation marks.

The available options are:

| Option | Description |
|---|---|
| `--tree` | Search recursively through valid subdirectories. |
| `--continue` | Continue after recoverable processing errors and skip affected items. |
| `-h`, `--help` | Display the usage information. The help option must be used on its own. |

Unknown options and repeated options are rejected. The script does not support a `--` end-of-options separator. If a directory name begins with a dash, specify it using an absolute path or a relative path beginning with `./`.

### Display help

```bash
"$HOME/scripts/MarkdownMerger.zsh" --help
```

### Process a specific folder — default mode

For example, process the Markdown files directly inside Documents:

```bash
"$HOME/scripts/MarkdownMerger.zsh" "$HOME/Documents"
```

The default mode is **non-recursive**. It collects only regular `.md` and `.markdown` files directly inside the source directory. It does not search the source directory's subfolders.

### Process a folder and its subfolders — recursive mode

Place `--tree` before the directory argument:

```bash
"$HOME/scripts/MarkdownMerger.zsh" --tree "$HOME/Documents"
```

Recursive mode searches the source directory and its valid subdirectories. Hidden directories, symbolic links, and previously generated output directories are excluded.

### Continue after recoverable errors

Use `--continue` when you want the program to skip certain unreadable, unavailable, or otherwise problematic files or subdirectories and continue processing the remaining items:

```bash
"$HOME/scripts/MarkdownMerger.zsh" --continue "$HOME/Documents"
```

Combine both options when you need recursive collection with error recovery:

```bash
"$HOME/scripts/MarkdownMerger.zsh" --tree --continue "$HOME/Documents"
```

The options can appear in either order, as long as both appear before the directory:

```bash
"$HOME/scripts/MarkdownMerger.zsh" --continue --tree "$HOME/Documents"
```

`--continue` does not make temporary-storage, document-writing, or publication failures recoverable. Those failures remain fatal.

### Process the current folder

Move to the directory you want to process:

```bash
cd "$HOME/Documents"
```

Run the script without a directory argument:

```bash
"$HOME/scripts/MarkdownMerger.zsh"
```

For recursive collection of the current directory:

```bash
"$HOME/scripts/MarkdownMerger.zsh" --tree
```

## 4. Understand the output

Markdown Merger creates **one output directory inside the source directory**. It then writes **one combined Markdown document** into that output directory. It does not convert files individually and does not reproduce the source directory tree in the output.

### Default mode — files in the source directory only

Suppose the source directory is named `Documents`:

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

### Recursive mode — `--tree`

With `--tree`, files in valid subdirectories are included in the same combined document:

```text
Documents/
├── notes.md
├── meeting.markdown
├── Projects/
│   └── plan.md
└── Documents Markdown Merged/
    └── Documents Context_Tree.md
```

The nested file `Projects/plan.md` is included in the combined document. The output remains a single Markdown file; the original directory tree is not recreated.

### Output naming rules

The output directory and document name are based on the source directory's name.

If the source directory name does **not** end in `Markdown` (case-insensitively), the output directory is:

```text
SOURCE_NAME Markdown Merged
```

If the source directory name already ends in `Markdown`, the output directory is:

```text
SOURCE_NAME Merged
```

The document filename is built from the original source directory name. Its spelling is preserved exactly, including spaces and any occurrence of the word `Markdown`.

The document name does not remove spaces or add the word `Markdown` automatically. Only the suffix for the selected mode is appended:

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

### File collection rules

| Source entry | What happens |
|---|---|
| Regular `.md` file | Included without changing its source file. |
| Regular `.markdown` file | Included without changing its source file. |
| Uppercase or mixed-case `.MD` / `.Markdown` extension | Included; extension matching is case-insensitive. |
| Other extensions, such as `.txt` or `.mdx` | Ignored. |
| Hidden file or hidden directory | Excluded, including the contents of hidden directories. |
| Symbolic link | Excluded. The source directory itself also cannot be a symbolic link. |
| Special filesystem entry | Not included; only regular files are collected. |
| Existing output directory | Never reused or overwritten. |

In recursive mode, directories whose names end in `Markdown Merged` (case-insensitively) are pruned from traversal. This prevents output from previous Markdown Merger runs from being collected again.

### File ordering and document structure

Files are sorted by their paths using the C locale before being combined. Each included file receives a sequential number padded with leading zeros to a minimum width of six digits, beginning with `000001`.

The combined document starts with a summary containing the source directory name, collection mode, collection status, and counts of included and skipped files and directories. Each source file is surrounded by `MARKDOWNMERGER - BEGIN FILE` and `MARKDOWNMERGER - END FILE` markers. A `SOURCE` metadata record identifies the relative path of each included file.

The original Markdown content is read and copied into the combined document. The source files are not modified or deleted.

### Existing output directories

Markdown Merger never reuses or overwrites an existing output path. If the expected output directory already exists, the program stops instead of replacing its contents.

To run the script again against the same source directory, move or archive the previous output directory outside the source directory first, or use a different source directory.

## 5. Warnings and partial collections

By default, Markdown Merger uses strict error handling: a recoverable processing error stops the run. With `--continue`, certain file and subdirectory errors are recorded as warnings, the affected items are skipped, and the program continues.

When a partial document is successfully generated, it includes a `Collection Warnings` section containing JSON Lines records. Each record has:

- `path`: the relative path of the affected file or directory.
- `type`: the warning category.
- `message`: a description of the problem.

Possible warning types include:

- `directory-unavailable`
- `directory-enumeration-error`
- `file-disappeared`
- `not-a-regular-file`
- `file-unreadable`
- `file-read-error`

The final status depends on what could be collected:

- **Complete collection:** all eligible files were processed; the document reports `Collection status: COMPLETE` and the program exits with code `0`.
- **Partial collection with at least one included file:** a document is generated with `Collection status: PARTIAL`; the program exits with code `1`.
- **Incomplete collection with no included files:** no document is generated; the terminal reports `Collection status: PARTIAL` and the program exits with code `1`.
- **No eligible Markdown files and no traversal errors:** no output directory or document is created; the program exits with code `0`.

Errors while writing temporary content or publishing the final document are not recoverable with `--continue`.

## 6. Exit codes

| Code | Meaning |
|---:|---|
| `0` | Successful completion, including a search that finds no eligible Markdown files when traversal completes without errors. |
| `1` | Processing error, partial collection, or cleanup/publication problem. |
| `2` | Startup or validation error, such as invalid arguments, missing dependencies, an invalid source directory, an occupied output path, or failure to create the output directory. |
| `130` | Interrupted with SIGINT, usually by pressing Ctrl+C. |
| `143` | Terminated with SIGTERM. |

A non-zero exit code does not always mean that no document was produced. With `--continue`, a partial document may have been successfully generated even though some items were skipped. Check the final terminal summary and any generated warning section.

## 7. Troubleshooting

<details>
<summary><strong>zsh: command not found</strong></summary>

Install Zsh using your operating system's package manager. On macOS, the system normally includes Zsh; verify it with `zsh --version`.

</details>

<details>
<summary><strong>find: unknown option or unsupported predicate</strong></summary>

Markdown Merger requires GNU Findutils. On macOS, install it with Homebrew and put Homebrew's `findutils` `gnubin` directory before the system directories in `PATH`. Check `find --version` and `command -v find`.

</details>

<details>
<summary><strong>sort does not support -z</strong></summary>

The script requires GNU Coreutils `sort` with NUL-delimited sorting support. Install GNU Coreutils and check that the GNU version appears first in `PATH`. Verify with `sort --version`.

</details>

<details>
<summary><strong>mv does not recognize -nT</strong></summary>

The script requires GNU Coreutils `mv` with `-nT` support. On macOS, configure Homebrew's Coreutils `gnubin` directory in `PATH`. Verify with `mv --version`.

</details>

<details>
<summary><strong>The output directory already exists</strong></summary>

This is intentional. Markdown Merger never reuses or overwrites an existing output directory. Move or archive the previous output directory outside the source directory before running the program again.

</details>

<details>
<summary><strong>No Markdown files were found</strong></summary>

Check that the source directory contains regular files with `.md` or `.markdown` extensions. The default mode only searches the source directory itself. Use `--tree` to include valid subdirectories. Hidden files, hidden directories, symbolic links, and unsupported extensions are excluded.

</details>

<details>
<summary><strong>The collection is partial or a file was skipped</strong></summary>

Use `--continue` to skip certain recoverable errors and continue with other items. Review the terminal warnings and, if a document was generated, its `Collection Warnings` section. Temporary-storage, document-writing, and publication failures remain fatal.

</details>

<details>
<summary><strong>The source directory is rejected</strong></summary>

Check that the path exists, is a directory, is readable and searchable, is not a symbolic link, and is not the filesystem root. If the directory name begins with a dash, use an absolute path or prefix the relative path with `./`.

</details>

## 8. Update the script

To install a newer release, download the script directly using the [MarkdownMerger.zsh download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh) and replace the copy in `~/scripts/`. Then ensure it remains executable:

```bash
chmod +x "$HOME/scripts/MarkdownMerger.zsh"
```

## Additional resources

- [MarkdownTreeTools repository](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [Download MarkdownMerger.zsh](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)
- [Zsh — official website](https://www.zsh.org/)
- [GNU Findutils](https://www.gnu.org/software/findutils/)
- [GNU Findutils manual](https://www.gnu.org/software/findutils/manual/)
- [GNU Coreutils](https://www.gnu.org/software/coreutils/)
- [GNU Coreutils manual](https://www.gnu.org/software/coreutils/manual/)
- [Microsoft — Install WSL](https://learn.microsoft.com/en-us/windows/wsl/install)
- [Homebrew](https://brew.sh/)
- [Homebrew Findutils formula](https://formulae.brew.sh/formula/findutils)
- [Homebrew Coreutils formula](https://formulae.brew.sh/formula/coreutils)
- [Fedora — Zsh package](https://packages.fedoraproject.org/pkgs/zsh/zsh/)
- [Fedora — Findutils package](https://packages.fedoraproject.org/pkgs/findutils/findutils/)
- [Fedora — Coreutils package](https://packages.fedoraproject.org/pkgs/coreutils/coreutils/)
- [Arch Linux — Zsh package](https://archlinux.org/packages/extra/x86_64/zsh/)
- [Arch Linux — Findutils package](https://archlinux.org/packages/core/x86_64/findutils/)
- [Arch Linux — Coreutils package](https://archlinux.org/packages/core/x86_64/coreutils/)

**For contributors:** the complete repository contains the source code, automated tests, fixtures, and test reports. They are not required to use the standalone script.
