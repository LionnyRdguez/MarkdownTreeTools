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

    # Load the dependency and the function under test.
    $functionNames = @(
        'Get-EntryReparseTag',
        'Test-IsSpecialReparseEntry'
    )

    foreach ($functionName in $functionNames) {
        $definitions = @(
            $ast.FindAll(
                {
                    param($node)

                    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
                    $node.Name -eq $functionName
                },
                $true
            )
        )

        if ($definitions.Count -ne 1) {
            throw "Expected exactly one definition of $functionName. Found: $($definitions.Count)"
        }

        Invoke-Expression $definitions[0].Extent.Text
    }

    # Create an isolated fixture.
    $testRoot = Join-Path ([System.IO.Path]::GetTempPath()) (
        'MarkitdownRecursive-TestSpecialReparseEntry-' +
        [guid]::NewGuid().ToString('N')
    )

    $null = New-Item -ItemType Directory -Path $testRoot

    $regularFile = Join-Path $testRoot 'document.txt'
    $null = New-Item -ItemType File -Path $regularFile

    $reparseAttributes = [System.IO.FileAttributes]::ReparsePoint
}

AfterAll {
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}

Describe 'Test-IsSpecialReparseEntry' {

    It 'returns false for an entry without the ReparsePoint attribute' {
        $attributes = [System.IO.File]::GetAttributes($regularFile)

        Mock Get-EntryReparseTag {
            [uint32]0
        }

        $result = Test-IsSpecialReparseEntry `
            -LiteralPath $regularFile `
            -Attributes $attributes

        $result | Should -Be $false
    }

    It 'returns true for the application execution reparse tag' {
        Mock Get-EntryReparseTag {
            [Convert]::ToUInt32('8000001B', 16)
        }

        $result = Test-IsSpecialReparseEntry `
            -LiteralPath $regularFile `
            -Attributes $reparseAttributes

        $result | Should -Be $true
    }

    It 'returns true for WSL special reparse tag 80000023' {
        Mock Get-EntryReparseTag {
            [Convert]::ToUInt32('80000023', 16)
        }

        $result = Test-IsSpecialReparseEntry `
            -LiteralPath $regularFile `
            -Attributes $reparseAttributes

        $result | Should -Be $true
    }

    It 'returns true for WSL special reparse tag 80000024' {
        Mock Get-EntryReparseTag {
            [Convert]::ToUInt32('80000024', 16)
        }

        $result = Test-IsSpecialReparseEntry `
            -LiteralPath $regularFile `
            -Attributes $reparseAttributes

        $result | Should -Be $true
    }

    It 'returns true for WSL special reparse tag 80000025' {
        Mock Get-EntryReparseTag {
            [Convert]::ToUInt32('80000025', 16)
        }

        $result = Test-IsSpecialReparseEntry `
            -LiteralPath $regularFile `
            -Attributes $reparseAttributes

        $result | Should -Be $true
    }

    It 'returns true for WSL special reparse tag 80000026' {
        Mock Get-EntryReparseTag {
            [Convert]::ToUInt32('80000026', 16)
        }

        $result = Test-IsSpecialReparseEntry `
            -LiteralPath $regularFile `
            -Attributes $reparseAttributes

        $result | Should -Be $true
    }

    It 'returns false for a reparse tag that is not recognized' {
        Mock Get-EntryReparseTag {
            [Convert]::ToUInt32('A0000003', 16)
        }

        $result = Test-IsSpecialReparseEntry `
            -LiteralPath $regularFile `
            -Attributes $reparseAttributes

        $result | Should -Be $false
    }
}
