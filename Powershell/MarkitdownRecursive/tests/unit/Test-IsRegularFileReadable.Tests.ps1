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

    $functionAst = $ast.FindAll(
        {
            param($node)
            $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
            $node.Name -eq 'Test-IsRegularFileReadable'
        },
        $true
    ) | Select-Object -First 1

    if ($null -eq $functionAst) {
        throw 'Test-IsRegularFileReadable was not found.'
    }

    Invoke-Expression $functionAst.Extent.Text

    $testDirectory = Join-Path (
        [System.IO.Path]::GetTempPath()
    ) ("MarkitdownRecursive-" + [guid]::NewGuid().ToString('N'))

    [void][System.IO.Directory]::CreateDirectory($testDirectory)

    $script:readableFilePath = Join-Path $testDirectory 'readable.txt'
    $script:missingFilePath = Join-Path $testDirectory 'missing.txt'

    [System.IO.File]::WriteAllText(
        $script:readableFilePath,
        'Test content'
    )
}

AfterAll {
    if (Test-Path -LiteralPath $testDirectory) {
        Remove-Item -LiteralPath $testDirectory -Recurse -Force
    }
}

Describe 'Test-IsRegularFileReadable' {
    It 'Returns true for an existing readable file' {
        Test-IsRegularFileReadable -LiteralPath $script:readableFilePath |
            Should -BeTrue
    }

    It 'Returns false for a nonexistent file' {
        Test-IsRegularFileReadable -LiteralPath $script:missingFilePath |
            Should -BeFalse
    }

    It 'Returns false when the path points to a directory' {
        Test-IsRegularFileReadable -LiteralPath $testDirectory |
            Should -BeFalse
    }

    It 'Returns true when another process opens the file with compatible sharing' {
        $stream = [System.IO.File]::Open(
            $script:readableFilePath,
            [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::ReadWrite,
            [System.IO.FileShare]::ReadWrite
        )

        try {
            Test-IsRegularFileReadable -LiteralPath $script:readableFilePath |
                Should -BeTrue
        }
        finally {
            $stream.Dispose()
        }
    }

    It 'Returns false when another process denies shared access' {
        $stream = [System.IO.File]::Open(
            $script:readableFilePath,
            [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::ReadWrite,
            [System.IO.FileShare]::None
        )

        try {
            Test-IsRegularFileReadable -LiteralPath $script:readableFilePath |
                Should -BeFalse
        }
        finally {
            $stream.Dispose()
        }
    }
}
