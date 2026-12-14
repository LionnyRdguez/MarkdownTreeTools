BeforeAll {
    $scriptPath = 'C:\Users\LIONNY\Scripts\MarkdownMerger.ps1'

    if (-not (Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
        throw "MarkdownMerger.ps1 was not found: $scriptPath"
    }

    $tokens = $null
    $parseErrors = $null

    $ast = [System.Management.Automation.Language.Parser]::ParseFile(
        $scriptPath,
        [ref]$tokens,
        [ref]$parseErrors
    )

    if ($parseErrors.Count -gt 0) {
        throw 'MarkdownMerger.ps1 contains syntax errors.'
    }

    $functionNames = @(
        'Stop-Merger'
        'ConvertTo-JsonString'
        'Add-WarningRecord'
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

    $script:Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

    function Assert-OwnedWorkspaceFile {
        param([Parameter(Mandatory = $true)][string]$Path)

        $script:AssertOwnedWorkspaceFilePath = $Path

        if ($script:OwnershipValidationFails) {
            Stop-Merger -Code 2 -Message 'Simulated workspace ownership validation failure.'
        }
    }
}

Describe 'Add-WarningRecord' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.AddWarningRecord.Tests." + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)

        $script:WarningsTemporaryFile = Join-Path $script:TestRoot 'warnings.jsonl'
        $script:WarningCount = 0
        $script:RequestedExitCode = $null
        $script:OwnershipValidationFails = $false
        $script:AssertOwnedWorkspaceFilePath = $null
    }

    AfterEach {
        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'writes a valid JSONL record and increments the warning count' {
        $message = 'Access denied for "Café" on line 2.' + "`n" + 'Permission required.'

        Add-WarningRecord `
            -RelativePath 'docs/guide.md' `
            -ProblemType 'file-unreadable' `
            -Message $message

        $lines = [System.IO.File]::ReadAllLines(
            $script:WarningsTemporaryFile,
            $script:Utf8NoBom
        )

        $lines.Count | Should -Be 1

        $record = $lines[0] | ConvertFrom-Json

        $record.path | Should -Be 'docs/guide.md'
        $record.type | Should -Be 'file-unreadable'
        $record.message | Should -Be $message

        $script:WarningCount | Should -Be 1
        $script:RequestedExitCode | Should -BeNullOrEmpty
        $script:AssertOwnedWorkspaceFilePath |
            Should -Be $script:WarningsTemporaryFile
    }

    It 'appends records without replacing previous warnings' {
        Add-WarningRecord `
            -RelativePath 'first.md' `
            -ProblemType 'file-read-error' `
            -Message 'First warning.'

        Add-WarningRecord `
            -RelativePath 'second.md' `
            -ProblemType 'file-disappeared' `
            -Message 'Second warning.'

        $lines = [System.IO.File]::ReadAllLines(
            $script:WarningsTemporaryFile,
            $script:Utf8NoBom
        )

        $lines.Count | Should -Be 2

        ($lines[0] | ConvertFrom-Json).path | Should -Be 'first.md'
        ($lines[1] | ConvertFrom-Json).path | Should -Be 'second.md'

        $script:WarningCount | Should -Be 2
    }

    It 'writes the warning log as UTF-8 without a byte order mark' {
        Add-WarningRecord `
            -RelativePath 'café/雪.md' `
            -ProblemType 'file-read-error' `
            -Message 'Información no disponible: mañana.'

        $bytes = [System.IO.File]::ReadAllBytes($script:WarningsTemporaryFile)

        $bytes.Length | Should -BeGreaterThan 3

        $hasBom = (
            $bytes[0] -eq 0xEF -and
            $bytes[1] -eq 0xBB -and
            $bytes[2] -eq 0xBF
        )

        $hasBom | Should -BeFalse

        $content = $script:Utf8NoBom.GetString($bytes)
        $content | Should -Match 'café/雪\.md'
        $content | Should -Match 'Información no disponible'
    }

    It 'fails with exit code 2 when the warning log was not initialized' {
        $script:WarningsTemporaryFile = ''

        $capturedException = $null

        try {
            Add-WarningRecord `
                -RelativePath 'notes.md' `
                -ProblemType 'file-read-error' `
                -Message 'Read failed.'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message | Should -Be 'the warning log was not initialized.'

        $script:RequestedExitCode | Should -Be 2
        $script:WarningCount | Should -Be 0
        $script:AssertOwnedWorkspaceFilePath | Should -BeNullOrEmpty
    }

    It 'fails with exit code 2 when workspace ownership validation fails' {
        $script:OwnershipValidationFails = $true

        $capturedException = $null

        try {
            Add-WarningRecord `
                -RelativePath 'notes.md' `
                -ProblemType 'file-read-error' `
                -Message 'Read failed.'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'Simulated workspace ownership validation failure.'

        $script:RequestedExitCode | Should -Be 2
        $script:WarningCount | Should -Be 0
        $script:AssertOwnedWorkspaceFilePath |
            Should -Be $script:WarningsTemporaryFile
    }

    It 'fails with exit code 2 when appending the warning record fails' {
        $script:WarningsTemporaryFile = $script:TestRoot

        $capturedException = $null

        try {
            Add-WarningRecord `
                -RelativePath 'notes.md' `
                -ProblemType 'file-read-error' `
                -Message 'Read failed.'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Match "^could not record a collection warning for 'notes\.md':"

        $script:RequestedExitCode | Should -Be 2
        $script:WarningCount | Should -Be 0
    }

    It 'does not increment the count when ownership validation fails' {
        $script:OwnershipValidationFails = $true

        try {
            Add-WarningRecord `
                -RelativePath 'docs/file.md' `
                -ProblemType 'file-unreadable' `
                -Message 'Access denied.'
        }
        catch {
            # The previous test verifies the exact failure.
        }

        $script:WarningCount | Should -Be 0
        (Test-Path -LiteralPath $script:WarningsTemporaryFile) |
            Should -BeFalse
    }

    It 'increments the count once for each successfully appended record' {
        1..5 | ForEach-Object {
            Add-WarningRecord `
                -RelativePath "file-$_.md" `
                -ProblemType 'file-read-error' `
                -Message "Warning number $_."
        }

        $script:WarningCount | Should -Be 5

        $lines = [System.IO.File]::ReadAllLines(
            $script:WarningsTemporaryFile,
            $script:Utf8NoBom
        )

        $lines.Count | Should -Be 5
    }
}
