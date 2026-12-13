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
                $node.Name -eq 'Write-Utf8Text'
            },
            $true
        )
    )

    if ($functionAst.Count -ne 1) {
        throw "Expected exactly one Write-Utf8Text definition. Found: $($functionAst.Count)"
    }

    Invoke-Expression $functionAst[0].Extent.Text

    $script:Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
}

Describe 'Write-Utf8Text' {
    It 'writes ordinary text as UTF-8 bytes' {
        $stream = [System.IO.MemoryStream]::new()

        try {
            Write-Utf8Text -Stream $stream -Text 'Hello MarkdownMerger'

            $actual = [Convert]::ToBase64String($stream.ToArray())
            $expected = [Convert]::ToBase64String(
                $script:Utf8NoBom.GetBytes('Hello MarkdownMerger')
            )

            $actual | Should -Be $expected
        }
        finally {
            $stream.Dispose()
        }
    }

    It 'does not modify the stream when the text is empty' {
        $stream = [System.IO.MemoryStream]::new()
        $existingBytes = [System.Text.Encoding]::UTF8.GetBytes('Existing content')

        try {
            $stream.Write($existingBytes, 0, $existingBytes.Length)
            $originalLength = $stream.Length

            Write-Utf8Text -Stream $stream -Text ''

            $stream.Length | Should -Be $originalLength
            [System.Text.Encoding]::UTF8.GetString($stream.ToArray()) |
                Should -Be 'Existing content'
        }
        finally {
            $stream.Dispose()
        }
    }

    It 'preserves non-ASCII Unicode characters' {
        $stream = [System.IO.MemoryStream]::new()
        $value = 'Café, España, 雪, 😀'

        try {
            Write-Utf8Text -Stream $stream -Text $value

            $result = $script:Utf8NoBom.GetString($stream.ToArray())

            $result | Should -Be $value
        }
        finally {
            $stream.Dispose()
        }
    }

    It 'does not prepend a UTF-8 byte order mark' {
        $stream = [System.IO.MemoryStream]::new()

        try {
            Write-Utf8Text -Stream $stream -Text 'Markdown'

            $bytes = $stream.ToArray()

            $bytes.Length | Should -BeGreaterThan 0
            $bytes[0] | Should -Not -Be 0xEF
            $bytes[0] | Should -Be ([byte][char]'M')
        }
        finally {
            $stream.Dispose()
        }
    }
}
