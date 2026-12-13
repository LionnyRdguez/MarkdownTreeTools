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
                $node.Name -eq 'Test-IsMarkdownFile'
            },
            $true
        )
    )

    if ($functionAst.Count -ne 1) {
        throw "Expected exactly one Test-IsMarkdownFile definition. Found: $($functionAst.Count)"
    }

    Invoke-Expression $functionAst[0].Extent.Text
}

Describe 'Test-IsMarkdownFile' {
    It 'accepts the .md extension' {
        Test-IsMarkdownFile -Path 'C:\Source\document.md' |
            Should -BeTrue
    }

    It 'accepts the .markdown extension' {
        Test-IsMarkdownFile -Path 'C:\Source\document.markdown' |
            Should -BeTrue
    }

    It 'accepts uppercase extensions' {
        Test-IsMarkdownFile -Path 'C:\Source\DOCUMENT.MD' |
            Should -BeTrue
    }

    It 'accepts mixed-case extensions' {
        Test-IsMarkdownFile -Path 'C:\Source\document.MaRkDoWn' |
            Should -BeTrue
    }

    It 'rejects non-Markdown extensions' {
        Test-IsMarkdownFile -Path 'C:\Source\document.txt' |
            Should -BeFalse
    }

    It 'rejects filenames without an extension' {
        Test-IsMarkdownFile -Path 'C:\Source\README' |
            Should -BeFalse
    }

    It 'rejects filenames with an additional extension after Markdown' {
        Test-IsMarkdownFile -Path 'C:\Source\document.markdown.backup' |
            Should -BeFalse
    }

    It 'does not confuse a dot in a parent directory with the file extension' {
        Test-IsMarkdownFile -Path 'C:\Source\folder.md\README' |
            Should -BeFalse
    }
}
