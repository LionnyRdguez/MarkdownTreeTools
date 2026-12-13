#requires -Version 5.1

<#
.SYNOPSIS
    Combines Markdown files from a directory into one Markdown document.

.DESCRIPTION
    PowerShell implementation of Markdown Merger. By default, only regular
    Markdown files directly inside the source directory are collected. Use
    --tree for recursive collection and --continue to skip recoverable file
    and subdirectory errors. Source files are never modified.

.NOTES
    Requires Windows PowerShell 5.1 or later on Windows.
    Uses built-in .NET and Windows APIs only; no external modules are required.
#>

$ErrorActionPreference = 'Stop'

# -----------------------------------------------------------------------------
# 1. Shared state
# -----------------------------------------------------------------------------

$script:SourceDirectory = ''
$script:SourceName = ''
$script:OutputDirectoryName = ''
$script:OutputRoot = ''
$script:OutputFile = ''
$script:WorkDirectory = ''
$script:BodyTemporaryFile = ''
$script:ContentTemporaryFile = ''
$script:SegmentTemporaryFile = ''
$script:OutputTemporaryFile = ''
$script:OutputTemporaryFileCreated = $false
$script:BodyStream = $null
$script:OutputDirectoryCreated = $false
$script:OutputCommitted = $false
$script:TreeMode = $false
$script:ContinueMode = $false
$script:FilesIncluded = 0
$script:FilesSkipped = 0
$script:DirectoriesSkipped = 0
$script:CandidateFiles = 0
$script:WarningsTemporaryFile = ''
$script:OwnedWorkspaceFiles = New-Object 'System.Collections.Generic.HashSet[string]'
$script:WarningCount = 0
$script:Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$script:RequestedExitCode = $null

# -----------------------------------------------------------------------------
# 2. Help, errors, and common helpers
# -----------------------------------------------------------------------------

function Show-Usage {
    $usage = @'
Usage:
  .\MarkdownMerger.ps1 [OPTIONS] [DIRECTORY]

Arguments:
  DIRECTORY       Directory whose Markdown files will be collected.
                  If omitted, the current working directory is used.

Options:
  --tree          Search recursively through valid subdirectories.
  --continue      Continue after recoverable errors and skip affected items.
  -h, --help      Show this help message (must be used alone).

Examples:
  .\MarkdownMerger.ps1
  .\MarkdownMerger.ps1 --tree
  .\MarkdownMerger.ps1 --continue
  .\MarkdownMerger.ps1 --tree --continue "C:\Users\Example\Documents"
  .\MarkdownMerger.ps1 --continue --tree "C:\Users\Example\Documents"

The combined document is saved inside a new directory in the source directory.
Existing output paths are never overwritten or reused.
Hidden files, hidden directories, and symbolic links/reparse points are not
processed. Only regular .md and .markdown files are included.
'@
    [Console]::Out.WriteLine($usage)
}

function Stop-Merger {
    param(
        [Parameter(Mandatory = $true)][int]$Code,
        [Parameter(Mandatory = $true)][string]$Message
    )

    $script:RequestedExitCode = $Code
    throw ([System.Exception]::new($Message))
}

function Write-ConsoleError {
    param([Parameter(Mandatory = $true)][string]$Message)
    [Console]::Error.WriteLine($Message)
}

function Get-RelativePath {
    param([Parameter(Mandatory = $true)][string]$FullPath)

    $prefix = $script:SourceDirectory + [System.IO.Path]::DirectorySeparatorChar
    if (-not $FullPath.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw [System.ArgumentException]::new('The path is outside the source directory.')
    }

    return $FullPath.Substring($prefix.Length).Replace('\', '/')
}

function Test-SourceParentDirectories {
    param([Parameter(Mandatory = $true)][string]$RelativePath)

    # Revalidate the source root and every parent directory immediately before
    # opening a manifest file. A directory could have been replaced with a
    # junction or another reparse point after the initial traversal.
    $segments = $RelativePath.Split([char[]]@('/'))
    $currentDirectory = $script:SourceDirectory

    try {
        $attributes = Get-PathAttributes -Path $currentDirectory
    }
    catch {
        $baseException = $_.Exception.GetBaseException()
        if ($baseException -is [System.IO.FileNotFoundException] -or
            $baseException -is [System.IO.DirectoryNotFoundException]) {
            return [PSCustomObject]@{
                Success = $false
                Type = 'file-disappeared'
                Message = 'The source directory disappeared after the initial search.'
            }
        }
        $detail = ConvertTo-RelativePathMessage -Message $baseException.Message -FullPath $currentDirectory -RelativePath '.'
        return [PSCustomObject]@{
            Success = $false
            Type = 'file-unreadable'
            Message = ('The source directory is not accessible. ' + $detail)
        }
    }

    if ((($attributes -band [System.IO.FileAttributes]::Directory) -eq 0) -or
        (Test-IsReparsePoint -Attributes $attributes)) {
        return [PSCustomObject]@{
            Success = $false
            Type = 'not-a-regular-file'
            Message = 'The source directory is no longer a regular directory.'
        }
    }

    for ($index = 0; $index -lt ($segments.Length - 1); $index++) {
        $currentDirectory = [System.IO.Path]::Combine($currentDirectory, $segments[$index])

        try {
            $attributes = Get-PathAttributes -Path $currentDirectory
        }
        catch {
            $baseException = $_.Exception.GetBaseException()
            if ($baseException -is [System.IO.FileNotFoundException] -or
                $baseException -is [System.IO.DirectoryNotFoundException]) {
                return [PSCustomObject]@{
                    Success = $false
                    Type = 'file-disappeared'
                    Message = 'A parent directory disappeared after the initial search.'
                }
            }
            $detail = ConvertTo-RelativePathMessage -Message $baseException.Message -FullPath $currentDirectory -RelativePath ($segments[0..$index] -join '/')
            return [PSCustomObject]@{
                Success = $false
                Type = 'file-unreadable'
                Message = ('A parent directory is not accessible. ' + $detail)
            }
        }

        if ((($attributes -band [System.IO.FileAttributes]::Directory) -eq 0) -or
            (Test-IsReparsePoint -Attributes $attributes)) {
            return [PSCustomObject]@{
                Success = $false
                Type = 'not-a-regular-file'
                Message = 'A parent path is no longer a regular directory.'
            }
        }
    }

    return [PSCustomObject]@{ Success = $true; Type = ''; Message = '' }
}

function ConvertTo-RelativePathMessage {
    param(
        [AllowEmptyString()][string]$Message,
        [Parameter(Mandatory = $true)][AllowEmptyString()][string]$FullPath,
        [AllowEmptyString()][string]$RelativePath
    )

    if ([string]::IsNullOrEmpty($Message) -or [string]::IsNullOrEmpty($FullPath)) {
        return $Message
    }

    # .NET exception messages often include machine-specific absolute paths.
    # Replace the precise failing path first, then strip any remaining source-root
    # prefix so warning records remain portable and relative to the collection.
    $sanitized = $Message.Replace($FullPath, $RelativePath)

    $sourcePrefix = $script:SourceDirectory + [System.IO.Path]::DirectorySeparatorChar
    $sanitized = [System.Text.RegularExpressions.Regex]::Replace(
        $sanitized,
        [System.Text.RegularExpressions.Regex]::Escape($sourcePrefix),
        '',
        [System.Text.RegularExpressions.RegexOptions]::IgnoreCase -bor [System.Text.RegularExpressions.RegexOptions]::CultureInvariant
    )
    $rootPattern = [System.Text.RegularExpressions.Regex]::Escape($script:SourceDirectory) + '(?=$|[^A-Za-z0-9_])'
    $sanitized = [System.Text.RegularExpressions.Regex]::Replace(
        $sanitized,
        $rootPattern,
        '.',
        [System.Text.RegularExpressions.RegexOptions]::IgnoreCase -bor [System.Text.RegularExpressions.RegexOptions]::CultureInvariant
    )
    return $sanitized
}

function Test-IsReparsePoint {
    param([System.IO.FileAttributes]$Attributes)
    return (($Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)
}

function Test-IsHiddenEntry {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][System.IO.FileAttributes]$Attributes
    )

    $name = [System.IO.Path]::GetFileName($Path)
    return ($name.StartsWith('.', [System.StringComparison]::Ordinal) -or
        (($Attributes -band [System.IO.FileAttributes]::Hidden) -ne 0))
}

function Test-IsMarkdownFile {
    param([Parameter(Mandatory = $true)][string]$Path)

    $extension = [System.IO.Path]::GetExtension($Path)
    return ($extension.Equals('.md', [System.StringComparison]::OrdinalIgnoreCase) -or
        $extension.Equals('.markdown', [System.StringComparison]::OrdinalIgnoreCase))
}

function Test-IsPreviousOutputDirectory {
    param([Parameter(Mandatory = $true)][string]$Name)
    return $Name.EndsWith('Markdown Merged', [System.StringComparison]::OrdinalIgnoreCase)
}

function ConvertTo-JsonString {
    param([AllowEmptyString()][string]$Value)

    $json = ConvertTo-Json -InputObject $Value -Compress
    return $json
}

function Add-WarningRecord {
    param(
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][string]$ProblemType,
        [Parameter(Mandatory = $true)][string]$Message
    )

    $pathJson = ConvertTo-JsonString -Value $RelativePath
    $typeJson = ConvertTo-JsonString -Value $ProblemType
    $messageJson = ConvertTo-JsonString -Value $Message
    $record = '{"path":' + $pathJson + ',"type":' + $typeJson + ',"message":' + $messageJson + '}'

    if ([string]::IsNullOrEmpty($script:WarningsTemporaryFile)) {
        Stop-Merger -Code 2 -Message 'the warning log was not initialized.'
    }
    Assert-OwnedWorkspaceFile -Path $script:WarningsTemporaryFile

    try {
        [System.IO.File]::AppendAllText(
            $script:WarningsTemporaryFile,
            ($record + "`n"),
            $script:Utf8NoBom
        )
        $script:WarningCount = $script:WarningCount + 1
    }
    catch {
        Stop-Merger -Code 2 -Message "could not record a collection warning for '$RelativePath': $($_.Exception.Message)"
    }
}

function Get-PathAttributes {
    param([Parameter(Mandatory = $true)][string]$Path)
    return [System.IO.File]::GetAttributes($Path)
}

function Assert-WorkspaceDirectory {
    if ([string]::IsNullOrEmpty($script:WorkDirectory)) {
        Stop-Merger -Code 2 -Message 'the temporary workspace is not initialized.'
    }

    try { $workspaceAttributes = Get-PathAttributes -Path $script:WorkDirectory }
    catch { Stop-Merger -Code 2 -Message "the temporary workspace is unavailable: $($_.Exception.Message)" }

    if ((($workspaceAttributes -band [System.IO.FileAttributes]::Directory) -eq 0) -or
        (Test-IsReparsePoint -Attributes $workspaceAttributes)) {
        Stop-Merger -Code 2 -Message 'the temporary workspace is no longer a regular directory.'
    }
}

function Assert-OwnedWorkspaceFile {
    param([Parameter(Mandatory = $true)][string]$Path)

    Assert-WorkspaceDirectory

    $parentDirectory = [System.IO.Path]::GetDirectoryName($Path)
    if (-not $parentDirectory.Equals($script:WorkDirectory, [System.StringComparison]::OrdinalIgnoreCase)) {
        Stop-Merger -Code 2 -Message "the temporary file is outside the owned workspace: $Path"
    }

    if (-not $script:OwnedWorkspaceFiles.Contains($Path)) {
        Stop-Merger -Code 2 -Message "the temporary file is not owned by this process: $Path"
    }

    try { $attributes = Get-PathAttributes -Path $Path }
    catch { Stop-Merger -Code 2 -Message "the temporary file is unavailable: $Path. $($_.Exception.Message)" }

    if ((($attributes -band [System.IO.FileAttributes]::Directory) -ne 0) -or
        (($attributes -band [System.IO.FileAttributes]::Device) -ne 0) -or
        (Test-IsReparsePoint -Attributes $attributes)) {
        Stop-Merger -Code 2 -Message "the temporary path is no longer a regular file: $Path"
    }
}

function Test-PathEntryExists {
    param([Parameter(Mandatory = $true)][string]$Path)

    try {
        $null = [System.IO.File]::GetAttributes($Path)
        return $true
    }
    catch {
        $baseException = $_.Exception.GetBaseException()
        if ($baseException -is [System.IO.FileNotFoundException] -or
            $baseException -is [System.IO.DirectoryNotFoundException]) {
            return $false
        }
        return $true # An inaccessible path is treated as occupied for safety.
    }
}

function Initialize-NativeMethods {
    if (-not ('MarkdownMergerNativeMethods' -as [type])) {
        $nativeSource = @'
using System;
using System.Runtime.InteropServices;
public static class MarkdownMergerNativeMethods
{
    [DllImport("kernel32.dll", EntryPoint = "CreateDirectoryW", ExactSpelling = true,
        CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern bool CreateDirectoryW(string path, IntPtr securityAttributes);
}
'@
        try {
            Add-Type -TypeDefinition $nativeSource -ErrorAction Stop | Out-Null
        }
        catch {
            Stop-Merger -Code 2 -Message "could not initialize safe directory creation: $($_.Exception.Message)"
        }
    }

    if (-not ('MarkdownMergerUtf8PathComparer' -as [type])) {
        $comparerSource = @'
using System;
using System.Collections.Generic;
using System.Text;

public sealed class MarkdownMergerUtf8PathComparer : IComparer<string>
{
    private static readonly Encoding Utf8 = new UTF8Encoding(false);

    public int Compare(string left, string right)
    {
        if (Object.ReferenceEquals(left, right)) return 0;
        if (left == null) return -1;
        if (right == null) return 1;

        byte[] leftBytes = Utf8.GetBytes(left);
        byte[] rightBytes = Utf8.GetBytes(right);
        int commonLength = Math.Min(leftBytes.Length, rightBytes.Length);

        for (int index = 0; index < commonLength; index++)
        {
            int comparison = leftBytes[index].CompareTo(rightBytes[index]);
            if (comparison != 0) return comparison;
        }

        int lengthComparison = leftBytes.Length.CompareTo(rightBytes.Length);
        if (lengthComparison != 0) return lengthComparison;

        // Keep a total ordering if two unusual UTF-16 strings encode to the same
        // replacement-byte sequence.
        return StringComparer.Ordinal.Compare(left, right);
    }
}
'@
        try {
            Add-Type -TypeDefinition $comparerSource -ErrorAction Stop | Out-Null
        }
        catch {
            Stop-Merger -Code 2 -Message "could not initialize deterministic path sorting: $($_.Exception.Message)"
        }
    }
}

function New-TemporaryWorkspace {
    Initialize-NativeMethods
    $tempRoot = [System.IO.Path]::GetTempPath()

    for ($attempt = 0; $attempt -lt 10; $attempt++) {
        $candidate = [System.IO.Path]::Combine($tempRoot, '.markdown-merger.' + [Guid]::NewGuid().ToString('N'))
        $created = [MarkdownMergerNativeMethods]::CreateDirectoryW($candidate, [IntPtr]::Zero)

        if (-not $created) {
            $nativeError = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
            if ($nativeError -eq 80 -or $nativeError -eq 183) {
                continue
            }
            $nativeMessage = [System.ComponentModel.Win32Exception]::new($nativeError).Message
            Stop-Merger -Code 2 -Message "could not create the temporary working directory: $nativeMessage"
        }

        # Record ownership immediately so the final cleanup can remove the
        # directory even if the subsequent safety validation fails.
        $script:WorkDirectory = $candidate

        try {
            $attributes = Get-PathAttributes -Path $candidate
            if ((($attributes -band [System.IO.FileAttributes]::Directory) -eq 0) -or
                (Test-IsReparsePoint -Attributes $attributes)) {
                Stop-Merger -Code 2 -Message "the temporary working directory is not safe: $candidate"
            }
            return
        }
        catch {
            if ($null -ne $script:RequestedExitCode) { throw }
            Stop-Merger -Code 2 -Message "could not validate the temporary working directory: $($_.Exception.Message)"
        }
    }

    Stop-Merger -Code 2 -Message 'could not create a unique temporary working directory after several attempts.'
}

function Remove-TemporaryWorkspace {
    if ([string]::IsNullOrEmpty($script:WorkDirectory)) { return $true }
    if (-not (Test-PathEntryExists -Path $script:WorkDirectory)) {
        $script:WorkDirectory = ''
        $script:OwnedWorkspaceFiles.Clear()
        return $true
    }

    try {
        $rootAttributes = Get-PathAttributes -Path $script:WorkDirectory
        if ((($rootAttributes -band [System.IO.FileAttributes]::Directory) -eq 0) -or
            (Test-IsReparsePoint -Attributes $rootAttributes)) {
            throw 'the temporary workspace is no longer a regular directory.'
        }

        # Delete owned files individually and remove the directory only when it
        # is empty. Never recursively delete unexpected content that may have
        # appeared during execution. Merely
        # assigning a temporary filename does not establish ownership: if
        # CreateNew fails because another entry already occupies that name,
        # cleanup must never delete that pre-existing entry.
        $ownedTemporaryFiles = @($script:OwnedWorkspaceFiles)

        foreach ($temporaryFile in $ownedTemporaryFiles) {
            if (-not (Test-PathEntryExists -Path $temporaryFile)) {
                $null = $script:OwnedWorkspaceFiles.Remove($temporaryFile)
                continue
            }

            $fileAttributes = Get-PathAttributes -Path $temporaryFile
            if ((($fileAttributes -band [System.IO.FileAttributes]::Directory) -ne 0) -or
                (($fileAttributes -band [System.IO.FileAttributes]::Device) -ne 0) -or
                (Test-IsReparsePoint -Attributes $fileAttributes)) {
                throw "an unexpected or unsafe entry appeared in the temporary workspace: $temporaryFile"
            }
            [System.IO.File]::Delete($temporaryFile)
            if (Test-PathEntryExists -Path $temporaryFile) {
                throw "a temporary workspace file still exists after deletion: $temporaryFile"
            }
            $null = $script:OwnedWorkspaceFiles.Remove($temporaryFile)
        }

        $remainingEntries = @([System.IO.Directory]::GetFileSystemEntries($script:WorkDirectory))
        if ($remainingEntries.Count -ne 0) {
            throw 'unexpected entries remain in the temporary workspace.'
        }

        [System.IO.Directory]::Delete($script:WorkDirectory, $false)
        $script:WorkDirectory = ''
        return $true
    }
    catch {
        return $false
    }
}

function New-ResetTemporaryFileStream {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$FailureMessage
    )

    Assert-WorkspaceDirectory
    $parentDirectory = [System.IO.Path]::GetDirectoryName($Path)
    if (-not $parentDirectory.Equals($script:WorkDirectory, [System.StringComparison]::OrdinalIgnoreCase)) {
        Stop-Merger -Code 2 -Message "$FailureMessage The temporary path is outside the owned workspace."
    }

    # Recreate reusable staging files only when the current path is one that
    # this process previously created. Never delete an unowned entry merely
    # because its name matches an expected temporary filename.
    $isOwned = $script:OwnedWorkspaceFiles.Contains($Path)
    if (Test-PathEntryExists -Path $Path) {
        if (-not $isOwned) {
            Stop-Merger -Code 2 -Message "$FailureMessage The temporary path is unexpectedly occupied."
        }

        try { $attributes = Get-PathAttributes -Path $Path }
        catch { Stop-Merger -Code 2 -Message "$FailureMessage $($_.Exception.Message)" }

        if ((($attributes -band [System.IO.FileAttributes]::Directory) -ne 0) -or
            (($attributes -band [System.IO.FileAttributes]::Device) -ne 0) -or
            (Test-IsReparsePoint -Attributes $attributes)) {
            Stop-Merger -Code 2 -Message "$FailureMessage The temporary path is not a regular file."
        }

        try { [System.IO.File]::Delete($Path) }
        catch { Stop-Merger -Code 2 -Message "$FailureMessage $($_.Exception.Message)" }

        if (Test-PathEntryExists -Path $Path) {
            Stop-Merger -Code 2 -Message "$FailureMessage The previous temporary file could not be removed."
        }
        $null = $script:OwnedWorkspaceFiles.Remove($Path)
    }
    elseif ($isOwned) {
        $null = $script:OwnedWorkspaceFiles.Remove($Path)
    }

    try {
        $stream = [System.IO.File]::Open(
            $Path, [System.IO.FileMode]::CreateNew,
            [System.IO.FileAccess]::Write, [System.IO.FileShare]::None
        )
        $null = $script:OwnedWorkspaceFiles.Add($Path)
        return $stream
    }
    catch { Stop-Merger -Code 2 -Message "$FailureMessage $($_.Exception.Message)" }
}

function Write-Utf8Text {
    param(
        [Parameter(Mandatory = $true)][System.IO.Stream]$Stream,
        [Parameter(Mandatory = $true)][AllowEmptyString()][string]$Text
    )

    $bytes = $script:Utf8NoBom.GetBytes($Text)
    if ($bytes.Length -gt 0) { $Stream.Write($bytes, 0, $bytes.Length) }
}

function Copy-StreamChecked {
    param(
        [Parameter(Mandatory = $true)][System.IO.Stream]$InputStream,
        [Parameter(Mandatory = $true)][System.IO.Stream]$OutputStream,
        [Parameter(Mandatory = $true)][string]$FailureMessage
    )

    $buffer = New-Object byte[] 65536
    while (($readCount = $InputStream.Read($buffer, 0, $buffer.Length)) -gt 0) {
        try { $OutputStream.Write($buffer, 0, $readCount) }
        catch { Stop-Merger -Code 2 -Message $FailureMessage }
    }
}

# Copies a source file to a staging file. Input-read errors are recoverable with
# --continue; staging-file write errors are always fatal.
function Write-TemporaryFileContent {
    param([Parameter(Mandatory = $true)][string]$SourceFile)

    $sourceStream = $null
    $contentStream = $null
    $readFailure = $null

    try {
        try {
            $sourceStream = [System.IO.File]::Open(
                $SourceFile, [System.IO.FileMode]::Open,
                [System.IO.FileAccess]::Read,
                ([System.IO.FileShare]([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
            )
        }
        catch { $readFailure = $_.Exception.GetBaseException() }

        if ($null -eq $readFailure) {
            try {
                $contentStream = New-ResetTemporaryFileStream -Path $script:ContentTemporaryFile -FailureMessage "a temporary-storage write failed while staging: $(Get-RelativePath -FullPath $SourceFile)"
            }
            catch {
                if ($null -ne $script:RequestedExitCode) { throw }
                Stop-Merger -Code 2 -Message "a temporary-storage write failed while staging: $(Get-RelativePath -FullPath $SourceFile). $($_.Exception.Message)"
            }

            $buffer = New-Object byte[] 65536
            while ($null -eq $readFailure) {
                try { $readCount = $sourceStream.Read($buffer, 0, $buffer.Length) }
                catch { $readFailure = $_.Exception.GetBaseException(); break }
                if ($readCount -eq 0) { break }
                try { $contentStream.Write($buffer, 0, $readCount) }
                catch {
                    Stop-Merger -Code 2 -Message "a temporary-storage write failed while staging: $(Get-RelativePath -FullPath $SourceFile)"
                }
            }

            if ($null -eq $readFailure) {
                try { $contentStream.Flush() }
                catch {
                    Stop-Merger -Code 2 -Message "a temporary-storage write failed while staging: $(Get-RelativePath -FullPath $SourceFile)"
                }
            }
        }
    }
    finally {
        if ($null -ne $sourceStream) { $sourceStream.Dispose() }
        if ($null -ne $contentStream) { $contentStream.Dispose() }
    }

    if ($null -ne $readFailure) {
        $relativePath = Get-RelativePath -FullPath $SourceFile
        $detail = ConvertTo-RelativePathMessage -Message $readFailure.Message -FullPath $SourceFile -RelativePath $relativePath

        if ($readFailure -is [System.IO.FileNotFoundException] -or
            $readFailure -is [System.IO.DirectoryNotFoundException]) {
            return [PSCustomObject]@{
                Success = $false; Type = 'file-disappeared'
                Message = 'The file disappeared after the initial search.'
                Detail = $detail
            }
        }

        if ($readFailure -is [System.UnauthorizedAccessException]) {
            return [PSCustomObject]@{
                Success = $false; Type = 'file-unreadable'
                Message = 'The file is not readable in the current session.'
                Detail = $detail
            }
        }

        return [PSCustomObject]@{
            Success = $false; Type = 'file-read-error'
            Message = ('The file could not be read. ' + $detail)
            Detail = $detail
        }
    }

    return [PSCustomObject]@{ Success = $true; Type = ''; Message = ''; Detail = '' }
}

function Write-FileSegment {
    param(
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][string]$FileNumber
    )

    $segmentStream = $null
    $contentStream = $null

    try {
        try {
            $segmentStream = New-ResetTemporaryFileStream -Path $script:SegmentTemporaryFile -FailureMessage "could not create the temporary segment for: $RelativePath"
        }
        catch {
            if ($null -ne $script:RequestedExitCode) { throw }
            Stop-Merger -Code 2 -Message "could not create the temporary segment for: $RelativePath. $($_.Exception.Message)"
        }

        try {
            Write-Utf8Text -Stream $segmentStream -Text "============================================================`n"
            Write-Utf8Text -Stream $segmentStream -Text "MARKDOWNMERGER - BEGIN FILE $FileNumber`n"
            Write-Utf8Text -Stream $segmentStream -Text "============================================================`n`n"
            Write-Utf8Text -Stream $segmentStream -Text ('SOURCE: {"path":' + (ConvertTo-JsonString -Value $RelativePath) + "}`n`n")
        }
        catch { Stop-Merger -Code 2 -Message "could not write the opening metadata for: $RelativePath" }

        try {
            Assert-OwnedWorkspaceFile -Path $script:ContentTemporaryFile
            $contentStream = [System.IO.File]::Open(
                $script:ContentTemporaryFile, [System.IO.FileMode]::Open,
                [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read
            )
        }
        catch { Stop-Merger -Code 2 -Message "could not reopen staged content for: $RelativePath" }

        Copy-StreamChecked -InputStream $contentStream -OutputStream $segmentStream -FailureMessage "could not append staged content for: $RelativePath"

        $lastByte = -1
        if ($contentStream.Length -gt 0) {
            $contentStream.Position = $contentStream.Length - 1
            $lastByte = $contentStream.ReadByte()
        }
        $contentStream.Dispose()
        $contentStream = $null

        try {
            if ($lastByte -eq 10) {
                Write-Utf8Text -Stream $segmentStream -Text "`n"
            }
            else {
                Write-Utf8Text -Stream $segmentStream -Text "`n`n"
            }
            Write-Utf8Text -Stream $segmentStream -Text "============================================================`n"
            Write-Utf8Text -Stream $segmentStream -Text "MARKDOWNMERGER - END FILE $FileNumber`n"
            Write-Utf8Text -Stream $segmentStream -Text "============================================================`n`n"
            $segmentStream.Flush()
        }
        catch { Stop-Merger -Code 2 -Message "could not finish the temporary segment for: $RelativePath" }
    }
    finally {
        if ($null -ne $contentStream) { $contentStream.Dispose() }
        if ($null -ne $segmentStream) { $segmentStream.Dispose() }
    }
}

function Add-SegmentToBody {
    param([Parameter(Mandatory = $true)][System.IO.Stream]$BodyStream)

    $segmentStream = $null
    try {
        Assert-OwnedWorkspaceFile -Path $script:SegmentTemporaryFile
        $segmentStream = [System.IO.File]::Open(
            $script:SegmentTemporaryFile, [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read
        )
        Copy-StreamChecked -InputStream $segmentStream -OutputStream $BodyStream -FailureMessage 'could not append a completed file segment to the combined body.'
    }
    catch {
        if ($null -ne $script:RequestedExitCode) { throw }
        Stop-Merger -Code 2 -Message "could not append a completed file segment to the combined body: $($_.Exception.Message)"
    }
    finally {
        if ($null -ne $segmentStream) { $segmentStream.Dispose() }
    }
}

function Invoke-DirectoryError {
    param(
        [Parameter(Mandatory = $true)][string]$DirectoryPath,
        [Parameter(Mandatory = $true)][string]$Message,
        [Parameter(Mandatory = $true)][string]$WarningType
    )

    if ($DirectoryPath.Equals($script:SourceDirectory, [System.StringComparison]::OrdinalIgnoreCase)) {
        Stop-Merger -Code 2 -Message "could not enumerate the source directory: $Message"
    }

    $relativeDirectory = Get-RelativePath -FullPath $DirectoryPath
    $Message = ConvertTo-RelativePathMessage -Message $Message -FullPath $DirectoryPath -RelativePath $relativeDirectory
    if ($script:ContinueMode) {
        if ($WarningType -eq 'directory-enumeration-error') {
            $Message = 'Directory enumeration failed. All content under this directory was excluded; the number of files is unknown. ' + $Message
        }
        Add-WarningRecord -RelativePath $relativeDirectory -ProblemType $WarningType -Message $Message
        Write-ConsoleError -Message "Warning: skipped directory: $relativeDirectory"
        Write-ConsoleError -Message "  $Message"
        $script:DirectoriesSkipped = $script:DirectoriesSkipped + 1
        return
    }

    Stop-Merger -Code 2 -Message "could not enumerate directory ${relativeDirectory}: $Message"
}

# -----------------------------------------------------------------------------
# 3. Main workflow
# -----------------------------------------------------------------------------

function Invoke-MarkdownMerger {
    param([string[]]$Arguments)

    # 3.1 Platform and command-line validation
    if ([Environment]::OSVersion.Platform -ne [System.PlatformID]::Win32NT) {
        Stop-Merger -Code 2 -Message 'this PowerShell implementation requires Windows.'
    }
    if ($PSVersionTable.PSVersion.Major -lt 5) {
        Stop-Merger -Code 2 -Message 'PowerShell 5.1 or later is required.'
    }

    if ($Arguments.Count -eq 1 -and
        ($Arguments[0].Equals('-h', [System.StringComparison]::Ordinal) -or
         $Arguments[0].Equals('--help', [System.StringComparison]::Ordinal))) {
        Show-Usage
        return 0
    }

    $directorySeen = $false
    $directoryArgument = ''
    foreach ($argument in $Arguments) {
        if ($directorySeen) {
            if ($argument.StartsWith('-', [System.StringComparison]::Ordinal)) {
                Show-Usage
                Stop-Merger -Code 2 -Message "options must appear before the directory argument: $argument"
            }
            Show-Usage
            Stop-Merger -Code 2 -Message 'more than one directory argument was received.'
        }

        switch -CaseSensitive ($argument) {
            '--tree' {
                if ($script:TreeMode) {
                    Show-Usage
                    Stop-Merger -Code 2 -Message 'the --tree option was repeated.'
                }
                $script:TreeMode = $true
                break
            }
            '--continue' {
                if ($script:ContinueMode) {
                    Show-Usage
                    Stop-Merger -Code 2 -Message 'the --continue option was repeated.'
                }
                $script:ContinueMode = $true
                break
            }
            '-h' {
                Show-Usage
                Stop-Merger -Code 2 -Message 'the help option must be used on its own.'
            }
            '--help' {
                Show-Usage
                Stop-Merger -Code 2 -Message 'the help option must be used on its own.'
            }
            default {
                if ($argument.StartsWith('-', [System.StringComparison]::Ordinal)) {
                    Show-Usage
                    Stop-Merger -Code 2 -Message "unknown option: $argument"
                }
                $directoryArgument = $argument
                $directorySeen = $true
            }
        }
    }

    $currentLocation = Get-Location
    if (-not $directorySeen) {
        if ($currentLocation.Provider.Name -ne 'FileSystem') {
            Stop-Merger -Code 2 -Message 'the current PowerShell location is not a filesystem directory.'
        }
        $directoryArgument = $currentLocation.ProviderPath
    }
    elseif ([string]::IsNullOrEmpty($directoryArgument)) {
        Stop-Merger -Code 2 -Message 'the source directory argument cannot be empty.'
    }

    # Resolve through the PowerShell FileSystem provider rather than relying on
    # Path.IsPathRooted. Windows drive-relative paths such as C:Folder and
    # current-drive-rooted paths such as \Folder are rooted but not fully
    # qualified; .NET resolves them against the process working directory,
    # which can differ from the current PowerShell location. LiteralPath also
    # ensures brackets and other wildcard characters remain ordinary filename
    # characters. The source must exist, so resolving it here is appropriate.
    try {
        $resolvedSourcePaths = @(Resolve-Path -LiteralPath $directoryArgument -ErrorAction Stop)
        if ($resolvedSourcePaths.Count -ne 1) {
            Stop-Merger -Code 2 -Message 'the source path did not resolve to exactly one filesystem location.'
        }
        $resolvedSource = $resolvedSourcePaths[0]
        if ($resolvedSource.Provider.Name -ne 'FileSystem') {
            Stop-Merger -Code 2 -Message 'the source path must belong to the FileSystem provider.'
        }
        $sourceFullPath = [System.IO.Path]::GetFullPath($resolvedSource.ProviderPath)
    }
    catch {
        if ($null -ne $script:RequestedExitCode) { throw }
        Stop-Merger -Code 2 -Message "the source path is invalid or cannot be resolved: $($_.Exception.Message)"
    }

    # 3.2 Source validation and output naming

    try { $sourceAttributes = Get-PathAttributes -Path $sourceFullPath }
    catch { Stop-Merger -Code 2 -Message "the path does not exist or cannot be accessed: $directoryArgument" }

    if (Test-IsReparsePoint -Attributes $sourceAttributes) {
        Stop-Merger -Code 2 -Message "the source directory cannot be a symbolic link, junction, or other reparse point: $sourceFullPath"
    }
    if (($sourceAttributes -band [System.IO.FileAttributes]::Directory) -eq 0) {
        Stop-Merger -Code 2 -Message "the path does not exist or is not a directory: $sourceFullPath"
    }

    $pathSeparators = [char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)
    $script:SourceDirectory = $sourceFullPath.TrimEnd($pathSeparators)
    $pathRoot = [System.IO.Path]::GetPathRoot($sourceFullPath)
    $trimmedRoot = $pathRoot.TrimEnd($pathSeparators)
    if ($script:SourceDirectory.Equals($trimmedRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        Stop-Merger -Code 2 -Message 'a filesystem root cannot be used as the source directory.'
    }

    $script:SourceName = [System.IO.DirectoryInfo]::new($script:SourceDirectory).Name
    if ([string]::IsNullOrEmpty($script:SourceName)) {
        Stop-Merger -Code 2 -Message 'could not determine the source directory name.'
    }

    if ($script:SourceName.EndsWith('Markdown', [System.StringComparison]::OrdinalIgnoreCase)) {
        $script:OutputDirectoryName = $script:SourceName + ' Merged'
    }
    else {
        $script:OutputDirectoryName = $script:SourceName + ' Markdown Merged'
    }
    $script:OutputRoot = [System.IO.Path]::Combine($script:SourceDirectory, $script:OutputDirectoryName)

    if ($script:TreeMode) {
        $script:OutputFile = [System.IO.Path]::Combine($script:OutputRoot, ($script:SourceName + ' Context_Tree.md'))
    }
    else {
        $script:OutputFile = [System.IO.Path]::Combine($script:OutputRoot, ($script:SourceName + ' Context.md'))
    }

    if (Test-PathEntryExists -Path $script:OutputRoot) {
        Stop-Merger -Code 2 -Message "the output path is already occupied: $script:OutputRoot"
    }

    # 3.3 Temporary workspace and run summary
    New-TemporaryWorkspace
    $script:BodyTemporaryFile = [System.IO.Path]::Combine($script:WorkDirectory, 'combined-body')
    $script:ContentTemporaryFile = [System.IO.Path]::Combine($script:WorkDirectory, 'current-content')
    $script:SegmentTemporaryFile = [System.IO.Path]::Combine($script:WorkDirectory, 'current-segment')
    $script:WarningsTemporaryFile = [System.IO.Path]::Combine($script:WorkDirectory, 'warnings.jsonl')

    try {
        $warningsStream = [System.IO.File]::Open(
            $script:WarningsTemporaryFile, [System.IO.FileMode]::CreateNew,
            [System.IO.FileAccess]::Write, [System.IO.FileShare]::None
        )
        $null = $script:OwnedWorkspaceFiles.Add($script:WarningsTemporaryFile)
        $warningsStream.Dispose()
    }
    catch { Stop-Merger -Code 2 -Message "could not initialize the temporary warning log: $($_.Exception.Message)" }

    try {
        $script:BodyStream = [System.IO.File]::Open(
            $script:BodyTemporaryFile, [System.IO.FileMode]::CreateNew,
            [System.IO.FileAccess]::Write, [System.IO.FileShare]::None
        )
        $null = $script:OwnedWorkspaceFiles.Add($script:BodyTemporaryFile)
    }
    catch { Stop-Merger -Code 2 -Message "could not initialize temporary files: $($_.Exception.Message)" }

    [Console]::Out.WriteLine('')
    [Console]::Out.WriteLine('Markdown Merger')
    [Console]::Out.WriteLine("Source: $script:SourceName")
    if ($script:TreeMode) { [Console]::Out.WriteLine('Mode: Recursive') }
    else { [Console]::Out.WriteLine('Mode: Non-recursive') }
    if ($script:ContinueMode) { [Console]::Out.WriteLine('Error handling: Continue') }
    else { [Console]::Out.WriteLine('Error handling: Strict') }
    [Console]::Out.WriteLine('')

    # 3.4 Build the manifest one directory at a time. This permits --continue to
    # discard one inaccessible directory without losing other directory results.
    # The current implementation keeps the sorted path list in memory; very large
    # collections may require an external-sort manifest in a future optimization.
    $pendingDirectories = New-Object 'System.Collections.Generic.Queue[string]'
    $pendingDirectories.Enqueue($script:SourceDirectory)
    $files = New-Object 'System.Collections.Generic.List[string]'

    while ($pendingDirectories.Count -gt 0) {
        $currentDirectory = $pendingDirectories.Dequeue()

        try { $currentAttributes = Get-PathAttributes -Path $currentDirectory }
        catch {
            if ($currentDirectory.Equals($script:SourceDirectory, [System.StringComparison]::OrdinalIgnoreCase)) {
                Stop-Merger -Code 2 -Message "the source directory became unavailable during traversal: $script:SourceDirectory"
            }
            Invoke-DirectoryError -DirectoryPath $currentDirectory -Message 'The directory disappeared or is no longer accessible.' -WarningType 'directory-unavailable'
            continue
        }

        if ((Test-IsReparsePoint -Attributes $currentAttributes) -or
            (($currentAttributes -band [System.IO.FileAttributes]::Directory) -eq 0)) {
            if ($currentDirectory.Equals($script:SourceDirectory, [System.StringComparison]::OrdinalIgnoreCase)) {
                Stop-Merger -Code 2 -Message "the source directory became unavailable during traversal: $script:SourceDirectory"
            }
            Invoke-DirectoryError -DirectoryPath $currentDirectory -Message 'The directory disappeared, became a reparse point, or is no longer accessible.' -WarningType 'directory-unavailable'
            continue
        }

        # Enumerate lazily instead of materializing a second array containing
        # every entry in the directory. Discovered children are committed only
        # after the complete enumeration and inspection succeed.
        $discoveredFiles = New-Object 'System.Collections.Generic.List[string]'
        $discoveredDirectories = New-Object 'System.Collections.Generic.List[string]'
        $inspectionFailure = $null

        try {
            foreach ($entry in [System.IO.Directory]::EnumerateFileSystemEntries($currentDirectory)) {
                try { $entryAttributes = Get-PathAttributes -Path $entry }
                catch { $inspectionFailure = $_.Exception.Message; break }

                if (Test-IsHiddenEntry -Path $entry -Attributes $entryAttributes) { continue }
                if (Test-IsReparsePoint -Attributes $entryAttributes) { continue }

                if (($entryAttributes -band [System.IO.FileAttributes]::Directory) -ne 0) {
                    $entryName = [System.IO.Path]::GetFileName($entry)
                    if ($script:TreeMode -and -not (Test-IsPreviousOutputDirectory -Name $entryName)) {
                        $discoveredDirectories.Add($entry)
                    }
                    continue
                }

                if (($entryAttributes -band [System.IO.FileAttributes]::Device) -ne 0) { continue }
                if (Test-IsMarkdownFile -Path $entry) {
                    $discoveredFiles.Add((Get-RelativePath -FullPath $entry))
                }
            }
        }
        catch {
            if ($null -eq $inspectionFailure) { $inspectionFailure = $_.Exception.Message }
        }

        if ($null -ne $inspectionFailure) {
            Invoke-DirectoryError -DirectoryPath $currentDirectory -Message $inspectionFailure -WarningType 'directory-enumeration-error'
            continue
        }

        foreach ($directory in $discoveredDirectories) { $pendingDirectories.Enqueue($directory) }
        foreach ($relativeFile in $discoveredFiles) {
            $files.Add($relativeFile)
            $script:CandidateFiles = $script:CandidateFiles + 1
        }
    }

    # Match the Zsh implementation's LC_ALL=C byte ordering by sorting the
    # UTF-8 representation of relative paths, independent of the user's culture.
    $files.Sort([MarkdownMergerUtf8PathComparer]::new())

    if ($script:CandidateFiles -eq 0) {
        $script:BodyStream.Dispose()
        $script:BodyStream = $null
        if ($script:DirectoriesSkipped -gt 0) {
            [Console]::Out.WriteLine('')
            [Console]::Out.WriteLine('Collection could not be generated: no Markdown files were collected from the directories that could be examined.')
            [Console]::Out.WriteLine("Directories skipped: $script:DirectoriesSkipped")
            [Console]::Out.WriteLine('Collection status: PARTIAL')
            [Console]::Out.WriteLine('Exit code: 1')
            return 1
        }
        [Console]::Out.WriteLine('No Markdown files found. No output was created.')
        return 0
    }

    # 3.5 Read files and build complete segments before appending them to the body.
    foreach ($relativePath in $files) {
        $sourceFile = [System.IO.Path]::Combine($script:SourceDirectory, $relativePath.Replace([char]'/', [System.IO.Path]::DirectorySeparatorChar))
        $fileErrorType = ''
        $fileErrorMessage = ''

        $parentValidation = Test-SourceParentDirectories -RelativePath $relativePath
        if (-not $parentValidation.Success) {
            $fileErrorType = $parentValidation.Type
            $fileErrorMessage = $parentValidation.Message
        }

        try {
            if ($fileErrorType -eq '') {
                $fileAttributes = Get-PathAttributes -Path $sourceFile
                if ((Test-IsReparsePoint -Attributes $fileAttributes) -or
                    (($fileAttributes -band [System.IO.FileAttributes]::Directory) -ne 0) -or
                    (($fileAttributes -band [System.IO.FileAttributes]::Device) -ne 0)) {
                    $fileErrorType = 'not-a-regular-file'
                    $fileErrorMessage = 'The path is no longer a regular file.'
                }
            }
        }
        catch {
            $baseException = $_.Exception.GetBaseException()
            if ($baseException -is [System.IO.FileNotFoundException] -or
                $baseException -is [System.IO.DirectoryNotFoundException]) {
                $fileErrorType = 'file-disappeared'
                $fileErrorMessage = 'The file disappeared after the initial search.'
            }
            elseif ($baseException -is [System.UnauthorizedAccessException]) {
                $fileErrorType = 'file-unreadable'
                $fileErrorMessage = 'The file is not readable in the current session.'
            }
            elseif ($baseException -is [System.IO.IOException]) {
                $fileErrorType = 'file-read-error'
                $detail = ConvertTo-RelativePathMessage -Message $baseException.Message -FullPath $sourceFile -RelativePath $relativePath
                $fileErrorMessage = 'The file could not be read. ' + $detail
            }
            else {
                $fileErrorType = 'file-unreadable'
                $detail = ConvertTo-RelativePathMessage -Message $baseException.Message -FullPath $sourceFile -RelativePath $relativePath
                $fileErrorMessage = 'The file is not accessible in the current session. ' + $detail
            }
        }

        if ($fileErrorType -ne '') {
            if ($script:ContinueMode) {
                Add-WarningRecord -RelativePath $relativePath -ProblemType $fileErrorType -Message $fileErrorMessage
                Write-ConsoleError -Message "Warning: skipped file: $relativePath"
                $script:FilesSkipped = $script:FilesSkipped + 1
                continue
            }
            Stop-Merger -Code 2 -Message "$fileErrorMessage Path: $relativePath"
        }

        $stagingResult = Write-TemporaryFileContent -SourceFile $sourceFile
        if (-not $stagingResult.Success) {
            if ($script:ContinueMode) {
                $warningMessage = $stagingResult.Message
                if (-not [string]::IsNullOrEmpty($stagingResult.Detail)) {
                    $warningMessage += ' ' + $stagingResult.Detail
                }
                Add-WarningRecord -RelativePath $relativePath -ProblemType $stagingResult.Type -Message $warningMessage
                Write-ConsoleError -Message "Warning: skipped file: $relativePath"
                if (-not [string]::IsNullOrEmpty($stagingResult.Detail)) {
                    Write-ConsoleError -Message "  $($stagingResult.Detail)"
                }
                $script:FilesSkipped = $script:FilesSkipped + 1
                continue
            }
            Stop-Merger -Code 2 -Message "$($stagingResult.Message) Path: $relativePath"
        }

        $fileNumber = ([int]($script:FilesIncluded + 1)).ToString('D6', [System.Globalization.CultureInfo]::InvariantCulture)
        Write-FileSegment -RelativePath $relativePath -FileNumber $fileNumber
        Add-SegmentToBody -BodyStream $script:BodyStream
        $script:FilesIncluded = $script:FilesIncluded + 1
    }

    try {
        $script:BodyStream.Flush()
        $script:BodyStream.Dispose()
        $script:BodyStream = $null
    }
    catch {
        if ($null -ne $script:BodyStream) { try { $script:BodyStream.Dispose() } catch { } }
        Stop-Merger -Code 2 -Message 'could not finalize the temporary combined body.'
    }

    if ($script:FilesIncluded -eq 0) {
        [Console]::Out.WriteLine('')
        [Console]::Out.WriteLine('Collection could not be generated: no usable Markdown files remain.')
        [Console]::Out.WriteLine("Files skipped: $script:FilesSkipped")
        [Console]::Out.WriteLine("Directories skipped: $script:DirectoriesSkipped")
        [Console]::Out.WriteLine('Collection status: PARTIAL')
        [Console]::Out.WriteLine('Exit code: 1')
        return 1
    }

    # 3.6 Create the output directory exclusively. CreateDirectoryW fails if a
    # concurrent process has created the destination after the earlier check.
    if (Test-PathEntryExists -Path $script:OutputRoot) {
        Stop-Merger -Code 2 -Message "the output path is already occupied: $script:OutputRoot"
    }

    # Native methods were initialized before the temporary workspace was created.
    $created = [MarkdownMergerNativeMethods]::CreateDirectoryW($script:OutputRoot, [IntPtr]::Zero)
    if (-not $created) {
        $nativeError = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
        if ($nativeError -eq 80 -or $nativeError -eq 183) {
            Stop-Merger -Code 2 -Message "the output path became occupied before it could be created: $script:OutputRoot"
        }
        $nativeMessage = [System.ComponentModel.Win32Exception]::new($nativeError).Message
        Stop-Merger -Code 2 -Message "could not create the output directory: $nativeMessage"
    }
    $script:OutputDirectoryCreated = $true

    try {
        $outputAttributes = Get-PathAttributes -Path $script:OutputRoot
        if ((($outputAttributes -band [System.IO.FileAttributes]::Directory) -eq 0) -or
            (Test-IsReparsePoint -Attributes $outputAttributes)) {
            Stop-Merger -Code 2 -Message 'the output directory is not a safe directory.'
        }
    }
    catch {
        if ($null -ne $script:RequestedExitCode) { throw }
        Stop-Merger -Code 2 -Message "the output directory is not accessible: $($_.Exception.Message)"
    }

    $script:OutputTemporaryFile = [System.IO.Path]::Combine($script:OutputRoot, '.markdown-merger-output.' + [Guid]::NewGuid().ToString('N'))
    try {
        $outputStream = [System.IO.File]::Open(
            $script:OutputTemporaryFile, [System.IO.FileMode]::CreateNew,
            [System.IO.FileAccess]::Write, [System.IO.FileShare]::None
        )
        # Cleanup may remove this path only after this process successfully created it.
        $script:OutputTemporaryFileCreated = $true
    }
    catch { Stop-Merger -Code 2 -Message 'could not create the temporary output document.' }

    try {
        Write-Utf8Text -Stream $outputStream -Text "# Combined Markdown Context`n`n"
        Write-Utf8Text -Stream $outputStream -Text "Generated by: Markdown Merger`n"
        Write-Utf8Text -Stream $outputStream -Text "Source directory: $script:SourceName`n"
        if ($script:TreeMode) { Write-Utf8Text -Stream $outputStream -Text "Collection mode: Recursive`n" }
        else { Write-Utf8Text -Stream $outputStream -Text "Collection mode: Non-recursive`n" }

        if ($script:FilesSkipped -gt 0 -or $script:DirectoriesSkipped -gt 0) {
            Write-Utf8Text -Stream $outputStream -Text "Collection status: PARTIAL`n"
        }
        else {
            Write-Utf8Text -Stream $outputStream -Text "Collection status: COMPLETE`n"
        }
        Write-Utf8Text -Stream $outputStream -Text "Files included: $script:FilesIncluded`n"
        Write-Utf8Text -Stream $outputStream -Text "Files skipped: $script:FilesSkipped`n"
        Write-Utf8Text -Stream $outputStream -Text "Directories skipped: $script:DirectoriesSkipped`n`n"

        Assert-OwnedWorkspaceFile -Path $script:BodyTemporaryFile
        $bodyReadStream = [System.IO.File]::Open(
            $script:BodyTemporaryFile, [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read
        )
        try {
            Copy-StreamChecked -InputStream $bodyReadStream -OutputStream $outputStream -FailureMessage 'could not append the combined body to the final document.'
        }
        finally { $bodyReadStream.Dispose() }

        if ($script:WarningCount -gt 0) {
            Write-Utf8Text -Stream $outputStream -Text "# Collection Warnings`n`n"
            Write-Utf8Text -Stream $outputStream -Text "The following files or directories were omitted during collection:`n`n"
            Write-Utf8Text -Stream $outputStream -Text ('```jsonl' + "`n")

            $warningsReadStream = $null
            try {
                Assert-OwnedWorkspaceFile -Path $script:WarningsTemporaryFile
                $warningsReadStream = [System.IO.File]::Open(
                    $script:WarningsTemporaryFile, [System.IO.FileMode]::Open,
                    [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read
                )
                Copy-StreamChecked -InputStream $warningsReadStream -OutputStream $outputStream -FailureMessage 'could not append collection warnings to the final document.'
            }
            catch {
                if ($null -ne $script:RequestedExitCode) { throw }
                Stop-Merger -Code 2 -Message "could not read the temporary warning log: $($_.Exception.Message)"
            }
            finally {
                if ($null -ne $warningsReadStream) { $warningsReadStream.Dispose() }
            }

            Write-Utf8Text -Stream $outputStream -Text '```'
            Write-Utf8Text -Stream $outputStream -Text "`n"
        }

        $outputStream.Flush()
    }
    catch {
        if ($null -ne $script:RequestedExitCode) { throw }
        Stop-Merger -Code 2 -Message "could not write the combined Markdown document: $($_.Exception.Message)"
    }
    finally {
        if ($null -ne $outputStream) { $outputStream.Dispose() }
    }

    # Revalidate both paths immediately before publication. The temporary file
    # was created by this process, but another process could have changed either
    # path after the streams were closed.
    try {
        $publishDirectoryAttributes = Get-PathAttributes -Path $script:OutputRoot
        if ((($publishDirectoryAttributes -band [System.IO.FileAttributes]::Directory) -eq 0) -or
            (Test-IsReparsePoint -Attributes $publishDirectoryAttributes)) {
            Stop-Merger -Code 2 -Message 'the output directory changed or is no longer a safe directory before publication.'
        }

        $temporaryOutputAttributes = Get-PathAttributes -Path $script:OutputTemporaryFile
        if ((($temporaryOutputAttributes -band [System.IO.FileAttributes]::Directory) -ne 0) -or
            (($temporaryOutputAttributes -band [System.IO.FileAttributes]::Device) -ne 0) -or
            (Test-IsReparsePoint -Attributes $temporaryOutputAttributes)) {
            Stop-Merger -Code 2 -Message 'the temporary output path is no longer a regular file.'
        }
    }
    catch {
        if ($null -ne $script:RequestedExitCode) { throw }
        Stop-Merger -Code 2 -Message "could not validate the output paths before publication: $($_.Exception.Message)"
    }

    # File.Move on Windows fails when the destination exists; it never replaces it.
    try { [System.IO.File]::Move($script:OutputTemporaryFile, $script:OutputFile) }
    catch { Stop-Merger -Code 2 -Message "could not publish the combined document: $script:OutputFile. $($_.Exception.Message)" }

    $script:OutputTemporaryFile = ''
    $script:OutputTemporaryFileCreated = $false
    $script:OutputCommitted = $true

    # The workspace is no longer needed after successful publication.
    $temporaryCleanupErrors = 0
    if (-not (Remove-TemporaryWorkspace)) {
        Write-ConsoleError -Message "Warning: could not safely remove temporary working directory: $script:WorkDirectory"
        $temporaryCleanupErrors = $temporaryCleanupErrors + 1
    }

    # 3.7 Final summary
    [Console]::Out.WriteLine('')
    if ($script:FilesSkipped -gt 0 -or $script:DirectoriesSkipped -gt 0) {
        [Console]::Out.WriteLine('Collection completed with warnings.')
    }
    elseif ($temporaryCleanupErrors -gt 0) {
        [Console]::Out.WriteLine('Collection completed, but temporary cleanup reported errors.')
    }
    else {
        [Console]::Out.WriteLine('Collection completed successfully.')
    }

    [Console]::Out.WriteLine("Files included: $script:FilesIncluded")
    [Console]::Out.WriteLine("Files skipped: $script:FilesSkipped")
    [Console]::Out.WriteLine("Directories skipped: $script:DirectoriesSkipped")
    [Console]::Out.WriteLine("Temporary cleanup errors: $temporaryCleanupErrors")
    [Console]::Out.WriteLine('')

    if ($script:FilesSkipped -gt 0 -or $script:DirectoriesSkipped -gt 0) {
        [Console]::Out.WriteLine('Collection status: PARTIAL')
    }
    else {
        [Console]::Out.WriteLine('Collection status: COMPLETE')
    }
    [Console]::Out.WriteLine("Output: $script:OutputDirectoryName/")
    [Console]::Out.WriteLine("Document: $([System.IO.Path]::GetFileName($script:OutputFile))")

    if ($script:FilesSkipped -gt 0 -or $script:DirectoriesSkipped -gt 0 -or $temporaryCleanupErrors -gt 0) {
        [Console]::Out.WriteLine('Exit code: 1')
        return 1
    }

    [Console]::Out.WriteLine('Exit code: 0')
    return 0
}

# -----------------------------------------------------------------------------
# 4. Cleanup and script entry point
# -----------------------------------------------------------------------------

function Invoke-MergerCleanup {
    param([int]$CurrentExitCode)

    $cleanupFailed = $false

    if ($null -ne $script:BodyStream) {
        try { $script:BodyStream.Dispose() }
        catch {
            Write-ConsoleError -Message 'Warning: could not close the temporary combined-body stream.'
            $cleanupFailed = $true
        }
        $script:BodyStream = $null
    }

    if ($script:OutputTemporaryFileCreated -and
        -not [string]::IsNullOrEmpty($script:OutputTemporaryFile)) {
        if (Test-PathEntryExists -Path $script:OutputTemporaryFile) {
            try {
                # Never delete through an output path that may have been replaced
                # with a junction or another reparse point after file creation.
                $outputParentAttributes = Get-PathAttributes -Path $script:OutputRoot
                if ((($outputParentAttributes -band [System.IO.FileAttributes]::Directory) -eq 0) -or
                    (Test-IsReparsePoint -Attributes $outputParentAttributes)) {
                    throw 'the output parent is no longer a regular directory.'
                }

                $temporaryOutputAttributes = Get-PathAttributes -Path $script:OutputTemporaryFile
                if ((($temporaryOutputAttributes -band [System.IO.FileAttributes]::Directory) -ne 0) -or
                    (($temporaryOutputAttributes -band [System.IO.FileAttributes]::Device) -ne 0) -or
                    (Test-IsReparsePoint -Attributes $temporaryOutputAttributes)) {
                    throw 'the temporary output path is no longer a regular file.'
                }
                [System.IO.File]::Delete($script:OutputTemporaryFile)
                if (Test-PathEntryExists -Path $script:OutputTemporaryFile) {
                    throw 'the temporary output file still exists after deletion.'
                }
                $script:OutputTemporaryFileCreated = $false
            }
            catch {
                Write-ConsoleError -Message "Warning: could not safely remove temporary output file: $script:OutputTemporaryFile"
                $cleanupFailed = $true
            }
        }
        else {
            # It may already have been moved or removed by the filesystem.
            $script:OutputTemporaryFileCreated = $false
        }
    }

    if (-not (Remove-TemporaryWorkspace)) {
        Write-ConsoleError -Message "Warning: could not safely remove temporary working directory: $script:WorkDirectory"
        $cleanupFailed = $true
    }

    if ($script:OutputDirectoryCreated -and -not $script:OutputCommitted -and
        -not [string]::IsNullOrEmpty($script:OutputRoot) -and (Test-PathEntryExists -Path $script:OutputRoot)) {
        try {
            $attributes = Get-PathAttributes -Path $script:OutputRoot
            if ((($attributes -band [System.IO.FileAttributes]::Directory) -eq 0) -or
                (Test-IsReparsePoint -Attributes $attributes)) {
                Write-ConsoleError -Message "Warning: the output path is no longer a safe directory and was not removed: $script:OutputRoot"
                $cleanupFailed = $true
            }
            else {
                $remaining = @([System.IO.Directory]::GetFileSystemEntries($script:OutputRoot))
                if ($remaining.Count -eq 0) {
                    [System.IO.Directory]::Delete($script:OutputRoot, $false)
                }
                else {
                    Write-ConsoleError -Message "Warning: the output directory was not removed because it is no longer empty: $script:OutputRoot"
                    $cleanupFailed = $true
                }
            }
        }
        catch {
            Write-ConsoleError -Message "Warning: the output directory could not be safely removed: $script:OutputRoot"
            $cleanupFailed = $true
        }
    }

    if ($cleanupFailed -and $CurrentExitCode -eq 0) { return 1 }
    return $CurrentExitCode
}

$finalExitCode = 1
try {
    $finalExitCode = Invoke-MarkdownMerger -Arguments @($args)
}
catch {
    if ($null -ne $script:RequestedExitCode) {
        $finalExitCode = [int]$script:RequestedExitCode
    }
    else {
        $finalExitCode = 1
    }
    $topLevelErrorMessage = $_.Exception.Message
    Write-ConsoleError -Message ('Error: ' + $topLevelErrorMessage)
}
finally {
    $finalExitCode = Invoke-MergerCleanup -CurrentExitCode $finalExitCode
}

exit $finalExitCode
