Describe 'Remove-TemporaryEntry' {
    BeforeAll {
        $scriptPath = [System.IO.Path]::GetFullPath(
            (Join-Path $PSScriptRoot '..\..\MarkitdownRecursive.ps1')
        )

        $tokens = $null
        $parseErrors = $null

        $ast = [System.Management.Automation.Language.Parser]::ParseFile(
            $scriptPath,
            [ref]$tokens,
            [ref]$parseErrors
        )

        if ($parseErrors.Count -gt 0) {
            throw 'MarkitdownRecursive.ps1 contains syntax errors.'
        }

        $functionAst = $ast.FindAll(
            {
                param($node)
                $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
                $node.Name -eq 'Remove-TemporaryEntry'
            },
            $true
        ) | Select-Object -First 1

        if ($null -eq $functionAst) {
            throw "Function 'Remove-TemporaryEntry' was not found."
        }

        Invoke-Expression $functionAst.Extent.Text

        $script:testRoot = Join-Path (
            [System.IO.Path]::GetTempPath()
        ) ("MarkitdownRecursive-" + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:testRoot)
    }

    BeforeEach {
        $script:TestDirectory = Join-Path (
            $script:testRoot
        ) ([guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestDirectory)
    }

    AfterEach {
        if (Test-Path -LiteralPath $script:TestDirectory) {
            Remove-Item -LiteralPath $script:TestDirectory -Recurse -Force
        }
    }

    AfterAll {
        if (Test-Path -LiteralPath $script:testRoot) {
            Remove-Item -LiteralPath $script:testRoot -Recurse -Force
        }
    }

    It 'Deletes a regular file' {
        $filePath = Join-Path $script:TestDirectory 'temporary.txt'

        [System.IO.File]::WriteAllText(
            $filePath,
            'Temporary content.'
        )

        Remove-TemporaryEntry -EntryPath $filePath

        Test-Path -LiteralPath $filePath | Should -BeFalse
    }

    It 'Recursively deletes a directory and its contents' {
        $directoryPath = Join-Path $script:TestDirectory 'Temporary'
        $nestedDirectory = Join-Path $directoryPath 'Nested'
        $firstFile = Join-Path $directoryPath 'first.txt'
        $secondFile = Join-Path $nestedDirectory 'second.txt'

        [void][System.IO.Directory]::CreateDirectory($nestedDirectory)

        [System.IO.File]::WriteAllText($firstFile, 'First file.')
        [System.IO.File]::WriteAllText($secondFile, 'Second file.')

        Remove-TemporaryEntry -EntryPath $directoryPath

        Test-Path -LiteralPath $directoryPath | Should -BeFalse
        Test-Path -LiteralPath $firstFile | Should -BeFalse
        Test-Path -LiteralPath $secondFile | Should -BeFalse
    }

    It 'Removes the ReadOnly attribute before deleting a file' {
        $filePath = Join-Path $script:TestDirectory 'readonly.txt'

        [System.IO.File]::WriteAllText(
            $filePath,
            'Read-only temporary content.'
        )

        [System.IO.File]::SetAttributes(
            $filePath,
            [System.IO.FileAttributes]::ReadOnly
        )

        ([System.IO.File]::GetAttributes($filePath) -band
            [System.IO.FileAttributes]::ReadOnly) |
            Should -Not -Be 0

        Remove-TemporaryEntry -EntryPath $filePath

        Test-Path -LiteralPath $filePath | Should -BeFalse
    }

    It 'Deletes a directory junction without deleting its target' {
        $targetDirectory = Join-Path $script:TestDirectory 'Target'
        $junctionPath = Join-Path $script:TestDirectory 'Junction'
        $targetFile = Join-Path $targetDirectory 'important.txt'

        [void][System.IO.Directory]::CreateDirectory($targetDirectory)

        [System.IO.File]::WriteAllText(
            $targetFile,
            'This file must remain untouched.'
        )

        New-Item -ItemType Junction `
            -Path $junctionPath `
            -Target $targetDirectory |
            Out-Null

        (Test-Path -LiteralPath $junctionPath) | Should -BeTrue

        Remove-TemporaryEntry -EntryPath $junctionPath

        Test-Path -LiteralPath $junctionPath | Should -BeFalse
        Test-Path -LiteralPath $targetDirectory -PathType Container |
            Should -BeTrue
        Test-Path -LiteralPath $targetFile -PathType Leaf |
            Should -BeTrue

        [System.IO.File]::ReadAllText($targetFile) |
            Should -Be 'This file must remain untouched.'
    }
}
