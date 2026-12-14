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
                $node.Name -eq 'Test-PathEntryExists'
            },
            $true
        )
    )

    if ($functionAst.Count -ne 1) {
        throw "Expected exactly one Test-PathEntryExists definition. Found: $($functionAst.Count)"
    }

    Invoke-Expression $functionAst[0].Extent.Text

    $script:TestRoot = Join-Path `
        ([System.IO.Path]::GetTempPath()) `
        ("MarkdownMerger.PathEntryExists." + [guid]::NewGuid().ToString('N'))

    $script:TestDirectory = Join-Path $script:TestRoot 'existing-directory'
    $script:TestFile = Join-Path $script:TestRoot 'existing-file.md'

    [System.IO.Directory]::CreateDirectory($script:TestDirectory) | Out-Null
    [System.IO.File]::WriteAllText($script:TestFile, '# Test')
}

AfterAll {
    if ($script:TestRoot -and [System.IO.Directory]::Exists($script:TestRoot)) {
        Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
    }
}

Describe 'Test-PathEntryExists' {
    It 'returns true for an existing file' {
        Test-PathEntryExists -Path $script:TestFile |
            Should -BeTrue
    }

    It 'returns true for an existing directory' {
        Test-PathEntryExists -Path $script:TestDirectory |
            Should -BeTrue
    }

    It 'returns false for a file that does not exist' {
        $missingFile = Join-Path $script:TestRoot 'missing.md'

        Test-PathEntryExists -Path $missingFile |
            Should -BeFalse
    }

    It 'returns false when the parent directory does not exist' {
        $missingParentFile = Join-Path $script:TestRoot 'missing\file.md'

        Test-PathEntryExists -Path $missingParentFile |
            Should -BeFalse
    }

    It 'treats errors other than file or directory not found as occupied' {
        $invalidPath = 'invalid' + [char]0 + 'path'

        Test-PathEntryExists -Path $invalidPath |
            Should -BeTrue
    }
}
