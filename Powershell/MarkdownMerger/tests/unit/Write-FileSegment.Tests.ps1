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
        'Write-Utf8Text'
        'Copy-StreamChecked'
        'ConvertTo-JsonString'
        'Write-FileSegment'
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

    if (-not ('MarkdownMergerSegmentTestStream' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.IO;

public sealed class MarkdownMergerSegmentTestStream : MemoryStream
{
    public int FailOnWriteNumber { get; set; }
    public int WriteCallCount { get; private set; }
    public bool ThrowOnFlush { get; set; }
    public bool WasDisposed { get; private set; }

    public MarkdownMergerSegmentTestStream(
        int failOnWriteNumber,
        bool throwOnFlush)
    {
        FailOnWriteNumber = failOnWriteNumber;
        ThrowOnFlush = throwOnFlush;
    }

    public override void Write(byte[] buffer, int offset, int count)
    {
        WriteCallCount++;

        if (FailOnWriteNumber > 0 &&
            WriteCallCount == FailOnWriteNumber)
        {
            throw new IOException("Simulated segment write failure.");
        }

        base.Write(buffer, offset, count);
    }

    public override void Flush()
    {
        if (ThrowOnFlush)
            throw new IOException("Simulated segment flush failure.");

        base.Flush();
    }

    protected override void Dispose(bool disposing)
    {
        WasDisposed = true;
        base.Dispose(disposing);
    }
}
'@
    }

    function New-ResetTemporaryFileStream {
        param(
            [Parameter(Mandatory = $true)][string]$Path,
            [Parameter(Mandatory = $true)][string]$FailureMessage
        )

        $script:SegmentCreationCall = [pscustomobject]@{
            Path           = $Path
            FailureMessage = $FailureMessage
        }

        if ($null -ne $script:SegmentCreationException) {
            throw $script:SegmentCreationException
        }

        return $script:SegmentStream
    }

    function Assert-OwnedWorkspaceFile {
        param([Parameter(Mandatory = $true)][string]$Path)

        $script:AssertOwnedWorkspaceFilePath = $Path

        if ($null -ne $script:AssertOwnedWorkspaceFileException) {
            throw $script:AssertOwnedWorkspaceFileException
        }
    }

    function New-TestContentFile {
        param(
            [Parameter(Mandatory = $true)][AllowEmptyCollection()][byte[]]$Bytes
        )

        [System.IO.File]::WriteAllBytes(
            $script:ContentTemporaryFile,
            $Bytes
        )
    }
}

Describe 'Write-FileSegment' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.WriteFileSegment.Tests." + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)

        $script:SegmentTemporaryFile = Join-Path $script:TestRoot 'segment.tmp'
        $script:ContentTemporaryFile = Join-Path $script:TestRoot 'content.tmp'

        $script:SegmentStream = [MarkdownMergerSegmentTestStream]::new(0, $false)
        $script:SegmentCreationException = $null
        $script:AssertOwnedWorkspaceFileException = $null
        $script:SegmentCreationCall = $null
        $script:AssertOwnedWorkspaceFilePath = $null
        $script:RequestedExitCode = $null

        New-TestContentFile -Bytes ([byte[]]@())
    }

    AfterEach {
        if ($null -ne $script:SegmentStream) {
            $script:SegmentStream.Dispose()
        }

        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'creates a complete segment with metadata, content and numbered markers' {
        $relativePath = 'docs/guide "v1".md'
        $fileNumber = '000012'
        $payload = [System.Text.Encoding]::UTF8.GetBytes('A sample without a final newline.')

        New-TestContentFile -Bytes $payload

        Write-FileSegment -RelativePath $relativePath -FileNumber $fileNumber

        $actual = [System.Text.Encoding]::UTF8.GetString(
            $script:SegmentStream.ToArray()
        )

        $actual | Should -Match 'MARKDOWNMERGER - BEGIN FILE 000012'
        $actual | Should -Match 'MARKDOWNMERGER - END FILE 000012'
        $actual | Should -Match 'SOURCE: '
        $actual | Should -Match 'A sample without a final newline\.'

        $metadataLine = @(
            $actual -split "`n" | Where-Object { $_.StartsWith('SOURCE: ') }
        )[0]

        $metadata = $metadataLine.Substring('SOURCE: '.Length) |
            ConvertFrom-Json

        $metadata.path | Should -Be $relativePath

        $actual.Contains(
            "A sample without a final newline.`n`n" + ('=' * 60)
        ) | Should -BeTrue

        $script:SegmentCreationCall.Path |
            Should -Be $script:SegmentTemporaryFile

        $script:SegmentCreationCall.FailureMessage |
            Should -Be "could not create the temporary segment for: $relativePath"

        $script:AssertOwnedWorkspaceFilePath |
            Should -Be $script:ContentTemporaryFile

        $script:SegmentStream.WasDisposed | Should -BeTrue
    }

    It 'adds one newline when the staged content already ends with a newline' {
        $payload = [System.Text.Encoding]::UTF8.GetBytes("First line`n")
        New-TestContentFile -Bytes $payload

        Write-FileSegment -RelativePath 'notes.md' -FileNumber '000001'

        $actual = [System.Text.Encoding]::UTF8.GetString(
            $script:SegmentStream.ToArray()
        )

        $actual.Contains(
            "First line`n`n" + ('=' * 60)
        ) | Should -BeTrue
    }

    It 'adds two newlines when the staged content is empty' {
        Write-FileSegment -RelativePath 'empty.md' -FileNumber '000002'

        $actual = [System.Text.Encoding]::UTF8.GetString(
            $script:SegmentStream.ToArray()
        )

        $actual | Should -Match 'MARKDOWNMERGER - BEGIN FILE 000002'
        $actual | Should -Match 'MARKDOWNMERGER - END FILE 000002'

        $actual.Contains(
            "`n`n`n`n" + ('=' * 60)
        ) | Should -BeTrue

        $script:SegmentStream.WasDisposed | Should -BeTrue
    }

    It 'treats segment stream creation failures as fatal' {
        $script:SegmentCreationException = [System.IO.IOException]::new(
            'Simulated segment creation failure.'
        )

        $capturedException = $null

        try {
            Write-FileSegment -RelativePath 'notes.md' -FileNumber '000003'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'could not create the temporary segment for: notes.md. Simulated segment creation failure.'

        $script:RequestedExitCode | Should -Be 2
        $script:SegmentStream.WasDisposed | Should -BeFalse
    }

    It 'treats opening metadata write failures as fatal and disposes the segment stream' {
        $script:SegmentStream = [MarkdownMergerSegmentTestStream]::new(1, $false)

        $capturedException = $null

        try {
            Write-FileSegment -RelativePath 'notes.md' -FileNumber '000004'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'could not write the opening metadata for: notes.md'

        $script:RequestedExitCode | Should -Be 2
        $script:SegmentStream.WasDisposed | Should -BeTrue
    }

    It 'treats staged content ownership validation failures as fatal' {
        $script:AssertOwnedWorkspaceFileException = [System.IO.IOException]::new(
            'Simulated ownership validation failure.'
        )

        $capturedException = $null

        try {
            Write-FileSegment -RelativePath 'notes.md' -FileNumber '000005'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'could not reopen staged content for: notes.md'

        $script:RequestedExitCode | Should -Be 2
        $script:AssertOwnedWorkspaceFilePath |
            Should -Be $script:ContentTemporaryFile

        $script:SegmentStream.WasDisposed | Should -BeTrue
    }

    It 'treats staged content append failures as fatal and releases the content file' {
        $payload = [System.Text.Encoding]::UTF8.GetBytes('Content to append')
        New-TestContentFile -Bytes $payload

        # The four metadata writes succeed; the fifth write copies staged content.
        $script:SegmentStream = [MarkdownMergerSegmentTestStream]::new(5, $false)

        $capturedException = $null

        try {
            Write-FileSegment -RelativePath 'notes.md' -FileNumber '000006'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'could not append staged content for: notes.md'

        $script:RequestedExitCode | Should -Be 2
        $script:SegmentStream.WasDisposed | Should -BeTrue

        $exclusiveStream = [System.IO.File]::Open(
            $script:ContentTemporaryFile,
            [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::ReadWrite,
            [System.IO.FileShare]::None
        )

        $exclusiveStream.Dispose()
    }

    It 'treats segment finalization write failures as fatal' {
        $payload = [System.Text.Encoding]::UTF8.GetBytes('Content')
        New-TestContentFile -Bytes $payload

        # Four metadata writes and one content write succeed.
        $script:SegmentStream = [MarkdownMergerSegmentTestStream]::new(6, $false)

        $capturedException = $null

        try {
            Write-FileSegment -RelativePath 'notes.md' -FileNumber '000007'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'could not finish the temporary segment for: notes.md'

        $script:RequestedExitCode | Should -Be 2
        $script:SegmentStream.WasDisposed | Should -BeTrue
    }

    It 'treats segment flush failures as fatal' {
        $payload = [System.Text.Encoding]::UTF8.GetBytes('Content')
        New-TestContentFile -Bytes $payload

        $script:SegmentStream = [MarkdownMergerSegmentTestStream]::new(0, $true)

        $capturedException = $null

        try {
            Write-FileSegment -RelativePath 'notes.md' -FileNumber '000008'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'could not finish the temporary segment for: notes.md'

        $script:RequestedExitCode | Should -Be 2
        $script:SegmentStream.WasDisposed | Should -BeTrue
    }
}
