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
                $node.Name -eq 'ConvertTo-RelativePathMessage'
            },
            $true
        )
    )

    if ($functionAst.Count -ne 1) {
        throw "Expected exactly one ConvertTo-RelativePathMessage definition. Found: $($functionAst.Count)"
    }

    $script:SourceDirectory = 'C:\MarkdownMerger [Unit] (Source)'

    Invoke-Expression $functionAst[0].Extent.Text
}

Describe 'ConvertTo-RelativePathMessage' {
    It 'replaces the exact absolute failing path with its relative path' {
        $result = ConvertTo-RelativePathMessage `
            -Message 'Cannot read C:\MarkdownMerger [Unit] (Source)\private.md' `
            -FullPath 'C:\MarkdownMerger [Unit] (Source)\private.md' `
            -RelativePath 'private.md'

        $result | Should -Be 'Cannot read private.md'
    }

    It 'removes other source-root prefixes from the message' {
        $message = (
            'Cannot read C:\MarkdownMerger [Unit] (Source)\private.md; ' +
            'related path: C:\MarkdownMerger [Unit] (Source)\Nested\other.md'
        )

        $result = ConvertTo-RelativePathMessage `
            -Message $message `
            -FullPath 'C:\MarkdownMerger [Unit] (Source)\private.md' `
            -RelativePath 'private.md'

        $result | Should -Be 'Cannot read private.md; related path: Nested\other.md'
    }

    It 'removes source-root prefixes without regard to case' {
        $result = ConvertTo-RelativePathMessage `
            -Message 'Cannot access c:\MARKDOWNMERGER [UNIT] (SOURCE)\Nested\other.md' `
            -FullPath 'C:\Other\missing.md' `
            -RelativePath 'missing.md'

        $result | Should -Be 'Cannot access Nested\other.md'
    }

    It 'replaces the source directory itself with a relative dot' {
        $result = ConvertTo-RelativePathMessage `
            -Message 'Access denied at C:\MarkdownMerger [Unit] (Source): permission denied' `
            -FullPath 'C:\Other\missing.md' `
            -RelativePath 'missing.md'

        $result | Should -Be 'Access denied at .: permission denied'
    }

    It 'does not modify a sibling directory that shares the source directory prefix' {
        $message = 'Access denied at C:\MarkdownMerger [Unit] (SourceBackup)\private.md'

        $result = ConvertTo-RelativePathMessage `
            -Message $message `
            -FullPath 'C:\Other\missing.md' `
            -RelativePath 'missing.md'

        $result | Should -Be $message
    }

    It 'preserves paths that are outside the source directory' {
        $message = 'Access denied at C:\OtherDirectory\private.md'

        $result = ConvertTo-RelativePathMessage `
            -Message $message `
            -FullPath 'C:\OtherDirectory\private.md' `
            -RelativePath 'private.md'

        $result | Should -Be 'Access denied at private.md'
    }

    It 'preserves an empty message' {
        ConvertTo-RelativePathMessage `
            -Message '' `
            -FullPath 'C:\MarkdownMerger [Unit] (Source)\private.md' `
            -RelativePath 'private.md' |
            Should -Be ''
    }

    It 'preserves the message when the failing path is empty' {
        ConvertTo-RelativePathMessage `
            -Message 'An error occurred' `
            -FullPath '' `
            -RelativePath '' |
            Should -Be 'An error occurred'
    }
}
