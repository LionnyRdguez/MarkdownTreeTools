Describe 'Remove-CurrentTemporaryDirectory' {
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
            'Remove-CurrentTemporaryDirectory'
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
        $script:CurrentTempDir = $null
        $script:CurrentTempFile = $null
        $script:OrphanTempDirs = [System.Collections.Generic.List[string]]::new()
        $script:TempCleanupErrors = 0

        $script:TestDirectory = Join-Path (
            $script:testRoot
        ) ([guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestDirectory)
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

    It 'Deletes the current temporary directory and clears both current references' {
        $filePath = Join-Path $script:TestDirectory 'temporary.txt'

        [System.IO.File]::WriteAllText(
            $filePath,
            'Temporary content.'
        )

        $script:CurrentTempDir = $script:TestDirectory
        $script:CurrentTempFile = $filePath

        Remove-CurrentTemporaryDirectory

        Test-Path -LiteralPath $script:TestDirectory |
            Should -BeFalse

        $script:CurrentTempDir | Should -BeNullOrEmpty
        $script:CurrentTempFile | Should -BeNullOrEmpty
        $script:OrphanTempDirs.Count | Should -Be 0
    }

    It 'Clears current references when there is no active temporary directory' {
        $script:CurrentTempDir = $null
        $script:CurrentTempFile = 'previous-temporary-file.txt'

        Remove-CurrentTemporaryDirectory

        $script:CurrentTempDir | Should -BeNullOrEmpty
        $script:CurrentTempFile | Should -BeNullOrEmpty
        $script:OrphanTempDirs.Count | Should -Be 0
    }

    It 'Registers the directory as an orphan when cleanup fails' {
        $filePath = Join-Path $script:TestDirectory 'locked.txt'

        [System.IO.File]::WriteAllText(
            $filePath,
            'This file will remain locked during cleanup.'
        )

        $stream = [System.IO.File]::Open(
            $filePath,
            [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::Read,
            [System.IO.FileShare]::None
        )

        $script:CurrentTempDir = $script:TestDirectory
        $script:CurrentTempFile = $filePath

        try {
            Remove-CurrentTemporaryDirectory

            $script:CurrentTempDir | Should -BeNullOrEmpty
            $script:CurrentTempFile | Should -BeNullOrEmpty

            $script:OrphanTempDirs.Count | Should -Be 1
            $script:OrphanTempDirs[0] |
                Should -Be $script:TestDirectory
        }
        finally {
            $stream.Dispose()
        }
    }

    It 'Does not register an orphan when the current directory is removed successfully' {
        $script:CurrentTempDir = $script:TestDirectory
        $script:CurrentTempFile = 'temporary.txt'

        Remove-CurrentTemporaryDirectory

        Test-Path -LiteralPath $script:TestDirectory |
            Should -BeFalse

        $script:OrphanTempDirs.Count | Should -Be 0
        $script:CurrentTempDir | Should -BeNullOrEmpty
        $script:CurrentTempFile | Should -BeNullOrEmpty
    }
}
