Describe 'Initialize-DestinationDirectory' {
    BeforeAll {
        $scriptPath = [System.IO.Path]::GetFullPath(
            (Join-Path $PSScriptRoot '..\..\MarkitdownRecursive.ps1')
        )

        $tokens = $null
        $parseErrors = $null

        $ast = [System.Management.Automation.Language.Parser]::ParseFile(
            $scriptPath,
            [ref]$tokens,
            [ref]$parseErrors
        )

        if ($parseErrors.Count -gt 0) {
            throw 'MarkitdownRecursive.ps1 contains syntax errors.'
        }

        $functionsToLoad = @(
            'Get-ExistingPathItem'
            'Get-EntryReparseTag'
            'Test-IsSymbolicLinkOrJunction'
            'Initialize-NativeDirectoryHelper'
            'Initialize-DestinationDirectory'
        )

        foreach ($functionName in $functionsToLoad) {
            $functionAst = $ast.FindAll(
                {
                    param($node)
                    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
                    $node.Name -eq $functionName
                },
                $true
            ) | Select-Object -First 1

            if ($null -eq $functionAst) {
                throw "Function '$functionName' was not found."
            }

            Invoke-Expression $functionAst.Extent.Text
        }

        Initialize-NativeDirectoryHelper

        $script:testRoot = Join-Path (
            [System.IO.Path]::GetTempPath()
        ) ("MarkitdownRecursive-" + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:testRoot)
    }

    BeforeEach {
        $script:SourceDir = Join-Path $script:testRoot 'Source'
        $script:OutputRoot = Join-Path $script:testRoot 'Output'

        # Ensure every test starts with an isolated directory structure.
        foreach ($directory in @($script:SourceDir, $script:OutputRoot)) {
            if (Test-Path -LiteralPath $directory) {
                Remove-Item -LiteralPath $directory -Recurse -Force
            }
        }

        [void][System.IO.Directory]::CreateDirectory($script:SourceDir)
        [void][System.IO.Directory]::CreateDirectory($script:OutputRoot)
    }

    AfterAll {
        if (Test-Path -LiteralPath $script:testRoot) {
            Remove-Item -LiteralPath $script:testRoot -Recurse -Force
        }
    }

    It 'Returns the output root when the source directory is the source root' {
        $result = Initialize-DestinationDirectory `
            -SourceDirectory $script:SourceDir

        $result | Should -Be $script:OutputRoot
    }

    It 'Creates the destination directory for a direct source subdirectory' {
        $sourceChild = Join-Path $script:SourceDir 'Documents'

        $result = Initialize-DestinationDirectory `
            -SourceDirectory $sourceChild

        $expectedDestination = Join-Path $script:OutputRoot 'Documents Markdown'

        $result | Should -Be $expectedDestination
        Test-Path -LiteralPath $expectedDestination -PathType Container |
            Should -BeTrue
    }

    It 'Creates the destination structure for nested source directories' {
        $sourceChild = Join-Path $script:SourceDir 'Documents\Reports'

        $result = Initialize-DestinationDirectory `
            -SourceDirectory $sourceChild

        $expectedDestination = Join-Path (
            (Join-Path $script:OutputRoot 'Documents Markdown')
        ) 'Reports Markdown'

        $result | Should -Be $expectedDestination
        Test-Path -LiteralPath $expectedDestination -PathType Container |
            Should -BeTrue
    }

    It 'Returns null when the source directory is outside the source root' {
        $externalSource = Join-Path $script:testRoot 'External'

        [void][System.IO.Directory]::CreateDirectory($externalSource)

        $result = Initialize-DestinationDirectory `
            -SourceDirectory $externalSource

        $result | Should -BeNullOrEmpty
    }

    It 'Returns null when the source path only shares the source root prefix' {
        $externalSource = $script:SourceDir + '-External'

        [void][System.IO.Directory]::CreateDirectory($externalSource)

        $result = Initialize-DestinationDirectory `
            -SourceDirectory $externalSource

        $result | Should -BeNullOrEmpty
    }

    It 'Returns null when the output root does not exist' {
        $script:OutputRoot = Join-Path $script:testRoot 'MissingOutput'

        $result = Initialize-DestinationDirectory `
            -SourceDirectory $script:SourceDir

        $result | Should -BeNullOrEmpty
    }

    It 'Returns null when an intermediate destination path is a file' {
        $sourceChild = Join-Path $script:SourceDir 'Documents'
        $destinationChild = Join-Path $script:OutputRoot 'Documents Markdown'

        [System.IO.File]::WriteAllText(
            $destinationChild,
            'This path is a file.'
        )

        $result = Initialize-DestinationDirectory `
            -SourceDirectory $sourceChild

        $result | Should -BeNullOrEmpty
    }

    It 'Returns null when an intermediate destination path is a junction' {
        $sourceChild = Join-Path $script:SourceDir 'Documents'
        $destinationChild = Join-Path $script:OutputRoot 'Documents Markdown'
        $junctionTarget = Join-Path $script:testRoot 'JunctionTarget'

        [void][System.IO.Directory]::CreateDirectory($junctionTarget)

        New-Item -ItemType Junction `
            -Path $destinationChild `
            -Target $junctionTarget |
            Out-Null

        $result = Initialize-DestinationDirectory `
            -SourceDirectory $sourceChild

        $result | Should -BeNullOrEmpty
    }
}
