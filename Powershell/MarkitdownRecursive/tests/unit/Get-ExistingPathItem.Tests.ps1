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
                $node.Name -eq 'Get-ExistingPathItem'
            },
            $true
        )
    )

    if ($functionDefinitions.Count -ne 1) {
        throw "Expected exactly one definition of Get-ExistingPathItem. Found: $($functionDefinitions.Count)"
    }

    # Load only the selected function.
    Invoke-Expression $functionDefinitions[0].Extent.Text

    # Create isolated test fixtures.
    $testRoot = Join-Path ([System.IO.Path]::GetTempPath()) (
        'MarkitdownRecursive-GetExistingPathItem-' + [guid]::NewGuid().ToString('N')
    )

    $null = New-Item -ItemType Directory -Path $testRoot
    $testFile = Join-Path $testRoot 'document.txt'
    $testDirectory = Join-Path $testRoot 'subdirectory'

    $null = New-Item -ItemType File -Path $testFile
    $null = New-Item -ItemType Directory -Path $testDirectory
}

AfterAll {
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}

Describe 'Get-ExistingPathItem' {

    It 'returns an object with the expected properties for an existing file' {
        $result = Get-ExistingPathItem -LiteralPath $testFile

        $result | Should -Not -BeNullOrEmpty
        $result.FullName | Should -Be $testFile
        $result.PSIsContainer | Should -BeFalse
        $result.Attributes | Should -Not -BeNullOrEmpty

        $propertyNames = @($result.PSObject.Properties.Name)
        $propertyNames | Should -Contain 'FullName'
        $propertyNames | Should -Contain 'PSIsContainer'
        $propertyNames | Should -Contain 'Attributes'
    }

    It 'returns an object identifying an existing directory' {
        $result = Get-ExistingPathItem -LiteralPath $testDirectory

        $result | Should -Not -BeNullOrEmpty
        $result.FullName | Should -Be $testDirectory
        $result.PSIsContainer | Should -BeTrue
        ($result.Attributes -band [System.IO.FileAttributes]::Directory) |
            Should -Be ([System.IO.FileAttributes]::Directory)
    }

    It 'returns null when the file does not exist' {
        $missingFile = Join-Path $testRoot 'missing.txt'

        $result = Get-ExistingPathItem -LiteralPath $missingFile

        $result | Should -BeNull
    }

    It 'returns null when a parent directory does not exist' {
        $missingPath = Join-Path $testRoot 'missing-directory\document.txt'

        $result = Get-ExistingPathItem -LiteralPath $missingPath

        $result | Should -BeNull
    }
}
