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
        'ConvertTo-RelativePathMessage',
        'Test-SourceParentDirectories'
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

    $script:TestRoot = Join-Path `
        ([System.IO.Path]::GetTempPath()) `
        ("MarkdownMerger.SourceParents." + [guid]::NewGuid().ToString('N'))

    $script:SourceDirectory = Join-Path $script:TestRoot 'source'
    $script:NestedDirectory = Join-Path $script:SourceDirectory 'level-one'
    $script:DeepNestedDirectory = Join-Path $script:NestedDirectory 'level-two'

    $script:SourceFile = Join-Path $script:TestRoot 'source-is-file'
    $script:ParentFile = Join-Path $script:SourceDirectory 'parent-is-file'
    $script:NestedParentFile = Join-Path $script:NestedDirectory 'parent-is-file'

    $script:MissingSourceDirectory = Join-Path $script:TestRoot 'missing-source'
    $script:BlockedParent = Join-Path $script:NestedDirectory 'blocked-parent'
    $script:ReparseParent = Join-Path $script:SourceDirectory 'reparse-parent'

    [System.IO.Directory]::CreateDirectory($script:DeepNestedDirectory) | Out-Null

    [System.IO.File]::WriteAllText($script:SourceFile, 'not a directory')
    [System.IO.File]::WriteAllText($script:ParentFile, 'not a directory')
    [System.IO.File]::WriteAllText($script:NestedParentFile, 'not a directory')
}

AfterAll {
    if ($script:TestRoot -and [System.IO.Directory]::Exists($script:TestRoot)) {
        Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
    }
}

Describe 'Test-SourceParentDirectories' {
    It 'succeeds when the source directory is valid for a root-level file' {
        $script:SourceDirectory = Join-Path $script:TestRoot 'source'

        $result = Test-SourceParentDirectories -RelativePath 'document.md'

        $result.Success | Should -BeTrue
        $result.Type | Should -Be ''
        $result.Message | Should -Be ''
    }

    It 'succeeds when every parent in a deeply nested path is a regular directory' {
        $script:SourceDirectory = Join-Path $script:TestRoot 'source'

        $result = Test-SourceParentDirectories -RelativePath 'level-one/level-two/document.md'

        $result.Success | Should -BeTrue
        $result.Type | Should -Be ''
        $result.Message | Should -Be ''
    }

    It 'reports when the source directory has disappeared' {
        $script:SourceDirectory = $script:MissingSourceDirectory

        $result = Test-SourceParentDirectories -RelativePath 'document.md'

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'file-disappeared'
        $result.Message | Should -Be 'The source directory disappeared after the initial search.'
    }

    It 'rejects a source path that is a regular file instead of a directory' {
        $script:SourceDirectory = $script:SourceFile

        $result = Test-SourceParentDirectories -RelativePath 'document.md'

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'not-a-regular-file'
        $result.Message | Should -Be 'The source directory is no longer a regular directory.'
    }

    It 'rejects a source directory marked as a reparse point' {
        $script:SourceDirectory = Join-Path $script:TestRoot 'source'

        Mock -CommandName Get-PathAttributes -MockWith {
            [System.IO.FileAttributes](
                [int][System.IO.FileAttributes]::Directory -bor
                [int][System.IO.FileAttributes]::ReparsePoint
            )
        } -ParameterFilter {
            $Path -eq $script:SourceDirectory
        }

        $result = Test-SourceParentDirectories -RelativePath 'document.md'

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'not-a-regular-file'
    }

    It 'reports when a nested parent directory has disappeared' {
        $script:SourceDirectory = Join-Path $script:TestRoot 'source'

        $result = Test-SourceParentDirectories -RelativePath 'missing-parent/document.md'

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'file-disappeared'
        $result.Message | Should -Be 'A parent directory disappeared after the initial search.'
    }

    It 'rejects a parent path that is a regular file' {
        $script:SourceDirectory = Join-Path $script:TestRoot 'source'

        $result = Test-SourceParentDirectories -RelativePath 'parent-is-file/document.md'

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'not-a-regular-file'
        $result.Message | Should -Be 'A parent path is no longer a regular directory.'
    }

    It 'rejects a non-directory at a deeper level of the parent path' {
        $script:SourceDirectory = Join-Path $script:TestRoot 'source'

        $result = Test-SourceParentDirectories `
            -RelativePath 'level-one/parent-is-file/document.md'

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'not-a-regular-file'
    }

    It 'rejects a nested parent marked as a reparse point' {
        $script:SourceDirectory = Join-Path $script:TestRoot 'source'

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $script:ReparseParent) {
                return [System.IO.FileAttributes](
                    [int][System.IO.FileAttributes]::Directory -bor
                    [int][System.IO.FileAttributes]::ReparsePoint
                )
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        $result = Test-SourceParentDirectories -RelativePath 'reparse-parent/document.md'

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'not-a-regular-file'
        $result.Message | Should -Be 'A parent path is no longer a regular directory.'
    }

    It 'handles a FileNotFoundException while checking the source directory' {
        $script:SourceDirectory = Join-Path $script:TestRoot 'source'

        Mock -CommandName Get-PathAttributes -MockWith {
            throw [System.IO.FileNotFoundException]::new('Source disappeared.')
        } -ParameterFilter {
            $Path -eq $script:SourceDirectory
        }

        $result = Test-SourceParentDirectories -RelativePath 'document.md'

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'file-disappeared'
    }

    It 'handles a FileNotFoundException while checking a parent directory' {
        $script:SourceDirectory = Join-Path $script:TestRoot 'source'

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $script:BlockedParent) {
                throw [System.IO.FileNotFoundException]::new('Parent disappeared.')
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        $result = Test-SourceParentDirectories `
            -RelativePath 'level-one/blocked-parent/document.md'

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'file-disappeared'
    }

    It 'reports an inaccessible source directory and sanitizes its absolute path' {
        $script:SourceDirectory = Join-Path $script:TestRoot 'source'

        Mock -CommandName Get-PathAttributes -MockWith {
            throw [System.UnauthorizedAccessException]::new("Access denied: $Path")
        } -ParameterFilter {
            $Path -eq $script:SourceDirectory
        }

        $result = Test-SourceParentDirectories -RelativePath 'document.md'

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'file-unreadable'
        $result.Message | Should -Be 'The source directory is not accessible. Access denied: .'
        $result.Message | Should -Not -Match ([regex]::Escape($script:SourceDirectory))
    }

    It 'reports an inaccessible parent directory using its relative path' {
        $script:SourceDirectory = Join-Path $script:TestRoot 'source'

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $script:BlockedParent) {
                throw [System.UnauthorizedAccessException]::new("Access denied: $Path")
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        $result = Test-SourceParentDirectories `
            -RelativePath 'level-one/blocked-parent/document.md'

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'file-unreadable'
        $result.Message | Should -Be 'A parent directory is not accessible. Access denied: level-one/blocked-parent'
        $result.Message | Should -Not -Match ([regex]::Escape($script:SourceDirectory))
    }
}
