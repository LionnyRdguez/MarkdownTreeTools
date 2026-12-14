BeforeAll {
    $scriptPath = Join-Path $PSScriptRoot '../../MarkitdownRecursive.ps1'
    $scriptPath = (Resolve-Path -LiteralPath $scriptPath).ProviderPath

    # Parse the main script without executing it.
    $tokens = $null
    $parseErrors = $null

    $ast = [System.Management.Automation.Language.Parser]::ParseFile(
        $scriptPath,
        [ref]$tokens,
        [ref]$parseErrors
    )

    if ($parseErrors.Count -gt 0) {
        throw "The main script contains parsing errors: $($parseErrors[0].Message)"
    }

    # Locate the actual function definition in the main script.
    $functionDefinitions = @(
        $ast.FindAll(
            {
                param($node)

                $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
                $node.Name -eq 'Test-IsHiddenEntry'
            },
            $true
        )
    )

    if ($functionDefinitions.Count -ne 1) {
        throw "Expected exactly one definition of Test-IsHiddenEntry. Found: $($functionDefinitions.Count)"
    }

    # Load only the selected function, not the complete script.
    Invoke-Expression $functionDefinitions[0].Extent.Text

    $testRoot = [System.IO.Path]::GetTempPath()
}

Describe 'Test-IsHiddenEntry' {
    It 'returns false for a regular file' {
        $path = Join-Path $testRoot 'visible-file.txt'

        $result = Test-IsHiddenEntry `
            -LiteralPath $path `
            -Attributes ([System.IO.FileAttributes]::Normal)

        $result | Should -BeFalse
    }

    It 'returns true for a file whose name begins with a dot' {
        $path = Join-Path $testRoot '.hidden-file.txt'

        $result = Test-IsHiddenEntry `
            -LiteralPath $path `
            -Attributes ([System.IO.FileAttributes]::Normal)

        $result | Should -BeTrue
    }

    It 'returns true for an entry with the Hidden attribute' {
        $path = Join-Path $testRoot 'hidden-attribute-file.txt'

        $result = Test-IsHiddenEntry `
            -LiteralPath $path `
            -Attributes ([System.IO.FileAttributes]::Hidden)

        $result | Should -BeTrue
    }

    It 'returns true for a directory whose name begins with a dot' {
        $path = Join-Path $testRoot '.hidden-directory'

        $result = Test-IsHiddenEntry `
            -LiteralPath $path `
            -Attributes ([System.IO.FileAttributes]::Directory)

        $result | Should -BeTrue
    }
}
