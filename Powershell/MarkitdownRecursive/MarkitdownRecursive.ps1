<#
.SYNOPSIS
    Converts visible files in a folder to Markdown using Microsoft MarkItDown.

.DESCRIPTION
    By default, only regular files directly inside the source folder are processed.
    Use -Tree to process files in all visible subfolders and reproduce the visible
    directory structure in the output folder, including empty directories.

    Existing Markdown files are copied byte-for-byte without conversion. Hidden
    entries, symbolic links, and junctions are skipped. Existing destination
    files are never overwritten.

    The MarkItDown command-line application must be available in PATH for the
    current PowerShell session.

.PARAMETER SourcePath
    Source folder. If omitted, the current working directory is used.

.PARAMETER Tree
    Process the source folder and all its visible subfolders recursively.

.PARAMETER Help
    Displays the built-in usage information.

.EXAMPLE
    .\MarkitdownRecursive.ps1

.EXAMPLE
    .\MarkitdownRecursive.ps1 -SourcePath "$HOME\Documents"

.EXAMPLE
    .\MarkitdownRecursive.ps1 -SourcePath "$HOME\Documents" -Tree

.EXAMPLE
    .\MarkitdownRecursive.ps1 -Tree

.EXITCODES
    0  Processing completed successfully.
    1  Processing completed with one or more file, directory, traversal,
       or temporary-cleanup errors.
    2  Invalid source, missing dependency, invalid output path, or another
       startup problem prevented processing.
    130 Processing was interrupted by Ctrl+C.
#>

#Requires -Version 5.1

param(
    [Parameter(Position = 0)]
    [string]$SourcePath = (Get-Location).Path,

    [switch]$Tree,

    [switch]$Help,

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$UnexpectedArguments
)

# -----------------------------------------------------------------------------
# 1. Script state and basic output helpers
# -----------------------------------------------------------------------------

$script:SourceDir = $null
$script:SourceName = $null
$script:OutputRoot = $null
$script:MarkItDownPath = $null
$script:CurrentTempFile = $null
$script:CurrentTempDir = $null
$script:OrphanTempDirs = New-Object 'System.Collections.Generic.List[string]'
$script:TempCleanupErrors = 0
$script:LastTempDirectoryError = $null
$script:SourcePathResolutionFallback = $false

function Write-ErrorLine {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message
    )

    [Console]::Error.WriteLine($Message)
}

function Write-InfoLine {
    param(
        [string]$Message
    )

    [Console]::Out.WriteLine($Message)
}

function Write-Usage {
    @'
Usage:
  .\MarkitdownRecursive.ps1 [-SourcePath] <folder> [-Tree]
  .\MarkitdownRecursive.ps1 [-Tree]

Parameters:
  -SourcePath   One source folder. If omitted, the current directory is used.
  -Tree         Process the source folder and all visible subfolders recursively.
  -Help         Display this help message.

By default, only regular files directly inside the source folder are processed.
With -Tree, files in visible subfolders are processed recursively and the visible
folder structure is reproduced in the output, including empty directories.

The result is saved inside a folder named "Name Markdown".
Files keep their base name and receive the .md extension.

Names beginning with a dot and entries with the Windows Hidden attribute are
skipped. Symbolic links and junctions inside the source tree are not followed.
The supplied source path is normalized without relying on Resolve-Path, so extended-
length paths can be handled in Windows PowerShell 5.1. Drive-relative paths such as
D:Reports use PowerShell's retained current location for that drive. Use an absolute path
when you need the same unambiguous source location across different sessions. The physical directory is
used when Windows provides a normalized path. If a network filesystem does not
support that query, its absolute path is used with a warning. Other reparse-point
items, such as cloud placeholders, are not treated as links; reading an online-only
file may trigger its download.
Existing .md files are copied without conversion. Results are never overwritten.

MarkItDown must be installed on Windows and its 'markitdown' command must be
available in PATH in this PowerShell session.

Exit codes:
  0   Success
  1   Processing completed with errors
  2   Startup or validation error
  130 Interrupted by Ctrl+C
'@
}

function Get-ExistingPathItem {
    param(
        [Parameter(Mandatory = $true)]
        [string]$LiteralPath
    )

    # Use .NET directly instead of Get-Item so extended-length DOS and UNC paths
    # remain usable in Windows PowerShell 5.1 as well as PowerShell 7.
    try {
        $attributes = [System.IO.File]::GetAttributes($LiteralPath)
        $isDirectory = (($attributes -band [System.IO.FileAttributes]::Directory) -ne 0)

        return [pscustomobject]@{
            FullName      = $LiteralPath
            PSIsContainer = $isDirectory
            Attributes    = $attributes
        }
    }
    catch {
        # Static .NET method calls made from PowerShell are commonly wrapped in
        # MethodInvocationException. Inspect the underlying exception so a
        # genuinely missing path is treated as absent rather than as a fatal error.
        $exception = $_.Exception.GetBaseException()
        if ($exception -is [System.IO.FileNotFoundException] -or
            $exception -is [System.IO.DirectoryNotFoundException]) {
            return $null
        }

        # Some .NET Framework calls surface Win32 ERROR_FILE_NOT_FOUND (2) or
        # ERROR_PATH_NOT_FOUND (3) as a base IOException instead of a specific
        # FileNotFoundException/DirectoryNotFoundException.
        if ($exception -is [System.IO.IOException]) {
            $nativeCode = ($exception.HResult -band 0xFFFF)
            if ($nativeCode -eq 2 -or $nativeCode -eq 3) {
                return $null
            }
        }

        throw
    }
}

function Get-EntryReparseTag {
    param(
        [Parameter(Mandatory = $true)]
        [string]$LiteralPath,

        [Parameter(Mandatory = $true)]
        [System.IO.FileAttributes]$Attributes
    )

    if (($Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0) {
        return [uint32]0
    }

    return [MarkdownTreeTools.MarkitdownRecursiveNativeV6]::GetReparseTag($LiteralPath)
}

function Test-IsSymbolicLinkOrJunction {
    param(
        [Parameter(Mandatory = $true)]
        [string]$LiteralPath,

        [Parameter(Mandatory = $true)]
        [System.IO.FileAttributes]$Attributes
    )

    # The Windows Name Surrogate tag bit identifies reparse points that stand
    # in for another filesystem name. It covers Windows links, junctions, and
    # WSL symbolic links, while cloud placeholders use a different tag class.
    $reparseTag = Get-EntryReparseTag -LiteralPath $LiteralPath -Attributes $Attributes
    return (($reparseTag -band [uint32]536870912) -ne 0)
}

function Test-IsSpecialReparseEntry {
    param(
        [Parameter(Mandatory = $true)]
        [string]$LiteralPath,

        [Parameter(Mandatory = $true)]
        [System.IO.FileAttributes]$Attributes
    )

    $reparseTag = Get-EntryReparseTag -LiteralPath $LiteralPath -Attributes $Attributes
    $tagText = $reparseTag.ToString('X8')

    # These tags represent application execution links or WSL special entries
    # (Unix sockets, FIFOs, character devices, and block devices), not documents.
    return ($tagText -eq '8000001B' -or $tagText -eq '80000023' -or
        $tagText -eq '80000024' -or $tagText -eq '80000025' -or
        $tagText -eq '80000026')
}

function Test-IsHiddenEntry {
    param(
        [Parameter(Mandatory = $true)]
        [string]$LiteralPath,

        [Parameter(Mandatory = $true)]
        [System.IO.FileAttributes]$Attributes
    )

    $entryName = [System.IO.Path]::GetFileName($LiteralPath)
    if ($entryName.StartsWith('.', [System.StringComparison]::Ordinal)) {
        return $true
    }

    return (($Attributes -band [System.IO.FileAttributes]::Hidden) -ne 0)
}

function Test-IsInsideOutputRoot {
    param(
        [Parameter(Mandatory = $true)]
        [string]$LiteralPath
    )

    # All inventoried entries are absolute paths returned by the filesystem API.
    # Keep their exact spelling instead of normalizing device/volume paths again.
    $candidate = $LiteralPath
    $root = $script:OutputRoot
    $comparison = [System.StringComparison]::OrdinalIgnoreCase

    if ($candidate.Equals($root, $comparison)) {
        return $true
    }

    $rootPrefix = $root
    if (-not $rootPrefix.EndsWith([string][System.IO.Path]::DirectorySeparatorChar) -and
        -not $rootPrefix.EndsWith([string][System.IO.Path]::AltDirectorySeparatorChar)) {
        $rootPrefix += [System.IO.Path]::DirectorySeparatorChar
    }

    return $candidate.StartsWith($rootPrefix, $comparison)
}

# -----------------------------------------------------------------------------
# 2. Safe destination directory handling
# -----------------------------------------------------------------------------

function Initialize-DestinationDirectory {
    param(
        [Parameter(Mandatory = $true)]
        [string]$SourceDirectory
    )

    # Revalidate the output root every time a destination path is prepared.
    try {
        $rootItem = Get-ExistingPathItem -LiteralPath $script:OutputRoot
    }
    catch {
        return $null
    }

    if ($null -eq $rootItem -or -not $rootItem.PSIsContainer) {
        return $null
    }

    try {
        $rootAttributes = [System.IO.File]::GetAttributes($script:OutputRoot)
        if (Test-IsSymbolicLinkOrJunction -LiteralPath $script:OutputRoot -Attributes $rootAttributes) {
            return $null
        }
    }
    catch {
        return $null
    }

    # SourceDirectory is already an absolute path from the canonical source tree.
    # Avoid re-normalizing it so volume-GUID paths remain valid on Windows.
    $normalizedSourceDirectory = $SourceDirectory
    $comparison = [System.StringComparison]::OrdinalIgnoreCase
    if ($normalizedSourceDirectory.Equals($script:SourceDir, $comparison)) {
        return $script:OutputRoot
    }

    $sourcePrefix = $script:SourceDir
    if (-not $sourcePrefix.EndsWith([string][System.IO.Path]::DirectorySeparatorChar) -and
        -not $sourcePrefix.EndsWith([string][System.IO.Path]::AltDirectorySeparatorChar)) {
        $sourcePrefix += [System.IO.Path]::DirectorySeparatorChar
    }

    if (-not $normalizedSourceDirectory.StartsWith($sourcePrefix, $comparison)) {
        return $null
    }

    $relativePath = $normalizedSourceDirectory.Substring($sourcePrefix.Length)
    $separators = [char[]]@(
        [System.IO.Path]::DirectorySeparatorChar,
        [System.IO.Path]::AltDirectorySeparatorChar
    )
    $pathParts = $relativePath.Split(
        $separators,
        [System.StringSplitOptions]::RemoveEmptyEntries
    )

    $currentDestination = $script:OutputRoot

    foreach ($part in $pathParts) {
        if ([string]::IsNullOrEmpty($part)) {
            continue
        }

        $currentDestination = [System.IO.Path]::Combine(
            $currentDestination,
            ($part + ' Markdown')
        )

        try {
            $destinationItem = Get-ExistingPathItem -LiteralPath $currentDestination
        }
        catch {
            return $null
        }

        if ($null -ne $destinationItem) {
            if (-not $destinationItem.PSIsContainer) {
                return $null
            }

            try {
                $destinationAttributes = [System.IO.File]::GetAttributes($currentDestination)
                if (Test-IsSymbolicLinkOrJunction -LiteralPath $currentDestination -Attributes $destinationAttributes) {
                    return $null
                }
            }
            catch {
                return $null
            }
        }
        else {
            try {
                # Create exactly one directory level and fail rather than silently
                # accepting a path that appeared as a link between inspection and creation.
                $createdDirectory = [MarkdownTreeTools.MarkitdownRecursiveNativeV6]::CreateDirectoryW(
                    $currentDestination,
                    [IntPtr]::Zero
                )

                if (-not $createdDirectory) {
                    $nativeError = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
                    # A concurrent real directory creation is acceptable only
                    # after the same validation performed for an existing folder.
                    if ($nativeError -ne 183 -and $nativeError -ne 80) {
                        $win32Exception = New-Object -TypeName System.ComponentModel.Win32Exception -ArgumentList $nativeError
                        throw $win32Exception
                    }
                }

                $destinationItem = Get-ExistingPathItem -LiteralPath $currentDestination
                if ($null -eq $destinationItem -or -not $destinationItem.PSIsContainer) {
                    return $null
                }

                $destinationAttributes = [System.IO.File]::GetAttributes($currentDestination)
                if (Test-IsSymbolicLinkOrJunction -LiteralPath $currentDestination -Attributes $destinationAttributes) {
                    return $null
                }
            }
            catch {
                return $null
            }
        }
    }

    return $currentDestination
}

# -----------------------------------------------------------------------------
# 3. Temporary directory creation and cleanup
# -----------------------------------------------------------------------------

function Initialize-NativeDirectoryHelper {
    # CreateDirectoryW fails if the directory already exists. This avoids the
    # check-then-create race caused by Directory.CreateDirectory(), which accepts
    # an already existing directory without telling us who created it.
    if (-not ('MarkdownTreeTools.MarkitdownRecursiveNativeV6' -as [type])) {
        $nativeCode = @'
using System;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

namespace MarkdownTreeTools
{
    public static class MarkitdownRecursiveNativeV6
    {
        private static int _lastPhysicalPathError;

        // Set only when a remote filesystem cannot provide a normalized path.
        public static int LastPhysicalPathError
        {
            get { return _lastPhysicalPathError; }
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true, ExactSpelling = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static extern bool CreateDirectoryW(string path, IntPtr securityAttributes);

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true, ExactSpelling = true)]
        private static extern uint GetDriveTypeW(string rootPathName);

        private static string ToDriveTypePath(string path)
        {
            if (path.StartsWith(@"\\?\UNC\", StringComparison.OrdinalIgnoreCase))
            {
                return @"\\" + path.Substring(8);
            }

            if (path.StartsWith(@"\\?\", StringComparison.OrdinalIgnoreCase))
            {
                return path.Substring(4);
            }

            return path;
        }

        private static bool IsDriveAbsolute(string path)
        {
            return path != null && path.Length >= 3 &&
                Char.IsLetter(path[0]) && path[1] == ':' && path[2] == '\\';
        }

        private static bool IsDriveRelative(string path)
        {
            return path != null && path.Length >= 2 &&
                Char.IsLetter(path[0]) && path[1] == ':' &&
                (path.Length == 2 || path[2] != '\\');
        }

        private static string StripExtendedPrefix(string path)
        {
            if (path.StartsWith(@"\\?\UNC\", StringComparison.OrdinalIgnoreCase))
            {
                return @"\\" + path.Substring(8);
            }

            if (path.StartsWith(@"\\?\", StringComparison.OrdinalIgnoreCase))
            {
                string remainder = path.Substring(4);
                if (IsDriveAbsolute(remainder))
                {
                    return remainder;
                }

                // Volume-GUID paths are already absolute device paths. Keep their
                // prefix because it is part of the volume namespace.
                if (remainder.StartsWith("Volume{", StringComparison.OrdinalIgnoreCase))
                {
                    return path;
                }

                throw new ArgumentException("Unsupported Windows device path.", "path");
            }

            if (path.StartsWith(@"\\.\", StringComparison.OrdinalIgnoreCase))
            {
                throw new ArgumentException("Device namespace paths are not valid source folders.", "path");
            }

            return path;
        }

        private static void SplitAbsolutePath(string path, out string root, out string remainder)
        {
            if (path.StartsWith(@"\\?\Volume{", StringComparison.OrdinalIgnoreCase))
            {
                int closingBrace = path.IndexOf('}');
                if (closingBrace < 0)
                {
                    throw new ArgumentException("Invalid volume-GUID path.", "path");
                }

                int rootEnd = closingBrace + 1;
                if (rootEnd < path.Length)
                {
                    if (path[rootEnd] != '\\')
                    {
                        throw new ArgumentException("Invalid volume-GUID path root.", "path");
                    }
                    rootEnd++;
                }

                root = path.Substring(0, rootEnd);
                if (!root.EndsWith("\\", StringComparison.Ordinal))
                {
                    root += "\\";
                }
                remainder = path.Length > rootEnd ? path.Substring(rootEnd) : String.Empty;
                return;
            }

            if (path.StartsWith(@"\\", StringComparison.Ordinal))
            {
                int serverEnd = path.IndexOf('\\', 2);
                if (serverEnd <= 2)
                {
                    throw new ArgumentException("The UNC path must contain a server and share name.", "path");
                }

                int shareEnd = path.IndexOf('\\', serverEnd + 1);
                if (shareEnd < 0)
                {
                    root = path + "\\";
                    remainder = String.Empty;
                    return;
                }

                if (shareEnd == serverEnd + 1)
                {
                    throw new ArgumentException("The UNC path must contain a share name.", "path");
                }

                root = path.Substring(0, shareEnd + 1);
                remainder = path.Substring(shareEnd + 1);
                return;
            }

            if (IsDriveAbsolute(path))
            {
                root = path.Substring(0, 3);
                remainder = path.Substring(3);
                return;
            }

            throw new ArgumentException("The path is not an absolute DOS, UNC, or volume-GUID path.", "path");
        }

        private static string NormalizeAbsolutePath(string path)
        {
            string root;
            string remainder;
            SplitAbsolutePath(path, out root, out remainder);

            string[] parts = remainder.Split(new char[] { '\\' }, StringSplitOptions.RemoveEmptyEntries);
            System.Collections.Generic.List<string> normalized =
                new System.Collections.Generic.List<string>();

            for (int index = 0; index < parts.Length; index++)
            {
                string part = parts[index];
                if (part == ".")
                {
                    continue;
                }

                if (part == "..")
                {
                    if (normalized.Count > 0)
                    {
                        normalized.RemoveAt(normalized.Count - 1);
                    }
                    continue;
                }

                normalized.Add(part);
            }

            if (normalized.Count == 0)
            {
                return root;
            }

            return root + String.Join("\\", normalized.ToArray());
        }

        private static string GetRootPath(string absolutePath)
        {
            string root;
            string remainder;
            SplitAbsolutePath(absolutePath, out root, out remainder);
            return root;
        }

        // Combine a drive-relative suffix with the current location retained by
        // the PowerShell FileSystem provider. Do not trim the root separator from
        // paths such as C:\; doing so would turn the drive root into the relative
        // path "C:" and make normalization ambiguous.
        private static string CombineDriveRelativePath(string baseDirectory, string suffix)
        {
            if (String.IsNullOrEmpty(suffix))
            {
                return baseDirectory;
            }

            if (baseDirectory.EndsWith("\\", StringComparison.Ordinal))
            {
                return baseDirectory + suffix;
            }

            return baseDirectory + "\\" + suffix;
        }

        // Resolve a source path without Resolve-Path. Windows PowerShell 5.1's
        // Resolve-Path can encounter MAX_PATH limitations before a long-path
        // prefix is applied. PowerShell passes its current location for the active
        // drive and, when needed, its separately retained location for another drive.
        public static string GetAbsoluteExtendedPath(
            string inputPath,
            string currentDirectory,
            string driveCurrentDirectory)
        {
            if (String.IsNullOrWhiteSpace(inputPath))
            {
                throw new ArgumentException("The source path cannot be empty.", "inputPath");
            }
            if (String.IsNullOrWhiteSpace(currentDirectory))
            {
                throw new ArgumentException("The current filesystem location is unavailable.", "currentDirectory");
            }

            string path = StripExtendedPrefix(inputPath.Replace('/', '\\'));
            string current = StripExtendedPrefix(currentDirectory.Replace('/', '\\'));
            current = NormalizeAbsolutePath(current);

            if (IsDriveRelative(path))
            {
                string requestedDrive = path.Substring(0, 2);
                string currentRoot = GetRootPath(current);
                string driveBaseDirectory = null;

                if (currentRoot.Length >= 2 &&
                    requestedDrive.Equals(currentRoot.Substring(0, 2), StringComparison.OrdinalIgnoreCase))
                {
                    driveBaseDirectory = current;
                }
                else
                {
                    if (String.IsNullOrWhiteSpace(driveCurrentDirectory))
                    {
                        throw new InvalidOperationException(
                            "PowerShell's current location for drive " + requestedDrive +
                            " could not be determined. Supply an absolute source path instead.");
                    }

                    driveBaseDirectory = NormalizeAbsolutePath(
                        StripExtendedPrefix(driveCurrentDirectory.Replace('/', '\\')));

                    string driveBaseRoot = GetRootPath(driveBaseDirectory);
                    if (driveBaseRoot.Length < 2 ||
                        !requestedDrive.Equals(driveBaseRoot.Substring(0, 2), StringComparison.OrdinalIgnoreCase))
                    {
                        throw new ArgumentException(
                            "The supplied PowerShell location does not belong to drive " + requestedDrive + ".",
                            "driveCurrentDirectory");
                    }
                }

                string suffix = path.Length > 2 ? path.Substring(2) : String.Empty;
                path = CombineDriveRelativePath(driveBaseDirectory, suffix);
            }
            else if (path.StartsWith("\\", StringComparison.Ordinal) &&
                     !path.StartsWith("\\\\", StringComparison.Ordinal))
            {
                // Root-relative path: keep the current drive/share root.
                path = GetRootPath(current) + path.TrimStart('\\');
            }
            else if (!path.StartsWith("\\\\", StringComparison.Ordinal) && !IsDriveAbsolute(path))
            {
                // Ordinary relative path.
                path = current.TrimEnd('\\') + "\\" + path;
            }

            string normalizedPath = NormalizeAbsolutePath(path);
            return ToExtendedPath(normalizedPath);
        }

        public static bool IsRemotePath(string path)
        {
            string driveTypePath = ToDriveTypePath(path);
            string root = Path.GetPathRoot(driveTypePath);
            if (String.IsNullOrEmpty(root))
            {
                return false;
            }

            // GetDriveTypeW requires a trailing backslash. Path.GetPathRoot can
            // return a UNC share root without it on some .NET implementations.
            if (!root.EndsWith("\\", StringComparison.Ordinal))
            {
                root += "\\";
            }

            const uint DRIVE_REMOTE = 4;
            return GetDriveTypeW(root) == DRIVE_REMOTE;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct FileAttributeTagInfo
        {
            public uint FileAttributes;
            public uint ReparseTag;
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true, ExactSpelling = true)]
        private static extern IntPtr CreateFileW(
            string fileName, uint desiredAccess, uint shareMode, IntPtr securityAttributes,
            uint creationDisposition, uint flagsAndAttributes, IntPtr templateFile);

        [DllImport("kernel32.dll", SetLastError = true, ExactSpelling = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool GetFileInformationByHandleEx(
            IntPtr fileHandle, int informationClass, out FileAttributeTagInfo information, uint bufferSize);

        [DllImport("kernel32.dll", SetLastError = true, ExactSpelling = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool CloseHandle(IntPtr handle);

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true, ExactSpelling = true)]
        private static extern uint GetFinalPathNameByHandleW(
            IntPtr fileHandle, StringBuilder filePath, uint filePathLength, uint flags);

        // Converts a fully qualified DOS or UNC path to the extended-length form.
        // This lets CreateFileW and subsequent filesystem APIs handle long paths.
        private static string ToExtendedPath(string path)
        {
            if (path.StartsWith("\\\\?\\", StringComparison.OrdinalIgnoreCase) ||
                path.StartsWith("\\\\.\\", StringComparison.OrdinalIgnoreCase))
            {
                return path;
            }

            if (path.StartsWith("\\\\", StringComparison.Ordinal))
            {
                return "\\\\?\\UNC\\" + path.Substring(2);
            }

            return "\\\\?\\" + path;
        }

        public static string GetExtendedPathForIo(string path)
        {
            return ToExtendedPath(path);
        }

        // Opens the directory normally (without OPEN_REPARSE_POINT), so Windows
        // follows symbolic links and junctions in the supplied path. The returned
        // path keeps its extended-length prefix so paths longer than MAX_PATH are
        // not accidentally converted back into legacy DOS/UNC paths.
        public static string GetPhysicalDirectoryPath(string path)
        {
            _lastPhysicalPathError = 0;
            const uint FILE_READ_ATTRIBUTES = 0x00000080;
            const uint FILE_SHARE_READ = 0x00000001;
            const uint FILE_SHARE_WRITE = 0x00000002;
            const uint FILE_SHARE_DELETE = 0x00000004;
            const uint OPEN_EXISTING = 3;
            const uint FILE_FLAG_BACKUP_SEMANTICS = 0x02000000;

            string extendedPath = ToExtendedPath(path);
            IntPtr handle = CreateFileW(
                extendedPath, FILE_READ_ATTRIBUTES,
                FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                IntPtr.Zero, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, IntPtr.Zero);

            if (handle == new IntPtr(-1))
            {
                throw new Win32Exception(Marshal.GetLastWin32Error());
            }

            try
            {
                int capacity = 512;
                while (capacity <= 32768)
                {
                    StringBuilder buffer = new StringBuilder(capacity);
                    uint length = GetFinalPathNameByHandleW(
                        handle, buffer, (uint)capacity, 0);

                    if (length == 0)
                    {
                        int error = Marshal.GetLastWin32Error();

                        // SMB may not support normalized-name queries for every
                        // path component. Microsoft documents ERROR_ACCESS_DENIED
                        // in this situation. Keep the fallback narrow: only a
                        // confirmed remote path and known query limitations qualify.
                        bool knownRemoteQueryLimitation =
                            error == 1 ||   // ERROR_INVALID_FUNCTION
                            error == 5 ||   // ERROR_ACCESS_DENIED
                            error == 50;    // ERROR_NOT_SUPPORTED

                        if (knownRemoteQueryLimitation && IsRemotePath(path))
                        {
                            _lastPhysicalPathError = error;
                            return null;
                        }

                        throw new Win32Exception(error);
                    }

                    if (length < capacity)
                    {
                        string finalPath = buffer.ToString();
                        // Keep the extended-length prefix for DOS, UNC, and
                        // volume-GUID paths. Removing it here would reintroduce
                        // MAX_PATH limitations in later System.IO operations.
                        return finalPath;
                    }

                    capacity = checked((int)length + 1);
                }

                throw new Win32Exception("The resolved directory path exceeds the supported buffer size.");
            }
            finally
            {
                CloseHandle(handle);
            }
        }

        public static uint GetReparseTag(string path)
        {
            const uint FILE_READ_ATTRIBUTES = 0x00000080;
            const uint FILE_SHARE_READ = 0x00000001;
            const uint FILE_SHARE_WRITE = 0x00000002;
            const uint FILE_SHARE_DELETE = 0x00000004;
            const uint OPEN_EXISTING = 3;
            const uint FILE_FLAG_OPEN_REPARSE_POINT = 0x00200000;
            const uint FILE_FLAG_BACKUP_SEMANTICS = 0x02000000;

            string extendedPath = ToExtendedPath(path);
            IntPtr handle = CreateFileW(
                extendedPath, FILE_READ_ATTRIBUTES, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                IntPtr.Zero, OPEN_EXISTING, FILE_FLAG_OPEN_REPARSE_POINT | FILE_FLAG_BACKUP_SEMANTICS, IntPtr.Zero);

            if (handle == new IntPtr(-1))
            {
                throw new Win32Exception(Marshal.GetLastWin32Error());
            }

            try
            {
                FileAttributeTagInfo information;
                uint size = (uint)Marshal.SizeOf(typeof(FileAttributeTagInfo));
                if (!GetFileInformationByHandleEx(handle, 9, out information, size))
                {
                    throw new Win32Exception(Marshal.GetLastWin32Error());
                }
                return information.ReparseTag;
            }
            finally
            {
                CloseHandle(handle);
            }
        }
    }
}
'@

        [void](Add-Type -TypeDefinition $nativeCode -ErrorAction Stop)
    }
}

function New-TemporaryDirectory {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ParentDirectory
    )

    $script:LastTempDirectoryError = $null

    for ($attempt = 0; $attempt -lt 20; $attempt++) {
        $token = [System.Guid]::NewGuid().ToString('N')
        $candidate = [System.IO.Path]::Combine(
            $ParentDirectory,
            ('.markitdown.' + $token)
        )

        $created = [MarkdownTreeTools.MarkitdownRecursiveNativeV6]::CreateDirectoryW(
            $candidate,
            [IntPtr]::Zero
        )

        if ($created) {
            # Track ownership immediately. If validation or later work fails,
            # the top-level finally block still knows which directory to remove.
            $script:CurrentTempDir = $candidate

            try {
                $attributes = [System.IO.File]::GetAttributes($candidate)
                if (($attributes -band [System.IO.FileAttributes]::Directory) -eq 0 -or
                    ($attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                    throw 'The newly created temporary path is not a safe directory.'
                }

                return $candidate
            }
            catch {
                $script:LastTempDirectoryError = $_.Exception.Message
                if (-not (Remove-TemporaryDirectory -DirectoryPath $candidate)) {
                    $script:OrphanTempDirs.Add($candidate)
                }
                $script:CurrentTempDir = $null
                return $null
            }
        }

        $nativeError = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
        if ($nativeError -eq 183 -or $nativeError -eq 80) {
            # ERROR_ALREADY_EXISTS or ERROR_FILE_EXISTS: generate another name.
            continue
        }

        try {
            $win32Exception = New-Object -TypeName System.ComponentModel.Win32Exception -ArgumentList $nativeError
            $script:LastTempDirectoryError = $win32Exception.Message
        }
        catch {
            $script:LastTempDirectoryError = ('Windows error {0}' -f $nativeError)
        }
        return $null
    }

    $script:LastTempDirectoryError = 'Could not obtain a unique temporary directory name after 20 attempts.'
    return $null
}

function Remove-TemporaryEntry {
    param(
        [Parameter(Mandatory = $true)]
        [string]$EntryPath
    )

    $attributes = [System.IO.File]::GetAttributes($EntryPath)
    $isDirectory = (($attributes -band [System.IO.FileAttributes]::Directory) -ne 0)
    $isReparsePoint = (($attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)

    if ($isReparsePoint) {
        # Delete the link itself; never recurse into its target.
        if ($isDirectory) {
            [System.IO.Directory]::Delete($EntryPath, $false)
        }
        else {
            [System.IO.File]::Delete($EntryPath)
        }
        return
    }

    if ($isDirectory) {
        $children = [System.IO.Directory]::GetFileSystemEntries($EntryPath)
        foreach ($child in $children) {
            Remove-TemporaryEntry -EntryPath $child
        }

        [System.IO.Directory]::Delete($EntryPath, $false)
        return
    }

    if (($attributes -band [System.IO.FileAttributes]::ReadOnly) -ne 0) {
        $attributes = $attributes -band (-bnot [System.IO.FileAttributes]::ReadOnly)
        [System.IO.File]::SetAttributes($EntryPath, $attributes)
    }

    [System.IO.File]::Delete($EntryPath)
}

function Remove-TemporaryDirectory {
    param(
        [Parameter(Mandatory = $true)]
        [string]$DirectoryPath,

        [switch]$Retry
    )

    if ([string]::IsNullOrEmpty($DirectoryPath)) {
        return $true
    }

    try {
        $item = Get-ExistingPathItem -LiteralPath $DirectoryPath
        if ($null -eq $item) {
            return $true
        }

        $attributes = [System.IO.File]::GetAttributes($DirectoryPath)
        $isDirectory = (($attributes -band [System.IO.FileAttributes]::Directory) -ne 0)
        if (-not $isDirectory) {
            throw 'The temporary path is no longer a directory.'
        }

        Remove-TemporaryEntry -EntryPath $DirectoryPath

        return $true
    }
    catch {
        Write-ErrorLine ("Warning: could not completely remove temporary directory '{0}': {1}" -f $DirectoryPath, $_.Exception.Message)
        # Count the first failed cleanup attempt only. The final retry is a
        # recovery attempt, not a second independent cleanup failure.
        if (-not $Retry) {
            $script:TempCleanupErrors++
        }
        return $false
    }
}

function Remove-CurrentTemporaryDirectory {
    if (-not [string]::IsNullOrEmpty($script:CurrentTempDir)) {
        $temporaryDirectory = $script:CurrentTempDir
        if (-not (Remove-TemporaryDirectory -DirectoryPath $temporaryDirectory)) {
            $script:OrphanTempDirs.Add($temporaryDirectory)
        }
    }

    $script:CurrentTempFile = $null
    $script:CurrentTempDir = $null
}

function Test-IsRegularFileReadable {
    param(
        [Parameter(Mandatory = $true)]
        [string]$LiteralPath
    )

    $stream = $null
    try {
        $stream = [System.IO.File]::Open(
            $LiteralPath,
            [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::Read,
            ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete)
        )
        return $true
    }
    catch {
        return $false
    }
    finally {
        if ($null -ne $stream) {
            $stream.Dispose()
        }
    }
}

# Ctrl+C stops the current PowerShell pipeline. The processing finally block
# performs temporary cleanup while the script unwinds; this trap maps the
# interruption to the conventional exit code used by the Zsh implementation.
trap [System.Management.Automation.PipelineStoppedException] {
    Write-ErrorLine 'Process interrupted by Ctrl+C.'
    exit 130
}

# -----------------------------------------------------------------------------
# 4. Help and startup validation
# -----------------------------------------------------------------------------

if ($Help) {
    Write-Usage
    exit 0
}

# Capture remaining positional arguments explicitly so they can be rejected
# with the documented startup-validation exit code.
$unboundArguments = $UnexpectedArguments
if ($null -ne $unboundArguments -and $unboundArguments.Count -gt 0) {
    Write-Usage
    Write-ErrorLine 'Error: unexpected positional argument(s) received. Supply only the supported parameters.'
    exit 2
}

if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
    Write-ErrorLine 'Error: this PowerShell implementation is intended for Windows.'
    exit 2
}

if ([string]::IsNullOrWhiteSpace($SourcePath)) {
    Write-ErrorLine 'Error: the source folder path cannot be empty.'
    exit 2
}

try {
    Initialize-NativeDirectoryHelper
}
catch {
    Write-ErrorLine ("Error: could not initialize the Windows filesystem helper: {0}" -f $_.Exception.Message)
    exit 2
}

try {
    $currentLocation = Get-Location
    if ($currentLocation.Provider.Name -ne 'FileSystem') {
        throw 'The current PowerShell location is not in the FileSystem provider. Change to a filesystem folder or provide an absolute source path while using a filesystem location.'
    }

    # Resolve absolute, ordinary relative, root-relative, and drive-relative paths.
    # PowerShell retains a separate current location for each PSDrive. Use that
    # location for forms such as D:Reports instead of relying on the Win32 process
    # current-directory environment, which may not match the current runspace.
    $driveCurrentDirectory = $null
    $driveRelativeMatch = [regex]::Match($SourcePath, '^(?<Drive>[A-Za-z]):(?<Suffix>[^\\/].*)?$')
    if ($driveRelativeMatch.Success) {
        $requestedDrive = $driveRelativeMatch.Groups['Drive'].Value + ':'
        $currentDriveIdentifier = ''

        if ($null -ne $currentLocation.Drive -and
            -not [string]::IsNullOrWhiteSpace($currentLocation.Drive.Name)) {
            $currentDriveIdentifier = ([string]$currentLocation.Drive.Name).TrimEnd(':') + ':'
        }

        if (-not $requestedDrive.Equals($currentDriveIdentifier, [System.StringComparison]::OrdinalIgnoreCase)) {
            try {
                $driveLocation = Get-Location -PSDrive $driveRelativeMatch.Groups['Drive'].Value -ErrorAction Stop
                if ($null -eq $driveLocation -or
                    $driveLocation.Provider.Name -ne 'FileSystem' -or
                    [string]::IsNullOrWhiteSpace($driveLocation.ProviderPath)) {
                    throw "PowerShell did not return a filesystem location for drive $requestedDrive."
                }

                $driveCurrentDirectory = $driveLocation.ProviderPath
            }
            catch {
                throw "Could not determine PowerShell's current location for drive ${requestedDrive}. Supply an absolute source path instead. Details: $($_.Exception.Message)"
            }
        }
    }

    $sourcePathForIo = [MarkdownTreeTools.MarkitdownRecursiveNativeV6]::GetAbsoluteExtendedPath(
        $SourcePath,
        $currentLocation.ProviderPath,
        $driveCurrentDirectory
    )
    $sourceAttributes = [System.IO.File]::GetAttributes($sourcePathForIo)
    if (($sourceAttributes -band [System.IO.FileAttributes]::Directory) -eq 0) {
        Write-ErrorLine ("Error: the path does not identify a folder: {0}" -f $SourcePath)
        exit 2
    }

    # Resolve the final physical path, including links in any parent component.
    # A provider-path fallback is permitted only when the native helper confirms
    # a remote filesystem and a recognized normalized-name query limitation.
    # Local access failures and unrelated path errors remain fatal.
    $physicalSourcePath = [MarkdownTreeTools.MarkitdownRecursiveNativeV6]::GetPhysicalDirectoryPath($sourcePathForIo)
    if ([string]::IsNullOrEmpty($physicalSourcePath)) {
        $remotePathErrorCode = [MarkdownTreeTools.MarkitdownRecursiveNativeV6]::LastPhysicalPathError
        $remotePathError = New-Object -TypeName System.ComponentModel.Win32Exception -ArgumentList $remotePathErrorCode
        $physicalSourcePath = $sourcePathForIo
        $script:SourcePathResolutionFallback = $true
        Write-ErrorLine ("Warning: the remote filesystem could not provide a normalized physical path for '{0}'. Continuing with its absolute path. Symbolic links in parent components may not be canonicalized. Details: {1}" -f $SourcePath, $remotePathError.Message)
    }

    $physicalVolumeRoot = [System.IO.Path]::GetPathRoot($physicalSourcePath)
    if (-not [string]::IsNullOrEmpty($physicalVolumeRoot) -and
        -not $physicalSourcePath.Equals($physicalVolumeRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        $script:SourceDir = $physicalSourcePath.TrimEnd(
            [System.IO.Path]::DirectorySeparatorChar,
            [System.IO.Path]::AltDirectorySeparatorChar
        )
    }
    else {
        $script:SourceDir = $physicalVolumeRoot
    }
}
catch {
    Write-ErrorLine ("Error: could not access or resolve the physical source folder '{0}': {1}" -f $SourcePath, $_.Exception.Message)
    exit 2
}

$volumeRoot = [System.IO.Path]::GetPathRoot($script:SourceDir)
if ($script:SourceDir.Equals($volumeRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
    $script:SourceName = 'root'
}
else {
    $trimmedSource = $script:SourceDir.TrimEnd(
        [System.IO.Path]::DirectorySeparatorChar,
        [System.IO.Path]::AltDirectorySeparatorChar
    )
    $script:SourceName = [System.IO.Path]::GetFileName($trimmedSource)
}

if ([string]::IsNullOrEmpty($script:SourceName)) {
    $script:SourceName = 'root'
}

$script:OutputRoot = [System.IO.Path]::Combine(
    $script:SourceDir,
    ($script:SourceName + ' Markdown')
)

# MarkItDown is installed separately in Windows. Its executable must be
# available in PATH for the PowerShell session that launches this script.
$markitdownCommand = Get-Command -Name 'markitdown' -CommandType Application -ErrorAction SilentlyContinue |
    Select-Object -First 1

if ($null -eq $markitdownCommand) {
    Write-ErrorLine "Error: 'markitdown' was not found in PATH for this PowerShell session."
    exit 2
}

$script:MarkItDownPath = $markitdownCommand.Definition

# The output root must be a real directory, never a file, symbolic link, or
# junction. Create it exclusively so a concurrent reparse-point substitution
# cannot be silently followed by Directory.CreateDirectory().
try {
    $outputItem = Get-ExistingPathItem -LiteralPath $script:OutputRoot

    if ($null -eq $outputItem) {
        $createdOutputRoot = [MarkdownTreeTools.MarkitdownRecursiveNativeV6]::CreateDirectoryW(
            $script:OutputRoot,
            [IntPtr]::Zero
        )

        if (-not $createdOutputRoot) {
            $nativeError = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
            # A concurrent process may have created the directory. Accept that
            # only after the same strict validation applied to pre-existing paths.
            if ($nativeError -ne 183 -and $nativeError -ne 80) {
                $win32Exception = New-Object -TypeName System.ComponentModel.Win32Exception -ArgumentList $nativeError
                throw $win32Exception
            }
        }

        $outputItem = Get-ExistingPathItem -LiteralPath $script:OutputRoot
    }

    if ($null -eq $outputItem -or -not $outputItem.PSIsContainer) {
        throw 'The output path does not identify a directory.'
    }

    $outputAttributes = [System.IO.File]::GetAttributes($script:OutputRoot)
    if (Test-IsSymbolicLinkOrJunction -LiteralPath $script:OutputRoot -Attributes $outputAttributes) {
        throw 'The output directory is a symbolic link or junction.'
    }

    # Recheck after creation/inspection to cover a concurrent path replacement.
    $outputItem = Get-ExistingPathItem -LiteralPath $script:OutputRoot
    $outputAttributes = [System.IO.File]::GetAttributes($script:OutputRoot)
    if ($null -eq $outputItem -or -not $outputItem.PSIsContainer -or
        (Test-IsSymbolicLinkOrJunction -LiteralPath $script:OutputRoot -Attributes $outputAttributes)) {
        throw 'The output directory is not a safe real directory.'
    }
}
catch {
    Write-ErrorLine ("Error: could not create or validate a safe output folder '{0}': {1}" -f $script:OutputRoot, $_.Exception.Message)
    exit 2
}

# -----------------------------------------------------------------------------
# 5. Inventory visible source entries before writing any converted files
# -----------------------------------------------------------------------------

$manifestList = New-Object 'System.Collections.Generic.List[string]'
$traversalErrors = 0
$directoryErrors = 0
$totalFiles = 0
$converted = 0
$failed = 0
$copiedMarkdown = 0
$skippedExisting = 0
$skippedCollisions = 0
$skippedLinksJunctions = 0
$skippedSpecial = 0
$generatedDestinations = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

$directoryStack = New-Object 'System.Collections.Generic.Stack[string]'
$directoryStack.Push($script:SourceDir)

while ($directoryStack.Count -gt 0) {
    $currentSourceDirectory = $directoryStack.Pop()

    # Recheck child directories when they are popped from the stack. They may
    # have changed attributes after the first directory enumeration.
    if (-not $currentSourceDirectory.Equals($script:SourceDir, [System.StringComparison]::OrdinalIgnoreCase)) {
        try {
            $currentAttributes = [System.IO.File]::GetAttributes($currentSourceDirectory)
        }
        catch {
            Write-ErrorLine ("Warning: could not inspect source folder: {0}" -f $currentSourceDirectory)
            $traversalErrors++
            continue
        }

        if (Test-IsHiddenEntry -LiteralPath $currentSourceDirectory -Attributes $currentAttributes) {
            continue
        }

        try {
            $currentIsLinkOrJunction = Test-IsSymbolicLinkOrJunction -LiteralPath $currentSourceDirectory -Attributes $currentAttributes
        }
        catch {
            Write-ErrorLine ("Warning: could not inspect source folder link type: {0}" -f $currentSourceDirectory)
            $traversalErrors++
            continue
        }

        if ($currentIsLinkOrJunction -or
            ($currentAttributes -band [System.IO.FileAttributes]::Directory) -eq 0) {
            continue
        }
    }

    try {
        $entries = [System.IO.Directory]::GetFileSystemEntries($currentSourceDirectory)
    }
    catch {
        Write-ErrorLine ("Warning: could not fully traverse folder: {0}" -f $currentSourceDirectory)
        $traversalErrors++
        continue
    }

    foreach ($entry in $entries) {
        try {
            $entryAttributes = [System.IO.File]::GetAttributes($entry)
        }
        catch {
            Write-ErrorLine ("Warning: could not inspect source entry: {0}" -f $entry)
            $traversalErrors++
            continue
        }

        if (Test-IsHiddenEntry -LiteralPath $entry -Attributes $entryAttributes) {
            continue
        }

        try {
            if (Test-IsInsideOutputRoot -LiteralPath $entry) {
                continue
            }
        }
        catch {
            Write-ErrorLine ("Warning: could not normalize source entry: {0}" -f $entry)
            $traversalErrors++
            continue
        }

        try {
            $isLinkOrJunction = Test-IsSymbolicLinkOrJunction -LiteralPath $entry -Attributes $entryAttributes
        }
        catch {
            Write-ErrorLine ("Warning: could not inspect source entry link type: {0}" -f $entry)
            $traversalErrors++
            continue
        }

        $fullEntryPath = $entry
        $manifestList.Add($fullEntryPath)

        $isDirectory = (($entryAttributes -band [System.IO.FileAttributes]::Directory) -ne 0)

        if ($Tree -and $isDirectory -and -not $isLinkOrJunction) {
            $directoryStack.Push($fullEntryPath)
        }
    }

    # In the default mode only the source folder itself is enumerated.
    if (-not $Tree) {
        break
    }
}

[string[]]$manifest = $manifestList.ToArray()
[System.Array]::Sort($manifest, [System.StringComparer]::Ordinal)

if ($traversalErrors -gt 0) {
    Write-ErrorLine 'Warning: source traversal was incomplete; processing the entries that could be located.'
}

# -----------------------------------------------------------------------------
# 6. Main processing and guaranteed temporary cleanup
# -----------------------------------------------------------------------------

try {
    # First pass: reproduce visible real directories in recursive mode. Empty
    # directories are included. Symbolic-link and junction directories are not replicated.
    if ($Tree) {
        foreach ($entry in $manifest) {
            try {
                $attributes = [System.IO.File]::GetAttributes($entry)
            }
            catch {
                Write-ErrorLine ("Error: could not inspect directory entry: {0}" -f $entry)
                $directoryErrors++
                continue
            }

            if (Test-IsHiddenEntry -LiteralPath $entry -Attributes $attributes) {
                continue
            }

            try {
                $isLinkOrJunction = Test-IsSymbolicLinkOrJunction -LiteralPath $entry -Attributes $attributes
            }
            catch {
                Write-ErrorLine ("Error: could not inspect directory link type: {0}" -f $entry)
                $directoryErrors++
                continue
            }

            $isDirectory = (($attributes -band [System.IO.FileAttributes]::Directory) -ne 0)

            if ($isDirectory -and -not $isLinkOrJunction) {
                $destinationDirectory = Initialize-DestinationDirectory -SourceDirectory $entry
                if ($null -eq $destinationDirectory) {
                    Write-ErrorLine ("Error: could not create or validate the destination folder for: {0}" -f $entry)
                    $directoryErrors++
                }
            }
        }
    }

    # Second pass: process regular files in deterministic ordinal order.
    foreach ($sourceFile in $manifest) {
        try {
            $sourceAttributes = [System.IO.File]::GetAttributes($sourceFile)
        }
        catch {
            Write-ErrorLine ("Error: could not inspect source entry: {0}" -f $sourceFile)
            $failed++
            continue
        }

        if (Test-IsHiddenEntry -LiteralPath $sourceFile -Attributes $sourceAttributes) {
            continue
        }

        try {
            $sourceIsLinkOrJunction = Test-IsSymbolicLinkOrJunction -LiteralPath $sourceFile -Attributes $sourceAttributes
        }
        catch {
            Write-ErrorLine ("Error: could not inspect source file link type: {0}" -f $sourceFile)
            $failed++
            continue
        }

        if ($sourceIsLinkOrJunction) {
            Write-InfoLine ("Skipped (symbolic link or junction): {0}" -f $sourceFile)
            $skippedLinksJunctions++
            continue
        }

        if (($sourceAttributes -band [System.IO.FileAttributes]::Directory) -ne 0) {
            continue
        }

        if (($sourceAttributes -band [System.IO.FileAttributes]::Device) -ne 0) {
            Write-InfoLine ("Skipped (not a regular file): {0}" -f $sourceFile)
            $skippedSpecial++
            continue
        }

        try {
            $sourceIsSpecialReparseEntry = Test-IsSpecialReparseEntry -LiteralPath $sourceFile -Attributes $sourceAttributes
        }
        catch {
            Write-ErrorLine ("Error: could not inspect source file type: {0}" -f $sourceFile)
            $failed++
            continue
        }

        if ($sourceIsSpecialReparseEntry) {
            Write-InfoLine ("Skipped (special filesystem entry): {0}" -f $sourceFile)
            $skippedSpecial++
            continue
        }

        $totalFiles++

        $sourceFileName = [System.IO.Path]::GetFileName($sourceFile)
        $isMarkdown = $sourceFileName.EndsWith('.md', [System.StringComparison]::OrdinalIgnoreCase)
        $stem = [System.IO.Path]::GetFileNameWithoutExtension($sourceFileName)
        if ([string]::IsNullOrEmpty($stem)) {
            $stem = $sourceFileName
        }

        if (-not (Test-IsRegularFileReadable -LiteralPath $sourceFile)) {
            Write-ErrorLine ("Error: no read permission: {0}" -f $sourceFile)
            $failed++
            continue
        }

        $sourceParent = [System.IO.Path]::GetDirectoryName($sourceFile)
        $destinationDirectory = Initialize-DestinationDirectory -SourceDirectory $sourceParent
        if ($null -eq $destinationDirectory) {
            Write-ErrorLine ("Error: could not prepare the destination folder for: {0}" -f $sourceFile)
            $failed++
            continue
        }

        $destinationFile = [System.IO.Path]::Combine($destinationDirectory, ($stem + '.md'))

        try {
            $existingDestination = Get-ExistingPathItem -LiteralPath $destinationFile
        }
        catch {
            Write-ErrorLine ("Error: could not inspect the destination path: {0}" -f $destinationFile)
            $failed++
            continue
        }

        if ($null -ne $existingDestination) {
            if ($generatedDestinations.Contains($destinationFile)) {
                Write-InfoLine ("Skipped (name collision): {0} -> {1}" -f $sourceFile, $destinationFile)
                $skippedCollisions++
            }
            else {
                Write-InfoLine ("Skipped (destination already exists): {0}" -f $destinationFile)
                $skippedExisting++
            }
            continue
        }

        $newTemporaryDirectory = New-TemporaryDirectory -ParentDirectory $destinationDirectory
        if ([string]::IsNullOrEmpty($newTemporaryDirectory)) {
            $script:CurrentTempDir = $null
            if ([string]::IsNullOrEmpty($script:LastTempDirectoryError)) {
                Write-ErrorLine ("Error: could not create a temporary directory in: {0}" -f $destinationDirectory)
            }
            else {
                Write-ErrorLine ("Error: could not create a temporary directory in '{0}': {1}" -f $destinationDirectory, $script:LastTempDirectoryError)
            }
            $failed++
            continue
        }

        $script:CurrentTempDir = $newTemporaryDirectory
        $script:CurrentTempFile = [System.IO.Path]::Combine($script:CurrentTempDir, 'output.md')

        if ($isMarkdown) {
            Write-InfoLine ("Copying existing Markdown: {0}" -f $sourceFile)
            try {
                [System.IO.File]::Copy($sourceFile, $script:CurrentTempFile, $false)
            }
            catch {
                Write-ErrorLine ("Error: could not copy the existing Markdown file '{0}': {1}" -f $sourceFile, $_.Exception.Message)
                Remove-CurrentTemporaryDirectory
                $failed++
                continue
            }
        }
        else {
            Write-InfoLine ("Converting: {0}" -f $sourceFile)
            $conversionExitCode = 1
            $conversionException = $null
            $previousErrorActionPreference = $ErrorActionPreference

            # PowerShell 7.3+ can turn native stderr output into PowerShell errors.
            # Temporarily disable that behavior so the process exit code remains
            # the authoritative conversion result in both supported PowerShells.
            $nativePreferenceVariable = Get-Variable -Name 'PSNativeCommandUseErrorActionPreference' -ErrorAction SilentlyContinue
            $hadNativePreference = ($null -ne $nativePreferenceVariable)
            if ($hadNativePreference) {
                $previousNativePreference = $nativePreferenceVariable.Value
                $PSNativeCommandUseErrorActionPreference = $false
            }

            $ErrorActionPreference = 'Continue'
            try {
                & $script:MarkItDownPath $sourceFile -o $script:CurrentTempFile
                $conversionExitCode = $LASTEXITCODE

                # Windows may deliver console Ctrl+C to the native child process
                # as STATUS_CONTROL_C_EXIT (0xC000013A / signed Int32 -1073741510).
                # Exit from inside this try block so the surrounding finally cleans
                # the temporary directory before the script returns.
                if ($conversionExitCode -eq -1073741510) {
                    Write-ErrorLine 'Process interrupted by Ctrl+C.'
                    exit 130
                }
            }
            catch [System.Management.Automation.PipelineStoppedException] {
                throw
            }
            catch {
                $conversionException = $_.Exception.Message
                $conversionExitCode = 1
            }
            finally {
                $ErrorActionPreference = $previousErrorActionPreference
                if ($hadNativePreference) {
                    $PSNativeCommandUseErrorActionPreference = $previousNativePreference
                }
            }

            if ($conversionExitCode -ne 0) {
                if ([string]::IsNullOrEmpty($conversionException)) {
                    Write-ErrorLine ("Error: MarkItDown could not convert: {0} (exit code {1})" -f $sourceFile, $conversionExitCode)
                }
                else {
                    Write-ErrorLine ("Error: MarkItDown could not convert: {0} ({1})" -f $sourceFile, $conversionException)
                }
                Remove-CurrentTemporaryDirectory
                $failed++
                continue
            }
        }

        # A valid output must be a regular file, not a directory or reparse point.
        # A zero-byte file is accepted because some documents contain no text.
        $validOutput = $false
        try {
            if ([System.IO.File]::Exists($script:CurrentTempFile)) {
                $temporaryAttributes = [System.IO.File]::GetAttributes($script:CurrentTempFile)
                $validOutput = (($temporaryAttributes -band [System.IO.FileAttributes]::Directory) -eq 0 -and
                    ($temporaryAttributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0)
            }
        }
        catch {
            $validOutput = $false
        }

        if (-not $validOutput) {
            Write-ErrorLine ("Error: MarkItDown did not produce a valid output file for: {0}" -f $sourceFile)
            Remove-CurrentTemporaryDirectory
            $failed++
            continue
        }

        # Revalidate the destination parent immediately before publication.
        # File.Move on the same volume does not overwrite an existing destination.
        $validatedDestinationDirectory = Initialize-DestinationDirectory -SourceDirectory $sourceParent
        if ($null -eq $validatedDestinationDirectory -or
            -not $validatedDestinationDirectory.Equals($destinationDirectory, [System.StringComparison]::OrdinalIgnoreCase)) {
            Write-ErrorLine ("Error: destination folder changed or became unsafe: {0}" -f $destinationDirectory)
            Remove-CurrentTemporaryDirectory
            $failed++
            continue
        }

        try {
            [System.IO.File]::Move($script:CurrentTempFile, $destinationFile)

            [void]$generatedDestinations.Add($destinationFile)
            if ($isMarkdown) {
                $copiedMarkdown++
            }
            else {
                $converted++
            }

            # The output file has moved; remove the now-empty temporary directory.
            Remove-CurrentTemporaryDirectory
        }
        catch {
            $destinationNowExists = $false
            try {
                $destinationNowExists = ($null -ne (Get-ExistingPathItem -LiteralPath $destinationFile))
            }
            catch {
                $destinationNowExists = $false
            }

            if ($destinationNowExists) {
                Write-InfoLine ("Skipped (destination appeared during conversion): {0}" -f $destinationFile)
                $skippedExisting++
            }
            else {
                Write-ErrorLine ("Error: could not save the result '{0}': {1}" -f $destinationFile, $_.Exception.Message)
                $failed++
            }

            Remove-CurrentTemporaryDirectory
        }
    }
}
finally {
    # Remove the active temporary directory, then retry earlier cleanup failures.
    if (-not [string]::IsNullOrEmpty($script:CurrentTempDir)) {
        Remove-CurrentTemporaryDirectory
    }

    foreach ($orphanDirectory in $script:OrphanTempDirs) {
        [void](Remove-TemporaryDirectory -DirectoryPath $orphanDirectory -Retry)
    }
}

# -----------------------------------------------------------------------------
# 7. Final summary and exit code
# -----------------------------------------------------------------------------

Write-InfoLine ''
Write-InfoLine '================ MarkItDown Summary ================'
Write-InfoLine ("Source:                        {0}" -f $script:SourceDir)
if ($script:SourcePathResolutionFallback) {
    Write-InfoLine 'Source path resolution:        Resolved provider path (physical query unavailable)'
}
else {
    Write-InfoLine 'Source path resolution:        Physical filesystem path'
}
if ($Tree) {
    Write-InfoLine 'Mode:                          Tree (-Tree)'
}
else {
    Write-InfoLine 'Mode:                          Current folder only'
}
Write-InfoLine ("Destination:                   {0}" -f $script:OutputRoot)
Write-InfoLine ("Regular files found:           {0}" -f $totalFiles)
Write-InfoLine ("Successfully converted:        {0}" -f $converted)
Write-InfoLine ("Failed conversions:            {0}" -f $failed)
Write-InfoLine ("Existing Markdown copied:      {0}" -f $copiedMarkdown)
Write-InfoLine ("Skipped (destination exists):  {0}" -f $skippedExisting)
Write-InfoLine ("Skipped (name collision):      {0}" -f $skippedCollisions)
Write-InfoLine ("Skipped symbolic links/junctions: {0}" -f $skippedLinksJunctions)
Write-InfoLine ("Skipped special files:         {0}" -f $skippedSpecial)
Write-InfoLine ("Folder creation errors:        {0}" -f $directoryErrors)
Write-InfoLine ("Traversal errors:              {0}" -f $traversalErrors)
Write-InfoLine ("Temporary cleanup errors:      {0}" -f $script:TempCleanupErrors)
Write-InfoLine '====================================================='

if ($failed -gt 0 -or $directoryErrors -gt 0 -or $traversalErrors -gt 0 -or $script:TempCleanupErrors -gt 0) {
    Write-ErrorLine 'Process finished with errors. Review the messages above.'
    exit 1
}

Write-InfoLine 'Process finished successfully.'
exit 0
