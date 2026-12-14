# Markdown Merger — User Manual

[![Shell: PowerShell](https://img.shields.io/badge/Shell-PowerShell-5391FE?style=flat-square)](https://learn.microsoft.com/en-us/powershell/)
[![Platform: Windows](https://img.shields.io/badge/Platform-Windows-blue?style=flat-square)](https://www.microsoft.com/windows)
[![Download](https://img.shields.io/badge/Download-Single%20File-blue?style=flat-square)](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1)

**Download a single PowerShell script, save it in your `Scripts` folder, and run it on a directory containing Markdown files.**

Markdown Merger combines existing Markdown files into a single Markdown document. It does not convert PDF, Word, PowerPoint, Excel, or other documents that are not in Markdown format.

> **Supported environment:** Windows with Windows PowerShell 5.1 or PowerShell 7 or later.

## Getting Started

1. Make sure Windows PowerShell 5.1 or PowerShell 7 is available.
2. Download `MarkdownMerger.ps1` using the [direct download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1).
3. Save the script in a convenient location, such as `C:\Users\YourUser\Scripts\`.
4. Create the `mark-mer` command by following the instructions in [Section 2](#2-downloading-the-script), so you can run the script without typing its full path.
5. Open a terminal in the folder you want to process and run `mark-mer`.
6. Add `--tree` before the directory argument when you also want to search its subdirectories.

[**Download MarkdownMerger.ps1**](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1)

This link is intended to download the PowerShell script directly from the latest release published on GitHub Releases.

## 1. Requirements

Markdown Merger requires:

- Windows.
- Windows PowerShell 5.1 or PowerShell 7 or later.

Windows PowerShell 5.1 is included with supported versions of Windows. PowerShell 7 is optional and can be installed separately.

The script uses built-in .NET functionality and Windows APIs. It does not require Python, Git, external PowerShell modules, or third-party packages.

### Check the PowerShell version

Open Windows PowerShell or PowerShell and run:

```powershell
$PSVersionTable.PSVersion
```

The script requires PowerShell 5.1 or later. The version table identifies the version of PowerShell running in the current terminal.

### Install PowerShell 7 (optional)

You can use the Windows PowerShell 5.1 installation that is already available in Windows. If you prefer PowerShell 7, follow Microsoft's [official instructions for installing PowerShell on Windows](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows).

After installing it, open PowerShell 7 from the Start menu or run `pwsh.exe`.

## 2. Downloading the Script

You only need one file:

`MarkdownMerger.ps1`

### Step 1 — Create a Scripts folder

Open PowerShell and run:

```powershell
$ScriptDirectory = Join-Path $HOME 'Scripts'
New-Item -ItemType Directory -Path $ScriptDirectory -Force | Out-Null
```

This creates the following folder inside your Windows user profile:

```text
C:\Users\YourUser\Scripts\
```

### Step 2 — Download the script

Use the [direct download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1) and save the downloaded file with the following name:

```text
C:\Users\YourUser\Scripts\MarkdownMerger.ps1
```

You can choose a different location, but the examples in this manual assume that the script is saved in your `Scripts` folder.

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

### Step 4 — Create the `mark-mer` command

To avoid typing the full script path every time, create a PowerShell function named `mark-mer`.

**Step 1 — Open your PowerShell profile**

Run:

```powershell
if (-not (Test-Path -LiteralPath $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
}

notepad $PROFILE
```

If Notepad opens an empty file, that is normal. The profile is a PowerShell script that runs whenever the corresponding console session starts.

**Step 2 — Add this function**

Paste the following code into the profile and save the file:

```powershell
function mark-mer {
    & "$HOME\Scripts\MarkdownMerger.ps1" @args
}
```

The function forwards the arguments you provide to `MarkdownMerger.ps1` and allows you to use `mark-mer` as a command.

**Step 3 — Reload the profile**

Back in PowerShell, run:

```powershell
. $PROFILE
```

From this point on, you can run the script using `mark-mer` and its options.

The function will be available in PowerShell sessions that load this profile. It does not create a system-wide command and will not automatically be available to non-interactive processes.

If you saved the script in a location other than `"$HOME\Scripts\MarkdownMerger.ps1"`, update the path in the function.

#### About the execution policy

The `mark-mer` command runs the script directly and is subject to the active PowerShell execution policy. Creating the function does not change this setting.

If your organization enforces execution restrictions through Group Policy, those policies may prevent the script from running. Follow your administrator's instructions.

Your installation should now have the following structure:

```text
C:\Users\YourUser\
└── Scripts\
    └── MarkdownMerger.ps1
```

## 3. Running Markdown Merger

The command syntax is:

```powershell
mark-mer [OPTIONS] [DIRECTORY]
```

If you have not created the `mark-mer` command yet, you can invoke the script from PowerShell using its full path. In that case, use the call operator (`&`):

```powershell
& "$HOME\Scripts\MarkdownMerger.ps1" --help
```

- `DIRECTORY` is optional. If omitted, the current PowerShell file-system location is used.
- Both absolute and relative paths are accepted.
- Only one directory argument is allowed.
- Options must appear **before** the directory argument.
- Paths containing spaces must be enclosed in quotation marks.
- The source must be an actual file-system directory. A file-system root, symbolic link, junction, or other directory that is a reparse point cannot be used as the source.

The available options are:

| Option | Description |
|---|---|
| `--tree` | Recursively searches valid subdirectories. |
| `--continue` | Continues after recoverable processing errors and skips the affected items. |
| `-h`, `--help` | Displays usage information. The help option must be used by itself. |

Unknown and repeated options are rejected. Option names are case-sensitive. The script does not support the `--` separator to indicate the end of options. If a directory name begins with a hyphen, specify it using an absolute path or a relative path beginning with `.\`.

### Typical Use Cases

The simplest way to use the script is to open the folder containing your Markdown files in File Explorer, right-click an empty area, and select **Open in Terminal**. Once the terminal opens in that folder, run:

```powershell
mark-mer
```

This processes the Markdown files located directly in the current folder without searching its subdirectories. To include subdirectories as well, use:

```powershell
mark-mer --tree
```

You can also specify a particular folder without first changing the terminal's current location:

```powershell
mark-mer "$HOME\Documents"
```

You can combine a path with the available options as well. For example, to search recursively and continue when recoverable errors occur:

```powershell
mark-mer --tree --continue "$HOME\Documents"
```

### Display the help

```powershell
mark-mer --help
```

### Process a specific folder — default mode

For example, to process the Markdown files located directly inside Documents:

```powershell
mark-mer "$HOME\Documents"
```

The default mode is **non-recursive**. It collects only regular `.md` and `.markdown` files located directly inside the source directory. It does not search subdirectories.

### Process a folder and its subdirectories — recursive mode

Place `--tree` before the directory argument:

```powershell
mark-mer --tree "$HOME\Documents"
```

Recursive mode searches the source directory and its valid subdirectories. Hidden directories, symbolic links, junctions, other reparse points, and previously generated output directories are excluded.

### Continue after recoverable errors

Use `--continue` when you want the program to skip certain files or subdirectories that are unreadable, unavailable, or problematic for other reasons, and continue processing the remaining items:

```powershell
mark-mer --continue "$HOME\Documents"
```

Combine both options when you need to collect files recursively and recover from errors:

```powershell
mark-mer --tree --continue "$HOME\Documents"
```

The options can appear in any order, as long as both are placed before the directory:

```powershell
mark-mer --continue --tree "$HOME\Documents"
```

`--continue` does not make temporary storage, document writing, or publishing errors recoverable. Those errors remain fatal. Errors related to the source directory itself also stop execution.

### Process the current folder

Change to the directory you want to process:

```powershell
Set-Location "$HOME\Documents"
```

Run the script without providing a directory argument:

```powershell
mark-mer
```

To recursively collect files from the current directory:

```powershell
mark-mer --tree
```

## 4. Understanding the Results

Markdown Merger creates **an output directory inside the source directory**. It then writes **a single combined Markdown document** inside that output directory. It does not convert files individually or reproduce the source directory tree in the output.

### Default mode — files in the source directory only

Assume that the source directory is named `Documents`:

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

The nested file `Projects\plan.md` is included in the combined document. The result is still a single Markdown file; the original directory tree is not recreated.

### Output naming rules

The output directory name and the document name are based on the source directory name.

If the source directory name does **not** end in `Markdown` (case-insensitive), the output directory will be:

```text
SOURCE_NAME Markdown Merged
```

If the source directory name already ends in `Markdown`, the output directory will be:

```text
SOURCE_NAME Merged
```

The document name is built from the original source directory name. Its spelling is preserved exactly, including spaces and any occurrence of the word `Markdown`.

Only the suffix corresponding to the selected mode is added:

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

| Source entry | Behavior |
|---|---|
| Regular `.md` file | Included without modifying the source file. |
| Regular `.markdown` file | Included without modifying the source file. |
| `.MD` / `.Markdown` extension in uppercase or mixed case | Included; extension comparison is case-insensitive. |
| Other extensions, such as `.txt` or `.mdx` | Ignored. |
| Hidden file or directory | Excluded, including the contents of hidden directories. This includes entries whose names begin with a dot and entries with the Windows Hidden attribute. |
| Symbolic link, junction, or other reparse point | Excluded. The source directory itself cannot be a reparse point either. |
| Special file-system entry | Not included; only regular files are collected. |
| Existing output directory | Never reused or overwritten. |

In recursive mode, directories whose names end with `Markdown Merged` (case-insensitive) are excluded from traversal. This prevents results from previous Markdown Merger runs from being collected again.

### File order and document structure

Files are sorted by their relative paths using UTF-8 byte order. This makes the order independent of the user's Windows locale settings.

Each included file is assigned a sequential number padded with leading zeros to a minimum of six digits, starting at `000001`.

The combined document begins with a summary containing:

- The source directory name.
- The collection mode.
- The collection status.
- The number of included files.
- The number of skipped files.
- The number of skipped directories.

Each source file is delimited by the `MARKDOWNMERGER - BEGIN FILE` and `MARKDOWNMERGER - END FILE` markers. A `SOURCE` metadata record identifies the relative path of each included file.

The original Markdown content is copied into the combined document. Source files are never modified or deleted.

### Existing output directories

Markdown Merger never reuses or overwrites an existing output path. If the expected output directory already exists, the program stops instead of replacing its contents.

To run the script again on the same source directory, first move or archive the previous output directory outside the source directory, or use a different source directory.

## 5. Warnings and Partial Collections

By default, Markdown Merger uses strict error handling. If it cannot read or process any of the files that must be added to the final document, an error occurs and execution stops. This behavior is intentional: it prevents the creation of a document that appears complete but is missing information because one or more files could not be added successfully.

The `--continue` mode exists for cases where you do not mind losing the information contained in specific files or subdirectories that produce errors. When enabled, the script records the problem as a warning, skips the affected item, and continues working with the other files it can process. This way, you get a partial document containing the available information instead of stopping the entire execution because of one problematic file. Use it only when you accept that the final document may be incomplete.

When a partial document is generated successfully, it includes a `Collection Warnings` section containing records in JSON Lines format. Each record has:

- `path`: the relative path of the affected file or directory.
- `type`: the warning category.
- `message`: a description of the problem.

A warning record has the following general structure:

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
- **No eligible Markdown files and no errors during traversal:** no output directory or document is created; the program exits with code `0`.

Errors while writing temporary content or publishing the final document cannot be recovered using `--continue`.

## 6. Exit Codes

| Code | Meaning |
|---:|---|
| `0` | Successful execution, including a search that finds no eligible Markdown files when traversal completes without errors. |
| `1` | Partial collection, unexpected execution failure, or cleanup issue. A partial document may already have been generated. |
| `2` | Invalid arguments, source validation error, or fatal initialization, processing, temporary storage, or output error. |

A non-zero exit code does not always mean that no document was produced. With `--continue`, a partial document may have been generated successfully even though some items were skipped. Check the final terminal summary and any warning section that was generated.

## 7. Troubleshooting

<details>
<summary><strong>PowerShell says script execution is disabled</strong></summary>

PowerShell execution policies control whether scripts can be run. Since `mark-mer` runs the script directly, it is also subject to the active policy. See Microsoft's documentation on [execution policies (`about_Execution_Policies`)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies). If a Group Policy restriction is in place, follow your administrator's instructions.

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

This behavior is intentional. Markdown Merger never reuses or overwrites an existing output directory. Before running the program again, move or archive the previous output directory outside the source directory.

</details>

<details>
<summary><strong>No Markdown files were found</strong></summary>

Make sure the source directory contains regular files with the `.md` or `.markdown` extensions. The default mode searches only the source directory itself. Use `--tree` to include valid subdirectories. Hidden files and directories, symbolic links, junctions, other reparse points, and unsupported extensions are excluded.

</details>

<details>
<summary><strong>The collection is partial or a file was skipped</strong></summary>

Use `--continue` to skip certain recoverable errors and continue with the remaining items. Review the warnings in the terminal and, if a document was generated, its `Collection Warnings` section. Temporary storage, document writing, and publishing errors remain fatal.

</details>

<details>
<summary><strong>The source directory is rejected</strong></summary>

Make sure the path exists, belongs to the Windows PowerShell `FileSystem` provider, and is a directory. The source cannot be a file-system root, symbolic link, junction, or other reparse point.

If the directory name begins with a hyphen, use an absolute path or prepend `.\` to the relative path.

</details>

<details>
<summary><strong>PowerShell does not recognize the `mark-mer` command</strong></summary>

Make sure the function was correctly added to your PowerShell profile and that you saved the file. After saving the changes, reload the profile with:

```powershell
. $PROFILE
```

Keep in mind that Windows PowerShell 5.1 and PowerShell 7 may use different profiles. Make sure you added the function to the profile for the version you are using.

</details>

## 8. Updating the Script

To install a newer version, download `MarkdownMerger.ps1` again using the [direct download link](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1) and replace the existing file at:

```text
C:\Users\YourUser\Scripts\MarkdownMerger.ps1
```

Then verify the updated script:

```powershell
mark-mer --help
```

The direct link always points to the resource named `MarkdownMerger.ps1` from the latest release published on GitHub Releases.

## Additional Resources

- [MarkdownTreeTools repository](https://github.com/LionnyRdguez/MarkdownTreeTools)
- [MarkdownTreeTools releases](https://github.com/LionnyRdguez/MarkdownTreeTools/releases)
- [Download MarkdownMerger.ps1](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1)
- [PowerShell — Official documentation](https://learn.microsoft.com/en-us/powershell/)
- [Installing PowerShell on Windows](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows)
- [PowerShell execution policies](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies)

**For contributors:** the complete repository contains the source code, automated tests, and test reports. These are not required to use the standalone script.
