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

    # Locate both required function definitions.
    $functionNames = @(
        'Get-EntryReparseTag',
        'Initialize-NativeDirectoryHelper'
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

        # Load only the selected function.
        Invoke-Expression $definitions[0].Extent.Text
    }

    # Compile the native helper class required by the reparse-point branch.
    Initialize-NativeDirectoryHelper

    # Create isolated test fixtures.
    $testRoot = Join-Path ([System.IO.Path]::GetTempPath()) (
        'MarkitdownRecursive-GetEntryReparseTag-' + [guid]::NewGuid().ToString('N')
    )

    $null = New-Item -ItemType Directory -Path $testRoot

    $testFile = Join-Path $testRoot 'document.txt'
    $targetDirectory = Join-Path $testRoot 'target'
    $junctionPath = Join-Path $testRoot 'junction'

    $null = New-Item -ItemType File -Path $testFile
    $null = New-Item -ItemType Directory -Path $targetDirectory

    # Create a real directory junction to exercise the native API.
    New-Item -ItemType Junction -Path $junctionPath -Target $targetDirectory -ErrorAction Stop |
        Out-Null
}

AfterAll {
    # Remove the junction before deleting the fixture directory.
    if (Test-Path -LiteralPath $junctionPath) {
        Remove-Item -LiteralPath $junctionPath -Force
    }

    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}

Describe 'Get-EntryReparseTag' {

    It 'returns UInt32 zero when the file attributes do not include ReparsePoint' {
        $attributes = [System.IO.File]::GetAttributes($testFile)

        $result = Get-EntryReparseTag `
            -LiteralPath $testFile `
            -Attributes $attributes

        $result | Should -Be ([uint32]0)
        $result.GetType().FullName | Should -Be 'System.UInt32'
    }

    It 'returns UInt32 zero when the directory attributes do not include ReparsePoint' {
        $attributes = [System.IO.File]::GetAttributes($targetDirectory)

        $result = Get-EntryReparseTag `
            -LiteralPath $targetDirectory `
            -Attributes $attributes

        $result | Should -Be ([uint32]0)
        $result.GetType().FullName | Should -Be 'System.UInt32'
    }

    It 'returns the native reparse tag for an existing directory junction' {
        $attributes = [System.IO.File]::GetAttributes($junctionPath)

        ($attributes -band [System.IO.FileAttributes]::ReparsePoint) |
            Should -Be ([System.IO.FileAttributes]::ReparsePoint)

        $result = Get-EntryReparseTag `
            -LiteralPath $junctionPath `
            -Attributes $attributes

        $expectedTag = [Convert]::ToUInt32('A0000003', 16)

        $result | Should -Be $expectedTag
    }
}
