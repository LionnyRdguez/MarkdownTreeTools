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
                $node.Name -eq 'Test-IsInsideOutputRoot'
            },
            $true
        )
    )

    if ($functionDefinitions.Count -ne 1) {
        throw "Expected exactly one definition of Test-IsInsideOutputRoot. Found: $($functionDefinitions.Count)"
    }

    # Load only the selected function.
    Invoke-Expression $functionDefinitions[0].Extent.Text

    $testRoot = Join-Path ([System.IO.Path]::GetTempPath()) 'MarkitdownRecursive-UnitTests'
}

Describe 'Test-IsInsideOutputRoot' {

    BeforeEach {
        # Initialize the script-scoped variable required by the function.
        $script:OutputRoot = Join-Path $testRoot 'output'
    }

    It 'returns true when the candidate is exactly the output root' {
        $result = Test-IsInsideOutputRoot -LiteralPath $script:OutputRoot
        $result | Should -BeTrue
    }

    It 'returns true when the candidate is a directory inside the output root' {
        $path = Join-Path $script:OutputRoot 'subdirectory'
        $result = Test-IsInsideOutputRoot -LiteralPath $path
        $result | Should -BeTrue
    }

    It 'returns true when the candidate is a file inside the output root' {
        $path = Join-Path $script:OutputRoot 'document.md'
        $result = Test-IsInsideOutputRoot -LiteralPath $path
        $result | Should -BeTrue
    }

    It 'returns false when the candidate only shares the output root prefix' {
        $path = $script:OutputRoot + '-backup\document.md'
        $result = Test-IsInsideOutputRoot -LiteralPath $path
        $result | Should -BeFalse
    }

    It 'compares paths without distinguishing uppercase and lowercase letters' {
        $path = Join-Path $script:OutputRoot 'SubDirectory'
        $path = $path.ToUpperInvariant()
        $result = Test-IsInsideOutputRoot -LiteralPath $path
        $result | Should -BeTrue
    }
}