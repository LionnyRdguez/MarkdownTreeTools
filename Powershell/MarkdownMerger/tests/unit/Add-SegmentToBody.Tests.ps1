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
        'Copy-StreamChecked'
        'Add-SegmentToBody'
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

    function Assert-OwnedWorkspaceFile {
        param([Parameter(Mandatory = $true)][string]$Path)

        $script:AssertOwnedWorkspaceFilePath = $Path

        if ($null -ne $script:AssertOwnedWorkspaceFileException) {
            throw $script:AssertOwnedWorkspaceFileException
        }
    }

    function New-TestSegmentFile {
        param(
            [Parameter(Mandatory = $true)][AllowEmptyCollection()][byte[]]$Bytes
        )

        [System.IO.File]::WriteAllBytes(
            $script:SegmentTemporaryFile,
            $Bytes
        )
    }
}

Describe 'Add-SegmentToBody' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.AddSegmentToBody.Tests." + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)

        $script:SegmentTemporaryFile = Join-Path $script:TestRoot 'segment.tmp'
        $script:RequestedExitCode = $null
        $script:AssertOwnedWorkspaceFilePath = $null
        $script:AssertOwnedWorkspaceFileException = $null
    }

    AfterEach {
        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'copies the complete segment into the body stream' {
        $payload = [System.Text.Encoding]::UTF8.GetBytes('Combined Markdown content')
        New-TestSegmentFile -Bytes $payload

        $bodyStream = [System.IO.MemoryStream]::new()

        try {
            Add-SegmentToBody -BodyStream $bodyStream

            [Convert]::ToBase64String($bodyStream.ToArray()) |
                Should -Be ([Convert]::ToBase64String($payload))

            $script:AssertOwnedWorkspaceFilePath |
                Should -Be $script:SegmentTemporaryFile

            $script:RequestedExitCode | Should -BeNullOrEmpty

            $exclusiveStream = [System.IO.File]::Open(
                $script:SegmentTemporaryFile,
                [System.IO.FileMode]::Open,
                [System.IO.FileAccess]::ReadWrite,
                [System.IO.FileShare]::None
            )

            $exclusiveStream.Dispose()
        }
        finally {
            $bodyStream.Dispose()
        }
    }

    It 'appends the segment after content already present in the body' {
        $prefix = [System.Text.Encoding]::UTF8.GetBytes('Existing body content')
        $payload = [System.Text.Encoding]::UTF8.GetBytes('Appended segment')

        New-TestSegmentFile -Bytes $payload

        $bodyStream = [System.IO.MemoryStream]::new()

        try {
            $bodyStream.Write($prefix, 0, $prefix.Length)

            Add-SegmentToBody -BodyStream $bodyStream

            $expected = [byte[]]($prefix + $payload)

            [Convert]::ToBase64String($bodyStream.ToArray()) |
                Should -Be ([Convert]::ToBase64String($expected))

            $script:RequestedExitCode | Should -BeNullOrEmpty
        }
        finally {
            $bodyStream.Dispose()
        }
    }

    It 'leaves the body unchanged when the segment file is empty' {
        New-TestSegmentFile -Bytes ([byte[]]@())

        $prefix = [System.Text.Encoding]::UTF8.GetBytes('Existing content')
        $bodyStream = [System.IO.MemoryStream]::new()

        try {
            $bodyStream.Write($prefix, 0, $prefix.Length)

            Add-SegmentToBody -BodyStream $bodyStream

            [System.Text.Encoding]::UTF8.GetString($bodyStream.ToArray()) |
                Should -Be 'Existing content'

            $script:RequestedExitCode | Should -BeNullOrEmpty
        }
        finally {
            $bodyStream.Dispose()
        }
    }

    It 'treats workspace ownership validation failures as fatal' {
        $script:AssertOwnedWorkspaceFileException = [System.IO.IOException]::new(
            'Simulated ownership validation failure.'
        )

        $bodyStream = [System.IO.MemoryStream]::new()
        $capturedException = $null

        try {
            try {
                Add-SegmentToBody -BodyStream $bodyStream
            }
            catch {
                $capturedException = $_.Exception.GetBaseException()
            }

            $capturedException | Should -Not -BeNullOrEmpty
            $capturedException.Message |
                Should -Be 'could not append a completed file segment to the combined body: Simulated ownership validation failure.'

            $script:RequestedExitCode | Should -Be 2
            $script:AssertOwnedWorkspaceFilePath |
                Should -Be $script:SegmentTemporaryFile
        }
        finally {
            $bodyStream.Dispose()
        }
    }

    It 'treats a missing segment file as a fatal error' {
        $bodyStream = [System.IO.MemoryStream]::new()
        $capturedException = $null

        try {
            try {
                Add-SegmentToBody -BodyStream $bodyStream
            }
            catch {
                $capturedException = $_.Exception.GetBaseException()
            }

            $capturedException | Should -Not -BeNullOrEmpty
            $capturedException.Message |
                Should -Match '^could not append a completed file segment to the combined body:'

            $script:RequestedExitCode | Should -Be 2
        }
        finally {
            $bodyStream.Dispose()
        }
    }

    It 'treats body stream write failures as fatal and releases the segment file' {
        $payload = [System.Text.Encoding]::UTF8.GetBytes('Content')
        New-TestSegmentFile -Bytes $payload

        $bodyStream = [System.IO.MemoryStream]::new()
        $bodyStream.Dispose()

        $capturedException = $null

        try {
            try {
                Add-SegmentToBody -BodyStream $bodyStream
            }
            catch {
                $capturedException = $_.Exception.GetBaseException()
            }

            $capturedException | Should -Not -BeNullOrEmpty
            $capturedException.Message |
                Should -Be 'could not append a completed file segment to the combined body.'

            $script:RequestedExitCode | Should -Be 2

            $exclusiveStream = [System.IO.File]::Open(
                $script:SegmentTemporaryFile,
                [System.IO.FileMode]::Open,
                [System.IO.FileAccess]::ReadWrite,
                [System.IO.FileShare]::None
            )

            $exclusiveStream.Dispose()
        }
        finally {
            $bodyStream.Dispose()
        }
    }

    It 'preserves an existing exit code when workspace validation fails' {
        $script:RequestedExitCode = 1
        $script:AssertOwnedWorkspaceFileException = [System.IO.IOException]::new(
            'Previous operation failed.'
        )

        $bodyStream = [System.IO.MemoryStream]::new()
        $capturedException = $null

        try {
            try {
                Add-SegmentToBody -BodyStream $bodyStream
            }
            catch {
                $capturedException = $_.Exception.GetBaseException()
            }

            $capturedException | Should -Not -BeNullOrEmpty
            $capturedException.Message | Should -Be 'Previous operation failed.'
            $script:RequestedExitCode | Should -Be 1
        }
        finally {
            $bodyStream.Dispose()
        }
    }
}
