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
                $node.Name -eq 'Get-RelativePath'
            },
            $true
        )
    )

    if ($functionAst.Count -ne 1) {
        throw "Expected exactly one Get-RelativePath definition. Found: $($functionAst.Count)"
    }

    $script:SourceDirectory = 'C:\MarkdownMerger Unit Source'

    Invoke-Expression $functionAst[0].Extent.Text
}

Describe 'Get-RelativePath' {
    It 'converts a file directly inside the source directory' {
        Get-RelativePath -FullPath 'C:\MarkdownMerger Unit Source\document.md' |
            Should -Be 'document.md'
    }

    It 'converts a file inside a nested directory' {
        Get-RelativePath -FullPath 'C:\MarkdownMerger Unit Source\Guides\intro.md' |
            Should -Be 'Guides/intro.md'
    }

    It 'normalizes Windows directory separators to forward slashes' {
        Get-RelativePath -FullPath 'C:\MarkdownMerger Unit Source\Nested\Folder\file.md' |
            Should -Be 'Nested/Folder/file.md'
    }

    It 'preserves spaces and Unicode characters in relative paths' {
        Get-RelativePath -FullPath 'C:\MarkdownMerger Unit Source\Guías\documento café.md' |
            Should -Be 'Guías/documento café.md'
    }

    It 'accepts paths with different letter casing' {
        Get-RelativePath -FullPath 'c:\MARKDOWNMERGER UNIT SOURCE\Guides\intro.md' |
            Should -Be 'Guides/intro.md'
    }

    It 'rejects the source directory itself' {
        {
            Get-RelativePath -FullPath 'C:\MarkdownMerger Unit Source'
        } | Should -Throw
    }

    It 'rejects a sibling directory sharing the source directory prefix' {
        {
            Get-RelativePath -FullPath 'C:\MarkdownMerger Unit Source Backup\document.md'
        } | Should -Throw
    }

    It 'rejects a path outside the source directory' {
        {
            Get-RelativePath -FullPath 'C:\OtherDirectory\document.md'
        } | Should -Throw
    }
}
