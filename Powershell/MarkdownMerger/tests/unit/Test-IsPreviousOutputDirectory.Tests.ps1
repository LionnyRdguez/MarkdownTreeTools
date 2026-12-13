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
                $node.Name -eq 'Test-IsPreviousOutputDirectory'
            },
            $true
        )
    )

    if ($functionAst.Count -ne 1) {
        throw "Expected exactly one Test-IsPreviousOutputDirectory definition. Found: $($functionAst.Count)"
    }

    Invoke-Expression $functionAst[0].Extent.Text
}

Describe 'Test-IsPreviousOutputDirectory' {
    It 'recognizes a directory ending in Markdown Merged' {
        Test-IsPreviousOutputDirectory -Name 'Project Markdown Merged' |
            Should -BeTrue
    }

    It 'compares the suffix without regard to case' {
        Test-IsPreviousOutputDirectory -Name 'Project MARKDOWN MERGED' |
            Should -BeTrue
    }

    It 'recognizes the suffix when the directory name has no preceding space' {
        Test-IsPreviousOutputDirectory -Name 'ProjectMarkdown Merged' |
            Should -BeTrue
    }

    It 'rejects a name with additional text after the suffix' {
        Test-IsPreviousOutputDirectory -Name 'Project Markdown Merged Backup' |
            Should -BeFalse
    }

    It 'rejects an incomplete suffix' {
        Test-IsPreviousOutputDirectory -Name 'Project Markdown' |
            Should -BeFalse
    }

    It 'rejects an ordinary directory name' {
        Test-IsPreviousOutputDirectory -Name 'Project Documents' |
            Should -BeFalse
    }
}
