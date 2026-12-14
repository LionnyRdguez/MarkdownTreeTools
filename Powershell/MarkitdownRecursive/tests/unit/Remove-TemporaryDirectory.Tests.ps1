Describe 'Remove-TemporaryDirectory' {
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
            'Remove-TemporaryEntry'
            'Remove-TemporaryDirectory'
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

        $script:testRoot = Join-Path (
            [System.IO.Path]::GetTempPath()
        ) ("MarkitdownRecursive-" + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:testRoot)
    }

    BeforeEach {
        $script:TestDirectory = Join-Path (
            $script:testRoot
        ) ([guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestDirectory)

        $script:TempCleanupErrors = 0
    }

    AfterEach {
        if (Test-Path -LiteralPath $script:TestDirectory) {
            Remove-Item -LiteralPath $script:TestDirectory -Recurse -Force
        }
    }

    AfterAll {
        if (Test-Path -LiteralPath $script:testRoot) {
            Remove-Item -LiteralPath $script:testRoot -Recurse -Force
        }
    }

    It 'Successfully removes a temporary directory and its contents' {
        $nestedDirectory = Join-Path $script:TestDirectory 'Nested'
        $filePath = Join-Path $nestedDirectory 'temporary.txt'

        [void][System.IO.Directory]::CreateDirectory($nestedDirectory)

        [System.IO.File]::WriteAllText(
            $filePath,
            'Temporary content.'
        )

        $result = Remove-TemporaryDirectory `
            -DirectoryPath $script:TestDirectory

        $result | Should -BeTrue
        Test-Path -LiteralPath $script:TestDirectory | Should -BeFalse
        $script:TempCleanupErrors | Should -Be 0
    }

    It 'Returns true when the temporary directory does not exist' {
        $missingDirectory = Join-Path $script:testRoot 'Missing'

        $result = Remove-TemporaryDirectory `
            -DirectoryPath $missingDirectory

        $result | Should -BeTrue
        $script:TempCleanupErrors | Should -Be 0
    }

    It 'Returns false and records an error when the path is a file' {
        $filePath = Join-Path $script:testRoot 'NotADirectory'

        [System.IO.File]::WriteAllText(
            $filePath,
            'This is a file.'
        )

        $result = Remove-TemporaryDirectory `
            -DirectoryPath $filePath

        $result | Should -BeFalse
        Test-Path -LiteralPath $filePath -PathType Leaf |
            Should -BeTrue
        $script:TempCleanupErrors | Should -Be 1
    }

    It 'Does not increment the cleanup error counter again during a successful retry' {
        $filePath = Join-Path $script:TestDirectory 'locked.txt'

        [System.IO.File]::WriteAllText(
            $filePath,
            'This file will be temporarily locked.'
        )

        $stream = [System.IO.File]::Open(
            $filePath,
            [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::Read,
            [System.IO.FileShare]::None
        )

        try {
            $firstResult = Remove-TemporaryDirectory `
                -DirectoryPath $script:TestDirectory

            $firstResult | Should -BeFalse
            $script:TempCleanupErrors | Should -Be 1
            Test-Path -LiteralPath $script:TestDirectory |
                Should -BeTrue
        }
        finally {
            $stream.Dispose()
        }

        $retryResult = Remove-TemporaryDirectory `
            -DirectoryPath $script:TestDirectory `
            -Retry

        $retryResult | Should -BeTrue
        Test-Path -LiteralPath $script:TestDirectory |
            Should -BeFalse
        $script:TempCleanupErrors | Should -Be 1
    }
}
