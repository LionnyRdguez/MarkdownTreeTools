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
                $node.Name -eq 'Test-IsReparsePoint'
            },
            $true
        )
    )

    if ($functionAst.Count -ne 1) {
        throw "Expected exactly one Test-IsReparsePoint definition. Found: $($functionAst.Count)"
    }

    Invoke-Expression $functionAst[0].Extent.Text
}

Describe 'Test-IsReparsePoint' {
    It 'returns false when no attributes are present' {
        Test-IsReparsePoint -Attributes ([System.IO.FileAttributes]0) |
            Should -BeFalse
    }

    It 'returns false for an ordinary file' {
        Test-IsReparsePoint -Attributes ([System.IO.FileAttributes]::Archive) |
            Should -BeFalse
    }

    It 'returns false for an ordinary directory' {
        Test-IsReparsePoint -Attributes ([System.IO.FileAttributes]::Directory) |
            Should -BeFalse
    }

    It 'returns true when ReparsePoint is present' {
        Test-IsReparsePoint -Attributes ([System.IO.FileAttributes]::ReparsePoint) |
            Should -BeTrue
    }

    It 'returns true when ReparsePoint is combined with other attributes' {
        $attributes = [System.IO.FileAttributes]::Directory -bor
            [System.IO.FileAttributes]::ReparsePoint

        Test-IsReparsePoint -Attributes $attributes |
            Should -BeTrue
    }
}
