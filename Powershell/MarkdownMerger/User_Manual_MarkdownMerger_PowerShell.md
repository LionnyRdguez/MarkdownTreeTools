# Markdown Merger — User Manual

[![Shell: PowerShell](https://img.shields.io/badge/Shell-PowerShell-5391FE?style=flat-square)](https://learn.microsoft.com/en-us/powershell/)
[![Platform: Windows](https://img.shields.io/badge/Platform-Windows-blue?style=flat-square)](https://www.microsoft.com/windows)
[![Download](https://img.shields.io/badge/Download-Single%20file-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1)

**Download one PowerShell script, save it in your Scripts folder, and run it on a directory containing Markdown files.**

Markdown Merger combines existing Markdown files into one Markdown document. It does not convert PDF, Word, PowerPoint, Excel, or other non-Markdown documents.

> **Supported environment:** Windows with Windows PowerShell 5.1 or PowerShell 7 or later. This is a native Windows PowerShell script; it is not intended to run in Linux or macOS PowerShell environments.

## Get started

1. Make sure Windows PowerShell 5.1 or PowerShell 7 is available.
2. Download `MarkdownMerger.ps1` using the [direct download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1).
3. Save the script in a convenient location, such as `C:\Users\YourUsername\Scripts\`.
4. Open PowerShell and run the script on a directory.
5. Add `--tree` before the directory argument when you want to search recursively.

[**Download MarkdownMerger.ps1**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1)

This link is intended to download the PowerShell script directly from the latest GitHub release.

## 1. Requirements

Markdown Merger requires:

- Windows.
- Windows PowerShell 5.1 or PowerShell 7 or later.

Windows PowerShell 5.1 is included with supported Windows installations. PowerShell 7 is an optional, separately installable version.

The script uses built-in .NET functionality and Windows APIs. It does not require Python, Git, external PowerShell modules, or third-party packages.

### Check your PowerShell version

Open Windows PowerShell or PowerShell and run:

```powershell
$PSVersionTable.PSVersion
```

The script requires PowerShell 5.1 or later. The version table identifies the PowerShell version running in the current terminal.

### Install PowerShell 7 (optional)

You can use the Windows PowerShell 5.1 installation already available on Windows. If you prefer PowerShell 7, follow Microsoft's official [PowerShell installation instructions for Windows](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows).

After installation, open PowerShell 7 from the Start menu or run `pwsh.exe`.

## 2. Download the script

You only need one file:

`MarkdownMerger.ps1`

### Step 1 — Create a Scripts folder

Open PowerShell and run:

```powershell
$ScriptDirectory = Join-Path $HOME 'Scripts'
New-Item -ItemType Directory -Path $ScriptDirectory -Force | Out-Null
```

This creates the following folder in your Windows user profile:

```text
C:\Users\YourUsername\Scripts\
```

### Step 2 — Download the script

Use the [direct download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1) and save the downloaded file as:

```text
C:\Users\YourUsername\Scripts\MarkdownMerger.ps1
```

You can choose another location, but the examples in this manual assume that the script is stored in your `Scripts` folder.

### Step 3 — Verify the download

In PowerShell, run:

```powershell
$ScriptPath = Join-Path $HOME 'Scripts\MarkdownMerger.ps1'
Test-Path -LiteralPath $ScriptPath
```

The command should return:

```text
True
```

### Step 4 — Display the help information

The following command runs the script using Windows PowerShell 5.1:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --help
```

To use PowerShell 7 instead:

```powershell
pwsh.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --help
```

The usage information should appear in the terminal.

#### About the execution policy parameter

The examples use `-ExecutionPolicy Bypass` for the PowerShell process that runs the script. This does not permanently change the machine-wide or user-wide execution policy.

If your organization enforces execution restrictions through Group Policy, those policies may still prevent the script from running. Follow your administrator's instructions rather than attempting to override organizational restrictions.

Your installation should now look like this:

```text
C:\Users\YourUsername\
└── Scripts\
    └── MarkdownMerger.ps1
```

### Optional — Create a short PowerShell command

You can define a PowerShell function named `mark-mer` so that you do not have to type the full script path every time.

**Step 1 — Open your PowerShell profile**

Run:

```powershell
if (-not (Test-Path -LiteralPath $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
}

notepad $PROFILE
```

If Notepad opens an empty file, that is normal. The profile is a PowerShell script that runs when the corresponding shell session starts.

**Step 2 — Add this function**

Paste the following code into the profile and save it:

```powershell
function mark-mer {
    powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" @args
}
```

The function forwards the arguments you provide to `MarkdownMerger.ps1`.

**Step 3 — Reload the profile**

Back in PowerShell, run:

```powershell
. $PROFILE
```

You can now use the shorter command:

```powershell
# Display help
mark-mer --help

# Process a directory
mark-mer "$HOME\Documents"

# Recursively process a directory
mark-mer --tree "$HOME\Documents"

# Continue after recoverable errors
mark-mer --continue "$HOME\Documents"
```

The function is available in PowerShell sessions that load this profile. It does not create a system-wide command and is not automatically available to non-interactive processes.

If you saved the script somewhere other than `"$HOME\Scripts\MarkdownMerger.ps1"`, update the path in the function.

## 3. Run Markdown Merger

The command syntax is:

```powershell
MarkdownMerger.ps1 [OPTIONS] [DIRECTORY]
```

When invoking the script by its full path from PowerShell, use the call operator (`&`):

```powershell
& "$HOME\Scripts\MarkdownMerger.ps1" --help
```

If the current execution policy prevents direct invocation, use the `powershell.exe` or `pwsh.exe` command shown in Section 2.

- `DIRECTORY` is optional. If omitted, the current PowerShell filesystem location is used.
- Absolute and relative directory paths are accepted.
- Only one directory argument is accepted.
- Options must appear **before** the directory argument.
- Paths containing spaces should be enclosed in quotation marks.
- The source must be a real filesystem directory. A filesystem root, symbolic link, junction, or other reparse-point directory cannot be used as the source.

The available options are:

| Option | Description |
|---|---|
| `--tree` | Search recursively through valid subdirectories. |
| `--continue` | Continue after recoverable processing errors and skip affected items. |
| `-h`, `--help` | Display the usage information. The help option must be used on its own. |

Unknown options and repeated options are rejected. Option names are case-sensitive. The script does not support a `--` end-of-options separator. If a directory name begins with a dash, specify it using an absolute path or a relative path beginning with `.\`.

### Display help

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --help
```

### Process a specific folder — default mode

For example, process the Markdown files directly inside Documents:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" "$HOME\Documents"
```

The default mode is **non-recursive**. It collects only regular `.md` and `.markdown` files directly inside the source directory. It does not search the source directory's subfolders.

### Process a folder and its subfolders — recursive mode

Place `--tree` before the directory argument:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --tree "$HOME\Documents"
```

Recursive mode searches the source directory and its valid subdirectories. Hidden directories, symbolic links, junctions, other reparse points, and previously generated output directories are excluded.

### Continue after recoverable errors

Use `--continue` when you want the program to skip certain unreadable, unavailable, or otherwise problematic files or subdirectories and continue processing the remaining items:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --continue "$HOME\Documents"
```

Combine both options when you need recursive collection with error recovery:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --tree --continue "$HOME\Documents"
```

The options can appear in either order, as long as both appear before the directory:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --continue --tree "$HOME\Documents"
```

`--continue` does not make temporary-storage, document-writing, or publication failures recoverable. Those failures remain fatal. Errors involving the source directory itself also stop the run.

### Process the current folder

Move to the directory you want to process:

```powershell
Set-Location "$HOME\Documents"
```

Run the script without a directory argument:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1"
```

For recursive collection of the current directory:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --tree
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

Without `--tree`, `notes.md` and `meeting.markdown` are included. `Projects\plan.md` is not included because it is inside a subdirectory.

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

The nested file `Projects\plan.md` is included in the combined document. The output remains a single Markdown file; the original directory tree is not recreated.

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

Only the suffix for the selected mode is appended:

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
| Hidden file or hidden directory | Excluded, including the contents of hidden directories. This includes dot-prefixed entries and entries with the Windows Hidden attribute. |
| Symbolic link, junction, or other reparse point | Excluded. The source directory itself also cannot be a reparse point. |
| Special filesystem entry | Not included; only regular files are collected. |
| Existing output directory | Never reused or overwritten. |

In recursive mode, directories whose names end in `Markdown Merged` (case-insensitively) are excluded from traversal. This prevents output from previous Markdown Merger runs from being collected again.

### File ordering and document structure

Files are sorted by their relative paths using UTF-8 byte ordering. This makes the order independent of the user's Windows regional settings.

Each included file receives a sequential number padded with leading zeros to a minimum width of six digits, beginning with `000001`.

The combined document starts with a summary containing:

- The source directory name.
- The collection mode.
- The collection status.
- The number of included files.
- The number of skipped files.
- The number of skipped directories.

Each source file is surrounded by `MARKDOWNMERGER - BEGIN FILE` and `MARKDOWNMERGER - END FILE` markers. A `SOURCE` metadata record identifies the relative path of each included file.

The original Markdown content is copied into the combined document. Source files are never modified or deleted.

### Existing output directories

Markdown Merger never reuses or overwrites an existing output path. If the expected output directory already exists, the program stops instead of replacing its contents.

To run the script again against the same source directory, move or archive the previous output directory outside the source directory first, or use a different source directory.

## 5. Warnings and partial collections

By default, Markdown Merger uses strict error handling: a recoverable processing error stops the run. With `--continue`, certain file and subdirectory errors are recorded as warnings, the affected items are skipped, and the program continues.

When a partial document is successfully generated, it includes a `Collection Warnings` section containing JSON Lines records. Each record has:

- `path`: the relative path of the affected file or directory.
- `type`: the warning category.
- `message`: a description of the problem.

A warning record has this general structure:

```json
{"path":"Projects/plan.md","type":"file-read-error","message":"The file could not be read."}
```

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
| `1` | Partial collection, an unexpected runtime failure, or a cleanup problem. A partial document may already have been generated. |
| `2` | Invalid arguments or source validation, or a fatal initialization, processing, temporary-storage, or output error. |

A non-zero exit code does not always mean that no document was produced. With `--continue`, a partial document may have been successfully generated even though some items were skipped. Check the final terminal summary and any generated warning section.

## 7. Troubleshooting

<details>
<summary><strong>PowerShell says that script execution is disabled</strong></summary>

PowerShell execution policies control whether scripts can run. Use the process-scoped invocation shown below if permitted by your organization's policy:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --help
```

This does not permanently change your execution policy. If a Group Policy restriction applies, follow your administrator's instructions.

See Microsoft's [about_Execution_Policies documentation](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies).

</details>

<details>
<summary><strong>The script cannot be found or the path is incorrect</strong></summary>

Check that the file exists at the expected path:

```powershell
Test-Path -LiteralPath "$HOME\Scripts\MarkdownMerger.ps1"
```

If the command returns `False`, verify where you saved the download. Enclose paths containing spaces in quotation marks.

</details>

<details>
<summary><strong>The output directory already exists</strong></summary>

This is intentional. Markdown Merger never reuses or overwrites an existing output directory. Move or archive the previous output directory outside the source directory before running the program again.

</details>

<details>
<summary><strong>No Markdown files were found</strong></summary>

Check that the source directory contains regular files with `.md` or `.markdown` extensions. The default mode only searches the source directory itself. Use `--tree` to include valid subdirectories. Hidden files, hidden directories, symbolic links, junctions, other reparse points, and unsupported extensions are excluded.

</details>

<details>
<summary><strong>The collection is partial or a file was skipped</strong></summary>

Use `--continue` to skip certain recoverable errors and continue with other items. Review the terminal warnings and, if a document was generated, its `Collection Warnings` section. Temporary-storage, document-writing, and publication failures remain fatal.

</details>

<details>
<summary><strong>The source directory is rejected</strong></summary>

Check that the path exists, belongs to the Windows FileSystem provider, and is a directory. The source cannot be a filesystem root, symbolic link, junction, or another reparse point.

If the directory name begins with a dash, use an absolute path or prefix the relative path with `.\`.

</details>

<details>
<summary><strong>`powershell.exe` or `pwsh.exe` is not recognized</strong></summary>

`powershell.exe` launches Windows PowerShell. It is included with Windows. `pwsh.exe` launches PowerShell 7 and is available after PowerShell 7 has been installed.

You can open the corresponding application from the Windows Start menu.

</details>

## 8. Update the script

To install a newer release, download `MarkdownMerger.ps1` again using the [direct download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1) and replace the existing file in:

```text
C:\Users\YourUsername\Scripts\MarkdownMerger.ps1
```

Then verify the updated script:

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$HOME\Scripts\MarkdownMerger.ps1" --help
```

The direct link always targets the asset named `MarkdownMerger.ps1` in the repository's latest GitHub release.

## Additional resources

- [MarkdownTreeTools repository](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [MarkdownTreeTools releases](https://github.com/LionnyRdguez/MarkdownTreeTools/releases)
- [Download MarkdownMerger.ps1](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1)
- [PowerShell — Official documentation](https://learn.microsoft.com/en-us/powershell/)
- [Install PowerShell on Windows](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows)
- [PowerShell execution policies](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies)

**For contributors:** the complete repository contains the source code, automated tests, and test reports. They are not required to use the standalone script.
