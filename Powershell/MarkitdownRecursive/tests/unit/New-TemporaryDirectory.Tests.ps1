Describe 'New-TemporaryDirectory' {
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
            'Write-ErrorLine'
            'Get-ExistingPathItem'
            'Initialize-NativeDirectoryHelper'
            'Remove-TemporaryEntry'
            'Remove-TemporaryDirectory'
            'New-TemporaryDirectory'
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
        $script:ParentDirectory = Join-Path $script:testRoot 'Parent'

        if (Test-Path -LiteralPath $script:ParentDirectory) {
            Remove-Item -LiteralPath $script:ParentDirectory -Recurse -Force
        }

        [void][System.IO.Directory]::CreateDirectory($script:ParentDirectory)

        $script:CurrentTempDir = $null
        $script:LastTempDirectoryError = 'Previous error'
        $script:OrphanTempDirs = [System.Collections.Generic.List[string]]::new()
        $script:TempCleanupErrors = 0
    }

    AfterAll {
        if (Test-Path -LiteralPath $script:testRoot) {
            Remove-Item -LiteralPath $script:testRoot -Recurse -Force
        }
    }

    It 'Creates a temporary directory inside the specified parent directory' {
        $result = New-TemporaryDirectory `
            -ParentDirectory $script:ParentDirectory

        $result | Should -Not -BeNullOrEmpty
        $result | Should -Be $script:CurrentTempDir

        Test-Path -LiteralPath $result -PathType Container |
            Should -BeTrue

        [System.IO.Path]::GetDirectoryName($result) |
            Should -Be $script:ParentDirectory

        [System.IO.Path]::GetFileName($result) |
            Should -Match '^\.markitdown\.[0-9a-f]{32}$'

        $script:LastTempDirectoryError | Should -BeNullOrEmpty
    }

    It 'Creates different directory names on successive calls' {
        $firstResult = New-TemporaryDirectory `
            -ParentDirectory $script:ParentDirectory

        $secondResult = New-TemporaryDirectory `
            -ParentDirectory $script:ParentDirectory

        $firstResult | Should -Not -BeNullOrEmpty
        $secondResult | Should -Not -BeNullOrEmpty
        $secondResult | Should -Not -Be $firstResult

        Test-Path -LiteralPath $firstResult -PathType Container |
            Should -BeTrue

        Test-Path -LiteralPath $secondResult -PathType Container |
            Should -BeTrue

        $script:CurrentTempDir | Should -Be $secondResult
    }

    It 'Returns null and records an error when the parent directory does not exist' {
        $missingParent = Join-Path $script:testRoot 'MissingParent'

        $result = New-TemporaryDirectory `
            -ParentDirectory $missingParent

        $result | Should -BeNullOrEmpty
        $script:LastTempDirectoryError | Should -Not -BeNullOrEmpty
        $script:CurrentTempDir | Should -BeNullOrEmpty
    }

    It 'Returns null and records an error when the parent path is a file' {
        $parentFile = Join-Path $script:testRoot 'ParentFile'

        [System.IO.File]::WriteAllText(
            $parentFile,
            'This path is a file.'
        )

        $result = New-TemporaryDirectory `
            -ParentDirectory $parentFile

        $result | Should -BeNullOrEmpty
        $script:LastTempDirectoryError | Should -Not -BeNullOrEmpty
        $script:CurrentTempDir | Should -BeNullOrEmpty
    }
}
