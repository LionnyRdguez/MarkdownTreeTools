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
                $node.Name -eq 'ConvertTo-JsonString'
            },
            $true
        )
    )

    if ($functionAst.Count -ne 1) {
        throw "Expected exactly one ConvertTo-JsonString definition. Found: $($functionAst.Count)"
    }

    Invoke-Expression $functionAst[0].Extent.Text
}

Describe 'ConvertTo-JsonString' {
    It 'converts an ordinary string into compact JSON' {
        $result = ConvertTo-JsonString -Value 'Hello world'

        $result | Should -Be '"Hello world"'
    }

    It 'converts an empty string into a valid JSON string' {
        $result = ConvertTo-JsonString -Value ''

        $result | Should -Be '""'
        (ConvertFrom-Json -InputObject $result) | Should -Be ''
    }

    It 'preserves embedded double quotes through JSON escaping' {
        $value = 'He said "hello"'

        $json = ConvertTo-JsonString -Value $value
        $decoded = ConvertFrom-Json -InputObject $json

        $decoded | Should -Be $value
    }

    It 'preserves Windows paths containing backslashes' {
        $value = 'C:\Users\Lionny\Documents\notes.md'

        $json = ConvertTo-JsonString -Value $value
        $decoded = ConvertFrom-Json -InputObject $json

        $decoded | Should -Be $value
        $json | Should -Be '"C:\\Users\\Lionny\\Documents\\notes.md"'
    }

    It 'preserves line breaks and tab characters' {
        $value = "first line`r`nsecond line`tend"

        $json = ConvertTo-JsonString -Value $value
        $decoded = ConvertFrom-Json -InputObject $json

        $decoded | Should -Be $value
    }

    It 'preserves non-ASCII Unicode characters' {
        $value = ([char]0x00E9).ToString() + 'clair ' + ([char]0x96EA).ToString()

        $json = ConvertTo-JsonString -Value $value
        $decoded = ConvertFrom-Json -InputObject $json

        $decoded | Should -Be $value
    }

    It 'preserves numeric-looking and boolean-looking values as strings' {
        foreach ($value in @('12345', 'true', 'false')) {
            $json = ConvertTo-JsonString -Value $value
            $decoded = ConvertFrom-Json -InputObject $json

            $decoded | Should -BeOfType ([string])
            $decoded | Should -Be $value
        }
    }
}
