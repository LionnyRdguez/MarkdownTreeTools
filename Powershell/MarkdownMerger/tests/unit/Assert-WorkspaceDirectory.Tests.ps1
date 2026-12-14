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
        'Stop-Merger',
        'Get-PathAttributes',
        'Test-IsReparsePoint',
        'Assert-WorkspaceDirectory',
        'Assert-OwnedWorkspaceFile'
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

    function Get-CapturedException {
        param([scriptblock]$Action)

        try {
            & $Action
        }
        catch {
            return $_.Exception
        }

        return $null
    }

    $script:TestRoot = Join-Path `
        ([System.IO.Path]::GetTempPath()) `
        ("MarkdownMerger.WorkspaceAssertions." + [guid]::NewGuid().ToString('N'))

    $script:WorkspaceDirectory = Join-Path $script:TestRoot 'workspace'
    $script:OtherDirectory = Join-Path $script:TestRoot 'other'
    $script:WorkspaceFile = Join-Path $script:WorkspaceDirectory 'owned.tmp'
    $script:UnownedFile = Join-Path $script:WorkspaceDirectory 'unowned.tmp'
    $script:MissingOwnedFile = Join-Path $script:WorkspaceDirectory 'missing.tmp'
    $script:DirectoryEntry = Join-Path $script:WorkspaceDirectory 'directory-entry'
    $script:NestedDirectory = Join-Path $script:WorkspaceDirectory 'nested'
    $script:NestedFile = Join-Path $script:NestedDirectory 'nested.tmp'
    $script:OutsideFile = Join-Path $script:OtherDirectory 'outside.tmp'

    [System.IO.Directory]::CreateDirectory($script:WorkspaceDirectory) | Out-Null
    [System.IO.Directory]::CreateDirectory($script:OtherDirectory) | Out-Null
    [System.IO.Directory]::CreateDirectory($script:DirectoryEntry) | Out-Null
    [System.IO.Directory]::CreateDirectory($script:NestedDirectory) | Out-Null

    [System.IO.File]::WriteAllText($script:WorkspaceFile, 'owned')
    [System.IO.File]::WriteAllText($script:UnownedFile, 'unowned')
    [System.IO.File]::WriteAllText($script:NestedFile, 'nested')
    [System.IO.File]::WriteAllText($script:OutsideFile, 'outside')
}

AfterAll {
    if ($script:TestRoot -and [System.IO.Directory]::Exists($script:TestRoot)) {
        Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
    }
}

Describe 'Assert-WorkspaceDirectory' {
    BeforeEach {
        $script:WorkDirectory = $script:WorkspaceDirectory
        $script:OwnedWorkspaceFiles = New-Object 'System.Collections.Generic.HashSet[string]'
        $script:RequestedExitCode = $null
    }

    It 'accepts an existing regular workspace directory' {
        Assert-WorkspaceDirectory

        $script:RequestedExitCode | Should -BeNullOrEmpty
    }

    It 'rejects an uninitialized workspace' {
        $script:WorkDirectory = ''

        $exception = Get-CapturedException {
            Assert-WorkspaceDirectory
        }

        $exception.Message | Should -Be 'the temporary workspace is not initialized.'
        $script:RequestedExitCode | Should -Be 2
    }

    It 'rejects a workspace that cannot be accessed' {
        Mock -CommandName Get-PathAttributes -MockWith {
            throw [System.UnauthorizedAccessException]::new(
                'Access denied to workspace.'
            )
        }

        $exception = Get-CapturedException {
            Assert-WorkspaceDirectory
        }

        $exception.Message | Should -Be 'the temporary workspace is unavailable: Access denied to workspace.'
        $script:RequestedExitCode | Should -Be 2
    }

    It 'rejects a workspace path that is a regular file' {
        $script:WorkDirectory = $script:WorkspaceFile

        $exception = Get-CapturedException {
            Assert-WorkspaceDirectory
        }

        $exception.Message | Should -Be 'the temporary workspace is no longer a regular directory.'
        $script:RequestedExitCode | Should -Be 2
    }

    It 'rejects a workspace directory marked as a reparse point' {
        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $script:WorkspaceDirectory) {
                return [System.IO.FileAttributes](
                    [int][System.IO.FileAttributes]::Directory -bor
                    [int][System.IO.FileAttributes]::ReparsePoint
                )
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        $exception = Get-CapturedException {
            Assert-WorkspaceDirectory
        }

        $exception.Message | Should -Be 'the temporary workspace is no longer a regular directory.'
        $script:RequestedExitCode | Should -Be 2
    }
}

Describe 'Assert-OwnedWorkspaceFile' {
    BeforeEach {
        $script:WorkDirectory = $script:WorkspaceDirectory
        $script:OwnedWorkspaceFiles = New-Object 'System.Collections.Generic.HashSet[string]'
        $script:RequestedExitCode = $null
    }

    It 'accepts an existing regular file owned by the process' {
        $null = $script:OwnedWorkspaceFiles.Add($script:WorkspaceFile)

        Assert-OwnedWorkspaceFile -Path $script:WorkspaceFile

        $script:RequestedExitCode | Should -BeNullOrEmpty
    }

    It 'rejects a file located outside the owned workspace' {
        $exception = Get-CapturedException {
            Assert-OwnedWorkspaceFile -Path $script:OutsideFile
        }

        $exception.Message | Should -Match '^the temporary file is outside the owned workspace:'
        $script:RequestedExitCode | Should -Be 2
    }

    It 'rejects a file that is not registered as owned' {
        $exception = Get-CapturedException {
            Assert-OwnedWorkspaceFile -Path $script:UnownedFile
        }

        $exception.Message | Should -Be (
            "the temporary file is not owned by this process: $script:UnownedFile"
        )
        $script:RequestedExitCode | Should -Be 2
    }

    It 'rejects an owned file that is no longer accessible' {
        $null = $script:OwnedWorkspaceFiles.Add($script:WorkspaceFile)

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $script:WorkspaceFile) {
                throw [System.UnauthorizedAccessException]::new(
                    'Access denied to owned file.'
                )
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        $exception = Get-CapturedException {
            Assert-OwnedWorkspaceFile -Path $script:WorkspaceFile
        }

        $exception.Message | Should -Match '^the temporary file is unavailable:'
        $exception.Message | Should -Match 'Access denied to owned file.'
        $script:RequestedExitCode | Should -Be 2
    }

    It 'rejects an owned path that has become a directory' {
        $null = $script:OwnedWorkspaceFiles.Add($script:DirectoryEntry)

        $exception = Get-CapturedException {
            Assert-OwnedWorkspaceFile -Path $script:DirectoryEntry
        }

        $exception.Message | Should -Match '^the temporary path is no longer a regular file:'
        $script:RequestedExitCode | Should -Be 2
    }

    It 'rejects an owned path with the Device attribute' {
        $null = $script:OwnedWorkspaceFiles.Add($script:WorkspaceFile)

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $script:WorkspaceFile) {
                return [System.IO.FileAttributes]::Device
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        $exception = Get-CapturedException {
            Assert-OwnedWorkspaceFile -Path $script:WorkspaceFile
        }

        $exception.Message | Should -Match '^the temporary path is no longer a regular file:'
        $script:RequestedExitCode | Should -Be 2
    }

    It 'rejects an owned file marked as a reparse point' {
        $null = $script:OwnedWorkspaceFiles.Add($script:WorkspaceFile)

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $script:WorkspaceFile) {
                return [System.IO.FileAttributes]::ReparsePoint
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        $exception = Get-CapturedException {
            Assert-OwnedWorkspaceFile -Path $script:WorkspaceFile
        }

        $exception.Message | Should -Match '^the temporary path is no longer a regular file:'
        $script:RequestedExitCode | Should -Be 2
    }

    It 'rejects an owned file located in a nested subdirectory' {
        $null = $script:OwnedWorkspaceFiles.Add($script:NestedFile)

        $exception = Get-CapturedException {
            Assert-OwnedWorkspaceFile -Path $script:NestedFile
        }

        $exception.Message | Should -Match '^the temporary file is outside the owned workspace:'
        $script:RequestedExitCode | Should -Be 2
    }
}
