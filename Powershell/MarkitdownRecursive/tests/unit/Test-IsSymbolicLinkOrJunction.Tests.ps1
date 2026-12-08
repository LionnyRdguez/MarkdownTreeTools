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

    # Load the functions required by the test.
    $functionNames = @(
        'Get-EntryReparseTag',
        'Initialize-NativeDirectoryHelper',
        'Test-IsSymbolicLinkOrJunction'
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

    # Initialize the native helper used to retrieve reparse tags.
    Initialize-NativeDirectoryHelper

    # Create isolated filesystem fixtures.
    $testRoot = Join-Path ([System.IO.Path]::GetTempPath()) (
        'MarkitdownRecursive-TestSymbolicLinkOrJunction-' +
        [guid]::NewGuid().ToString('N')
    )

    $null = New-Item -ItemType Directory -Path $testRoot

    $regularFile = Join-Path $testRoot 'document.txt'
    $regularDirectory = Join-Path $testRoot 'regular-directory'
    $targetDirectory = Join-Path $testRoot 'target-directory'
    $junctionPath = Join-Path $testRoot 'junction'
    $symbolicLinkPath = Join-Path $testRoot 'symbolic-link'

    $null = New-Item -ItemType File -Path $regularFile
    $null = New-Item -ItemType Directory -Path $regularDirectory
    $null = New-Item -ItemType Directory -Path $targetDirectory

    # Create a directory junction.
    New-Item -ItemType Junction -Path $junctionPath -Target $targetDirectory -ErrorAction Stop |
        Out-Null

    # Attempt to create a directory symbolic link.
    # Some Windows environments require Developer Mode or elevated privileges.
    $script:symbolicLinkCreated = $false

    try {
        New-Item -ItemType SymbolicLink -Path $symbolicLinkPath -Target $targetDirectory -ErrorAction Stop |
            Out-Null

        $script:symbolicLinkCreated = $true
    }
    catch {
        Write-Warning "Directory symbolic link could not be created. Its test will be skipped. Reason: $($_.Exception.Message)"
    }
}

AfterAll {
    if (Test-Path -LiteralPath $junctionPath) {
        Remove-Item -LiteralPath $junctionPath -Force
    }

    if ($symbolicLinkCreated -and (Test-Path -LiteralPath $symbolicLinkPath)) {
        Remove-Item -LiteralPath $symbolicLinkPath -Force
    }

    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}

Describe 'Test-IsSymbolicLinkOrJunction' {

    It 'returns false for a regular file' {
        $attributes = [System.IO.File]::GetAttributes($regularFile)

        $result = Test-IsSymbolicLinkOrJunction `
            -LiteralPath $regularFile `
            -Attributes $attributes

        $result | Should -Be $false
    }

    It 'returns false for a regular directory' {
        $attributes = [System.IO.File]::GetAttributes($regularDirectory)

        $result = Test-IsSymbolicLinkOrJunction `
            -LiteralPath $regularDirectory `
            -Attributes $attributes

        $result | Should -Be $false
    }

    It 'returns true for an existing directory junction' {
        $attributes = [System.IO.File]::GetAttributes($junctionPath)

        $result = Test-IsSymbolicLinkOrJunction `
            -LiteralPath $junctionPath `
            -Attributes $attributes

        $result | Should -Be $true
    }

    It 'returns true for an existing directory symbolic link' -Skip:(-not $symbolicLinkCreated) {
        $attributes = [System.IO.File]::GetAttributes($symbolicLinkPath)

        $result = Test-IsSymbolicLinkOrJunction `
            -LiteralPath $symbolicLinkPath `
            -Attributes $attributes

        $result | Should -Be $true
    }
}
