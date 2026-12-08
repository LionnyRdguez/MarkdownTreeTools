Describe 'MarkitdownRecursive - Processing integration tests' {

    BeforeAll {
        $script:ScriptPath = (
            Resolve-Path -LiteralPath (
                Join-Path $PSScriptRoot '..\..\MarkitdownRecursive.ps1'
            )
        ).Path

        if ($PSVersionTable.PSEdition -eq 'Core') {
            $engineName = 'pwsh.exe'
        }
        else {
            $engineName = 'powershell.exe'
        }

        $script:PowerShellExecutable = Join-Path $PSHOME $engineName

        if (-not (Test-Path -LiteralPath $script:PowerShellExecutable)) {
            throw "PowerShell executable not found: $script:PowerShellExecutable"
        }

        # Require the real MarkItDown installation.
        $markitdownCommand = Get-Command markitdown -CommandType Application -ErrorAction Stop
        $script:MarkItDownPath = $markitdownCommand.Source

        $script:WorkspaceRoot = Join-Path (
            [System.IO.Path]::GetTempPath()
        ) (
            'MarkitdownRecursive.Integration.' +
            [guid]::NewGuid().ToString('N')
        )

        New-Item -ItemType Directory -Path $script:WorkspaceRoot -Force |
            Out-Null

        function New-TestFile {
            param(
                [Parameter(Mandatory = $true)]
                [string]$RelativePath,

                [Parameter(Mandatory = $true)]
                [AllowEmptyString()]
                [string]$Content
            )

            $filePath = Join-Path $script:SourcePath $RelativePath
            $parentPath = Split-Path -Path $filePath -Parent

            if (-not (Test-Path -LiteralPath $parentPath -PathType Container)) {
                New-Item -ItemType Directory -Path $parentPath -Force |
                    Out-Null
            }

            [System.IO.File]::WriteAllText(
                $filePath,
                $Content,
                [System.Text.Encoding]::UTF8
            )

            return $filePath
        }

        function Get-ExpectedOutputRoot {
            $sourceItem = Get-Item -LiteralPath $script:SourcePath

            return Join-Path $sourceItem.FullName ($sourceItem.Name + ' Markdown')
        }

        function Invoke-MarkitdownScript {
            param(
                [Parameter(Mandatory = $true)]
                [string]$SourcePath,

                [switch]$Tree
            )

            $escapedScriptPath = $script:ScriptPath.Replace("'", "''")
            $escapedSourcePath = $SourcePath.Replace("'", "''")

            $treeArgument = ''
            if ($Tree) {
                $treeArgument = ' -Tree'
            }

            $command = "& '$escapedScriptPath' '$escapedSourcePath'$treeArgument"

            # Start a separate PowerShell process because the main script
            # terminates with an explicit exit code.
            $encodedCommand = [Convert]::ToBase64String(
                [System.Text.Encoding]::Unicode.GetBytes($command)
            )

            $stdoutPath = Join-Path $script:CaseRoot 'stdout.txt'
            $stderrPath = Join-Path $script:CaseRoot 'stderr.txt'

            $process = Start-Process `
                -FilePath $script:PowerShellExecutable `
                -ArgumentList @(
                    '-NoLogo',
                    '-NoProfile',
                    '-NonInteractive',
                    '-ExecutionPolicy',
                    'Bypass',
                    '-EncodedCommand',
                    $encodedCommand
                ) `
                -WorkingDirectory $script:CaseRoot `
                -RedirectStandardOutput $stdoutPath `
                -RedirectStandardError $stderrPath `
                -Wait `
                -PassThru

            $stdout = ''
            $stderr = ''

            if (Test-Path -LiteralPath $stdoutPath) {
                $stdout = [System.IO.File]::ReadAllText($stdoutPath)
            }

            if (Test-Path -LiteralPath $stderrPath) {
                $stderr = [System.IO.File]::ReadAllText($stderrPath)
            }

            return [PSCustomObject]@{
                ExitCode = $process.ExitCode
                StdOut   = $stdout
                StdErr   = $stderr
            }
        }
    }

    BeforeEach {
        $script:CaseRoot = Join-Path $script:WorkspaceRoot (
            'Case-' + [guid]::NewGuid().ToString('N')
        )

        $script:SourcePath = Join-Path $script:CaseRoot 'Source'

        New-Item -ItemType Directory -Path $script:SourcePath -Force |
            Out-Null
    }

    AfterEach {
        if (
            $script:CaseRoot -and
            (Test-Path -LiteralPath $script:CaseRoot)
        ) {
            Remove-Item -LiteralPath $script:CaseRoot -Recurse -Force
        }
    }

    AfterAll {
        if (
            $script:WorkspaceRoot -and
            (Test-Path -LiteralPath $script:WorkspaceRoot)
        ) {
            Remove-Item -LiteralPath $script:WorkspaceRoot -Recurse -Force
        }
    }

    It 'converts source-root files by default without processing nested files' {
        New-TestFile `
            -RelativePath 'root.txt' `
            -Content 'ROOT_CONVERSION_MARKER'

        New-TestFile `
            -RelativePath 'Nested\child.txt' `
            -Content 'NESTED_FILE_SHOULD_NOT_BE_CONVERTED'

        $result = Invoke-MarkitdownScript -SourcePath $script:SourcePath
        $outputRoot = Get-ExpectedOutputRoot

        $result.ExitCode | Should -Be 0 -Because (
            "Standard output:`n{0}`nStandard error:`n{1}" -f $result.StdOut, $result.StdErr
        )

        $rootOutput = Join-Path $outputRoot 'root.md'
        $nestedOutput = Join-Path $outputRoot 'Nested\child.md'

        (Test-Path -LiteralPath $rootOutput -PathType Leaf) |
            Should -BeTrue

        [System.IO.File]::ReadAllText($rootOutput) |
            Should -Match 'ROOT_CONVERSION_MARKER'

        (Test-Path -LiteralPath $nestedOutput) |
            Should -BeFalse
    }

    It 'converts nested files and replicates empty directories with -Tree' {
        New-TestFile `
            -RelativePath 'Nested\child.txt' `
            -Content 'NESTED_CONVERSION_MARKER'

        New-Item `
            -ItemType Directory `
            -Path (Join-Path $script:SourcePath 'EmptyFolder') `
            -Force |
            Out-Null

        $result = Invoke-MarkitdownScript `
            -SourcePath $script:SourcePath `
            -Tree

        $outputRoot = Get-ExpectedOutputRoot

        $result.ExitCode | Should -Be 0 -Because (
            "Standard output:`n{0}`nStandard error:`n{1}" -f $result.StdOut, $result.StdErr
        )

        $nestedOutput = Join-Path $outputRoot 'Nested Markdown\child.md'
        $emptyOutputDirectory = Join-Path $outputRoot 'EmptyFolder Markdown'

        (Test-Path -LiteralPath $nestedOutput -PathType Leaf) |
            Should -BeTrue

        [System.IO.File]::ReadAllText($nestedOutput) |
            Should -Match 'NESTED_CONVERSION_MARKER'

        (Test-Path -LiteralPath $emptyOutputDirectory -PathType Container) |
            Should -BeTrue
    }

    It 'copies existing Markdown files without changing their bytes' {
        $content = "# Existing Markdown`r`nLine two: áéíóú`r`n"
        $sourceFile = Join-Path $script:SourcePath 'existing.md'

        $originalBytes = [System.Text.UTF8Encoding]::new($false).GetBytes(
            $content
        )

        [System.IO.File]::WriteAllBytes($sourceFile, $originalBytes)

        $result = Invoke-MarkitdownScript -SourcePath $script:SourcePath
        $outputRoot = Get-ExpectedOutputRoot
        $outputFile = Join-Path $outputRoot 'existing.md'

        $result.ExitCode | Should -Be 0 -Because (
            "Standard output:`n{0}`nStandard error:`n{1}" -f $result.StdOut, $result.StdErr
        )

        (Test-Path -LiteralPath $outputFile -PathType Leaf) |
            Should -BeTrue

        $actualBytes = [System.IO.File]::ReadAllBytes($outputFile)

        [Convert]::ToBase64String($actualBytes) |
            Should -Be ([Convert]::ToBase64String($originalBytes))
    }

    It 'ignores dot-prefixed files and directories in recursive mode' {
        New-TestFile `
            -RelativePath '.hidden.txt' `
            -Content 'HIDDEN_ROOT_FILE'

        New-TestFile `
            -RelativePath '.hidden-folder\secret.txt' `
            -Content 'HIDDEN_DIRECTORY_FILE'

        $result = Invoke-MarkitdownScript `
            -SourcePath $script:SourcePath `
            -Tree

        $outputRoot = Get-ExpectedOutputRoot

        $result.ExitCode | Should -Be 0 -Because (
            "Standard output:`n{0}`nStandard error:`n{1}" -f $result.StdOut, $result.StdErr
        )

        (Test-Path -LiteralPath (Join-Path $outputRoot '.hidden.md')) |
            Should -BeFalse

        (Test-Path -LiteralPath (Join-Path $outputRoot '.hidden-folder')) |
            Should -BeFalse
    }

    It 'does not overwrite an existing destination file' {
        New-TestFile `
            -RelativePath 'existing.txt' `
            -Content 'NEW_CONVERSION_CONTENT'

        $outputRoot = Get-ExpectedOutputRoot

        New-Item -ItemType Directory -Path $outputRoot -Force |
            Out-Null

        $destinationFile = Join-Path $outputRoot 'existing.md'
        $originalContent = 'DO_NOT_OVERWRITE_THIS_FILE'

        [System.IO.File]::WriteAllText(
            $destinationFile,
            $originalContent,
            [System.Text.Encoding]::UTF8
        )

        $originalBytes = [System.IO.File]::ReadAllBytes($destinationFile)

        $result = Invoke-MarkitdownScript -SourcePath $script:SourcePath

        (Test-Path -LiteralPath $destinationFile -PathType Leaf) |
            Should -BeTrue

        $actualBytes = [System.IO.File]::ReadAllBytes($destinationFile)

        [Convert]::ToBase64String($actualBytes) |
            Should -Be ([Convert]::ToBase64String($originalBytes))
    }

    It 'counts same-name destination files as a name collision' {
        New-TestFile `
            -RelativePath 'duplicate.txt' `
            -Content 'TEXT_COLLISION_MARKER'

        New-TestFile `
            -RelativePath 'duplicate.html' `
            -Content '<!DOCTYPE html><html><body><p>HTML_COLLISION_MARKER</p></body></html>'

        $result = Invoke-MarkitdownScript -SourcePath $script:SourcePath
        $outputRoot = Get-ExpectedOutputRoot
        $destinationFile = Join-Path $outputRoot 'duplicate.md'

        $result.ExitCode | Should -Be 0 -Because (
            "Standard output:`n{0}`nStandard error:`n{1}" -f $result.StdOut, $result.StdErr
        )

        (Test-Path -LiteralPath $destinationFile -PathType Leaf) |
            Should -BeTrue

        $markdownFiles = @(
            Get-ChildItem -LiteralPath $outputRoot -Filter '*.md' -File
        )

        $markdownFiles.Count | Should -Be 1
        $markdownFiles[0].Name | Should -Be 'duplicate.md'

        $convertedContent = [System.IO.File]::ReadAllText($destinationFile)

        $convertedContent |
            Should -Match 'TEXT_COLLISION_MARKER|HTML\\?_COLLISION\\?_MARKER'

        $result.StdOut |
            Should -Match 'Successfully converted:\s+1'

        $result.StdOut |
            Should -Match 'Skipped \(name collision\):\s+1'
    }


    It 'treats case-only destination name differences as a collision' {
        New-TestFile `
            -RelativePath 'Report.txt' `
            -Content 'UPPER_CASE_COLLISION_MARKER'

        New-TestFile `
            -RelativePath 'report.html' `
            -Content '<html><body>LOWER_CASE_COLLISION_MARKER</body></html>'

        $result = Invoke-MarkitdownScript -SourcePath $script:SourcePath
        $outputRoot = Get-ExpectedOutputRoot
        $markdownFiles = @(
            Get-ChildItem -LiteralPath $outputRoot -Filter '*.md' -File
        )

        $result.ExitCode | Should -Be 0

        $markdownFiles.Count | Should -Be 1

        ($markdownFiles[0].BaseName -ieq 'report') |
            Should -BeTrue

        $result.StdOut |
            Should -Match 'Successfully converted:\s+1'

        $result.StdOut |
            Should -Match 'Skipped \(name collision\):\s+1'
    }


    It 'does not traverse directory junctions in recursive mode' {
        $targetPath = Join-Path $script:CaseRoot 'ExternalTarget'
        $junctionPath = Join-Path $script:SourcePath 'LinkedFolder'

        New-Item -ItemType Directory -Path $targetPath -Force |
            Out-Null

        $externalFile = Join-Path $targetPath 'external.txt'
        $externalContent = 'EXTERNAL_JUNCTION_TARGET_MARKER'

        [System.IO.File]::WriteAllText(
            $externalFile,
            $externalContent,
            [System.Text.Encoding]::UTF8
        )

        $mklinkOutput = & $env:ComSpec /d /c (
            "mklink /J `"$junctionPath`" `"$targetPath`""
        ) 2>&1

        $mklinkExitCode = $LASTEXITCODE

        if ($mklinkExitCode -ne 0) {
            throw "Could not create the test junction. Output: $($mklinkOutput -join ' ')"
        }

        $junctionAttributes = [System.IO.File]::GetAttributes($junctionPath)

        if (($junctionAttributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0) {
            throw 'The created directory entry is not a reparse point.'
        }

        try {
            $result = Invoke-MarkitdownScript `
                -SourcePath $script:SourcePath `
                -Tree
        }
        finally {
            # Remove the junction itself without deleting its target.
            if ([System.IO.Directory]::Exists($junctionPath)) {
                [System.IO.Directory]::Delete($junctionPath, $false)
            }
        }

        $outputRoot = Get-ExpectedOutputRoot
        $linkedOutputDirectory = Join-Path $outputRoot 'LinkedFolder Markdown'

        $result.ExitCode | Should -Be 0 -Because (
            "Standard output:`n{0}`nStandard error:`n{1}" -f $result.StdOut, $result.StdErr
        )

        $result.StdOut |
            Should -Match 'Skipped symbolic links/junctions:\s+1'

        (Test-Path -LiteralPath $linkedOutputDirectory) |
            Should -BeFalse

        (Test-Path -LiteralPath $externalFile -PathType Leaf) |
            Should -BeTrue

        [System.IO.File]::ReadAllText($externalFile) |
            Should -Be $externalContent
    }


    It 'ignores entries with the Windows Hidden attribute' {
        $hiddenFile = New-TestFile `
            -RelativePath 'hidden-file.txt' `
            -Content 'HIDDEN_FILE_MARKER'

        $hiddenNestedFile = New-TestFile `
            -RelativePath 'HiddenFolder\inside-hidden.txt' `
            -Content 'HIDDEN_DIRECTORY_CONTENT_MARKER'

        $hiddenDirectory = Join-Path $script:SourcePath 'HiddenFolder'

        New-TestFile `
            -RelativePath 'visible.txt' `
            -Content 'VISIBLE_FILE_MARKER' |
            Out-Null

        # Hide the file and directory using their actual Windows attributes.
        [System.IO.File]::SetAttributes(
            $hiddenFile,
            ([System.IO.File]::GetAttributes($hiddenFile) -bor
                [System.IO.FileAttributes]::Hidden)
        )

        [System.IO.File]::SetAttributes(
            $hiddenDirectory,
            ([System.IO.File]::GetAttributes($hiddenDirectory) -bor
                [System.IO.FileAttributes]::Hidden)
        )

        $result = Invoke-MarkitdownScript `
            -SourcePath $script:SourcePath `
            -Tree

        $outputRoot = Get-ExpectedOutputRoot

        $visibleOutput = Join-Path $outputRoot 'visible.md'
        $hiddenFileOutput = Join-Path $outputRoot 'hidden-file.md'
        $hiddenDirectoryOutput = Join-Path $outputRoot 'HiddenFolder Markdown'

        $result.ExitCode | Should -Be 0 -Because (
            "Standard output:`n{0}`nStandard error:`n{1}" -f $result.StdOut, $result.StdErr
        )

        (Test-Path -LiteralPath $visibleOutput -PathType Leaf) |
            Should -BeTrue

        (Test-Path -LiteralPath $hiddenFileOutput) |
            Should -BeFalse

        (Test-Path -LiteralPath $hiddenDirectoryOutput) |
            Should -BeFalse

        $result.StdOut |
            Should -Match 'Regular files found:\s+1'

        $result.StdOut |
            Should -Match 'Successfully converted:\s+1'
    }


    It 'handles conversion failures and cleans temporary directories' {
        # The unsupported file sorts before the valid file.
        $unsupportedFile = Join-Path $script:SourcePath 'a-unsupported.xyz'

        [System.IO.File]::WriteAllBytes(
            $unsupportedFile,
            [byte[]](0, 1, 2, 3, 255, 0, 65, 66, 67)
        )

        New-TestFile `
            -RelativePath 'z-valid.txt' `
            -Content 'VALID_FILE_AFTER_CONVERSION_FAILURE'

        $result = Invoke-MarkitdownScript `
            -SourcePath $script:SourcePath

        $outputRoot = Get-ExpectedOutputRoot

        $unsupportedOutput = Join-Path $outputRoot 'a-unsupported.md'
        $validOutput = Join-Path $outputRoot 'z-valid.md'

        $result.ExitCode | Should -Be 1 -Because (
            "Standard output:`n{0}`nStandard error:`n{1}" -f $result.StdOut, $result.StdErr
        )

        $result.StdOut |
            Should -Match 'Regular files found:\s+2'

        $result.StdOut |
            Should -Match 'Successfully converted:\s+1'

        $result.StdOut |
            Should -Match 'Failed conversions:\s+1'

        $result.StdOut |
            Should -Match 'Temporary cleanup errors:\s+0'

        (Test-Path -LiteralPath $unsupportedOutput) |
            Should -BeFalse

        (Test-Path -LiteralPath $validOutput -PathType Leaf) |
            Should -BeTrue

        [System.IO.File]::ReadAllText($validOutput) |
            Should -Match 'VALID_FILE_AFTER_CONVERSION_FAILURE'

        # No temporary directories should remain in the destination.
        $remainingDirectories = @(
            Get-ChildItem -LiteralPath $outputRoot -Directory -Force
        )

        $remainingDirectories.Count | Should -Be 0

        $remainingFiles = @(
            Get-ChildItem -LiteralPath $outputRoot -File -Force
        )

        $remainingFiles.Count | Should -Be 1
        $remainingFiles[0].Name | Should -Be 'z-valid.md'
    }

}
