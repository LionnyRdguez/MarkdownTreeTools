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

    $functionAst = @(
        $ast.FindAll(
            {
                param($node)

                $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
                $node.Name -eq 'Test-IsHiddenEntry'
            },
            $true
        )
    )

    if ($functionAst.Count -ne 1) {
        throw "Expected exactly one Test-IsHiddenEntry definition. Found: $($functionAst.Count)"
    }

    Invoke-Expression $functionAst[0].Extent.Text
}

Describe 'Test-IsHiddenEntry' {
    It 'recognizes a dot-prefixed file' {
        Test-IsHiddenEntry `
            -Path 'C:\Source\.private.md' `
            -Attributes ([System.IO.FileAttributes]::Archive) |
            Should -BeTrue
    }

    It 'recognizes a dot-prefixed directory' {
        Test-IsHiddenEntry `
            -Path 'C:\Source\.private-directory' `
            -Attributes ([System.IO.FileAttributes]::Directory) |
            Should -BeTrue
    }

    It 'recognizes the Windows Hidden attribute on a file' {
        $attributes = [System.IO.FileAttributes]::Archive -bor
            [System.IO.FileAttributes]::Hidden

        Test-IsHiddenEntry `
            -Path 'C:\Source\private.md' `
            -Attributes $attributes |
            Should -BeTrue
    }

    It 'recognizes the Windows Hidden attribute on a directory' {
        $attributes = [System.IO.FileAttributes]::Directory -bor
            [System.IO.FileAttributes]::Hidden

        Test-IsHiddenEntry `
            -Path 'C:\Source\private-directory' `
            -Attributes $attributes |
            Should -BeTrue
    }

    It 'does not classify a normal file as hidden' {
        Test-IsHiddenEntry `
            -Path 'C:\Source\visible.md' `
            -Attributes ([System.IO.FileAttributes]::Archive) |
            Should -BeFalse
    }

    It 'does not classify a normal directory as hidden' {
        Test-IsHiddenEntry `
            -Path 'C:\Source\visible-directory' `
            -Attributes ([System.IO.FileAttributes]::Directory) |
            Should -BeFalse
    }

    It 'does not classify an entry as hidden merely because its parent is dot-prefixed' {
        Test-IsHiddenEntry `
            -Path 'C:\Source\.parent\visible.md' `
            -Attributes ([System.IO.FileAttributes]::Archive) |
            Should -BeFalse
    }
}
