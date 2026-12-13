BeforeAll {
    $scriptPath = 'C:\Users\LIONNY\Scripts\MarkdownMerger.ps1'

    if (-not (Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
        throw "MarkdownMerger.ps1 was not found: $scriptPath"
    }

    $tokens = $null
    $parseErrors = $null

    $ast = [System.Management.Automation.Language.Parser]::ParseFile(
        $scriptPath,
        [ref]$tokens,
        [ref]$parseErrors
    )

    if ($parseErrors.Count -gt 0) {
        throw 'MarkdownMerger.ps1 contains syntax errors.'
    }

    $requiredFunctions = @(
        'Get-PathAttributes',
        'Test-IsReparsePoint',
        'Test-PathEntryExists',
        'Remove-TemporaryWorkspace'
    )

    foreach ($functionName in $requiredFunctions) {
        $functionAst = @(
            $ast.FindAll(
                {
                    param($node)

                    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
                    $node.Name -eq $functionName
                },
                $true
            )
        )

        if ($functionAst.Count -ne 1) {
            throw "Expected exactly one $functionName definition. Found: $($functionAst.Count)"
        }

        Invoke-Expression $functionAst[0].Extent.Text
    }
}

Describe 'Remove-TemporaryWorkspace' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.RemoveWorkspace." + [guid]::NewGuid().ToString('N'))

        $script:WorkDirectory = Join-Path $script:TestRoot 'workspace'
        $script:OwnedWorkspaceFiles = New-Object 'System.Collections.Generic.HashSet[string]'

        [System.IO.Directory]::CreateDirectory($script:WorkDirectory) | Out-Null
    }

    AfterEach {
        if ($script:TestRoot -and [System.IO.Directory]::Exists($script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'returns true when no workspace is initialized' {
        $script:WorkDirectory = ''

        Remove-TemporaryWorkspace | Should -BeTrue
    }

    It 'clears workspace state when the workspace directory has disappeared' {
        $missingFile = Join-Path $script:WorkDirectory 'missing.tmp'
        $null = $script:OwnedWorkspaceFiles.Add($missingFile)

        [System.IO.Directory]::Delete($script:WorkDirectory, $false)

        Remove-TemporaryWorkspace | Should -BeTrue

        $script:WorkDirectory | Should -Be ''
        $script:OwnedWorkspaceFiles.Count | Should -Be 0
    }

    It 'removes an empty workspace directory' {
        Remove-TemporaryWorkspace | Should -BeTrue

        [System.IO.Directory]::Exists($script:WorkDirectory) |
            Should -BeFalse

        $script:WorkDirectory | Should -Be ''
    }

    It 'deletes an owned temporary file and its workspace' {
        $ownedFile = Join-Path $script:WorkDirectory 'owned.tmp'
        [System.IO.File]::WriteAllText($ownedFile, 'owned content')
        $null = $script:OwnedWorkspaceFiles.Add($ownedFile)

        Remove-TemporaryWorkspace | Should -BeTrue

        [System.IO.File]::Exists($ownedFile) | Should -BeFalse
        [System.IO.Directory]::Exists($script:WorkDirectory) | Should -BeFalse
        $script:WorkDirectory | Should -Be ''
        $script:OwnedWorkspaceFiles.Count | Should -Be 0
    }

    It 'deletes every registered owned file before removing the workspace' {
        $firstFile = Join-Path $script:WorkDirectory 'first.tmp'
        $secondFile = Join-Path $script:WorkDirectory 'second.tmp'

        [System.IO.File]::WriteAllText($firstFile, 'first')
        [System.IO.File]::WriteAllText($secondFile, 'second')

        $null = $script:OwnedWorkspaceFiles.Add($firstFile)
        $null = $script:OwnedWorkspaceFiles.Add($secondFile)

        Remove-TemporaryWorkspace | Should -BeTrue

        [System.IO.Directory]::Exists($script:WorkDirectory) | Should -BeFalse
        [System.IO.File]::Exists($firstFile) | Should -BeFalse
        [System.IO.File]::Exists($secondFile) | Should -BeFalse
        $script:OwnedWorkspaceFiles.Count | Should -Be 0
    }

    It 'forgets an owned file that has already disappeared' {
        $missingFile = Join-Path $script:WorkDirectory 'already-missing.tmp'
        $null = $script:OwnedWorkspaceFiles.Add($missingFile)

        Remove-TemporaryWorkspace | Should -BeTrue

        [System.IO.Directory]::Exists($script:WorkDirectory) | Should -BeFalse
        $script:OwnedWorkspaceFiles.Count | Should -Be 0
        $script:WorkDirectory | Should -Be ''
    }

    It 'does not delete an unowned file in the workspace' {
        $ownedFile = Join-Path $script:WorkDirectory 'owned.tmp'
        $unownedFile = Join-Path $script:WorkDirectory 'unowned.tmp'

        [System.IO.File]::WriteAllText($ownedFile, 'owned')
        [System.IO.File]::WriteAllText($unownedFile, 'must be preserved')
        $null = $script:OwnedWorkspaceFiles.Add($ownedFile)

        Remove-TemporaryWorkspace | Should -BeFalse

        [System.IO.File]::Exists($ownedFile) | Should -BeFalse
        [System.IO.File]::Exists($unownedFile) | Should -BeTrue
        [System.IO.Directory]::Exists($script:WorkDirectory) | Should -BeTrue
        [System.IO.File]::ReadAllText($unownedFile) | Should -Be 'must be preserved'
        $script:WorkDirectory | Should -Be (Join-Path $script:TestRoot 'workspace')
        $script:OwnedWorkspaceFiles.Count | Should -Be 0
    }

    It 'does not recursively delete an unexpected subdirectory' {
        $ownedFile = Join-Path $script:WorkDirectory 'owned.tmp'
        $unexpectedDirectory = Join-Path $script:WorkDirectory 'unexpected'
        $unexpectedFile = Join-Path $unexpectedDirectory 'keep.tmp'

        [System.IO.File]::WriteAllText($ownedFile, 'owned')
        [System.IO.Directory]::CreateDirectory($unexpectedDirectory) | Out-Null
        [System.IO.File]::WriteAllText($unexpectedFile, 'preserve this')

        $null = $script:OwnedWorkspaceFiles.Add($ownedFile)

        Remove-TemporaryWorkspace | Should -BeFalse

        [System.IO.File]::Exists($ownedFile) | Should -BeFalse
        [System.IO.Directory]::Exists($unexpectedDirectory) | Should -BeTrue
        [System.IO.File]::Exists($unexpectedFile) | Should -BeTrue
        [System.IO.File]::ReadAllText($unexpectedFile) | Should -Be 'preserve this'
        [System.IO.Directory]::Exists($script:WorkDirectory) | Should -BeTrue
    }

    It 'refuses to remove a workspace path that is a file' {
        $workspaceFile = Join-Path $script:TestRoot 'workspace-file'
        [System.IO.File]::WriteAllText($workspaceFile, 'preserve')
        $script:WorkDirectory = $workspaceFile

        Remove-TemporaryWorkspace | Should -BeFalse

        [System.IO.File]::Exists($workspaceFile) | Should -BeTrue
        $script:WorkDirectory | Should -Be $workspaceFile
    }

    It 'refuses to remove a workspace marked as a reparse point' {
        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $script:WorkDirectory) {
                return [System.IO.FileAttributes](
                    [int][System.IO.FileAttributes]::Directory -bor
                    [int][System.IO.FileAttributes]::ReparsePoint
                )
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        Remove-TemporaryWorkspace | Should -BeFalse

        [System.IO.Directory]::Exists($script:WorkDirectory) | Should -BeTrue
        $script:WorkDirectory | Should -Not -Be ''
    }

    It 'refuses to delete an owned path that has become a directory' {
        $ownedDirectory = Join-Path $script:WorkDirectory 'owned.tmp'
        [System.IO.Directory]::CreateDirectory($ownedDirectory) | Out-Null
        $null = $script:OwnedWorkspaceFiles.Add($ownedDirectory)

        Remove-TemporaryWorkspace | Should -BeFalse

        [System.IO.Directory]::Exists($ownedDirectory) | Should -BeTrue
        [System.IO.Directory]::Exists($script:WorkDirectory) | Should -BeTrue
        $script:OwnedWorkspaceFiles.Contains($ownedDirectory) | Should -BeTrue
    }

    It 'refuses to delete an owned entry marked as a device' {
        $ownedFile = Join-Path $script:WorkDirectory 'owned.tmp'
        [System.IO.File]::WriteAllText($ownedFile, 'preserve')
        $null = $script:OwnedWorkspaceFiles.Add($ownedFile)

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $ownedFile) {
                return [System.IO.FileAttributes]::Device
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        Remove-TemporaryWorkspace | Should -BeFalse

        [System.IO.File]::Exists($ownedFile) | Should -BeTrue
        [System.IO.File]::ReadAllText($ownedFile) | Should -Be 'preserve'
        $script:OwnedWorkspaceFiles.Contains($ownedFile) | Should -BeTrue
    }

    It 'refuses to delete an owned entry marked as a reparse point' {
        $ownedFile = Join-Path $script:WorkDirectory 'owned.tmp'
        [System.IO.File]::WriteAllText($ownedFile, 'preserve')
        $null = $script:OwnedWorkspaceFiles.Add($ownedFile)

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $ownedFile) {
                return [System.IO.FileAttributes]::ReparsePoint
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        Remove-TemporaryWorkspace | Should -BeFalse

        [System.IO.File]::Exists($ownedFile) | Should -BeTrue
        [System.IO.File]::ReadAllText($ownedFile) | Should -Be 'preserve'
        $script:OwnedWorkspaceFiles.Contains($ownedFile) | Should -BeTrue
    }

    It 'returns false when the workspace attributes cannot be read' {
        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $script:WorkDirectory) {
                throw [System.UnauthorizedAccessException]::new(
                    'Workspace access denied.'
                )
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        Remove-TemporaryWorkspace | Should -BeFalse

        [System.IO.Directory]::Exists($script:WorkDirectory) | Should -BeTrue
        $script:WorkDirectory | Should -Not -Be ''
    }

    It 'returns false when an owned file cannot be inspected' {
        $ownedFile = Join-Path $script:WorkDirectory 'owned.tmp'
        [System.IO.File]::WriteAllText($ownedFile, 'preserve')
        $null = $script:OwnedWorkspaceFiles.Add($ownedFile)

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $ownedFile) {
                throw [System.UnauthorizedAccessException]::new(
                    'Owned file access denied.'
                )
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        Remove-TemporaryWorkspace | Should -BeFalse

        [System.IO.File]::Exists($ownedFile) | Should -BeTrue
        $script:OwnedWorkspaceFiles.Contains($ownedFile) | Should -BeTrue
        [System.IO.Directory]::Exists($script:WorkDirectory) | Should -BeTrue
    }
}
