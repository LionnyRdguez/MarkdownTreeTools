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
        'Get-RelativePath'
        'ConvertTo-RelativePathMessage'
        'Write-TemporaryFileContent'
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

    if (-not ('MarkdownMergerTemporaryTestStream' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.IO;

public sealed class MarkdownMergerTemporaryTestStream : MemoryStream
{
    private readonly bool _throwOnWrite;
    private readonly bool _throwOnFlush;

    public bool WasFlushed { get; private set; }
    public bool WasDisposed { get; private set; }
    public int WriteCallCount { get; private set; }

    public MarkdownMergerTemporaryTestStream(bool throwOnWrite, bool throwOnFlush)
    {
        _throwOnWrite = throwOnWrite;
        _throwOnFlush = throwOnFlush;
    }

    public override void Write(byte[] buffer, int offset, int count)
    {
        WriteCallCount++;

        if (_throwOnWrite)
            throw new IOException("Simulated staging write failure.");

        base.Write(buffer, offset, count);
    }

    public override void Flush()
    {
        if (_throwOnFlush)
            throw new IOException("Simulated staging flush failure.");

        WasFlushed = true;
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

        $script:NewTemporaryStreamCall = [pscustomobject]@{
            Path           = $Path
            FailureMessage = $FailureMessage
        }

        if ($null -ne $script:NewTemporaryStreamException) {
            throw $script:NewTemporaryStreamException
        }

        return $script:TestContentStream
    }

    function New-TestSourceFile {
        param(
            [Parameter(Mandatory = $true)][AllowEmptyCollection()][byte[]]$Bytes,
            [string]$Name = 'input.md'
        )

        $path = Join-Path $script:SourceDirectory $Name
        [System.IO.File]::WriteAllBytes($path, $Bytes)

        return $path
    }
}

Describe 'Write-TemporaryFileContent' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.WriteTemporaryFileContent.Tests." + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)

        $script:SourceDirectory = $script:TestRoot
        $script:ContentTemporaryFile = Join-Path $script:TestRoot 'content.tmp'
        $script:RequestedExitCode = $null

        $script:NewTemporaryStreamCall = $null
        $script:NewTemporaryStreamException = $null

        $script:TestContentStream = [MarkdownMergerTemporaryTestStream]::new($false, $false)
    }

    AfterEach {
        if ($null -ne $script:TestContentStream) {
            $script:TestContentStream.Dispose()
        }

        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'copies source bytes to temporary storage and flushes the stream' {
        $payload = [byte[]]::new(150000)

        for ($index = 0; $index -lt $payload.Length; $index++) {
            $payload[$index] = [byte]($index % 251)
        }

        $sourceFile = New-TestSourceFile -Bytes $payload
        $result = Write-TemporaryFileContent -SourceFile $sourceFile

        $result.Success | Should -BeTrue
        $result.Type | Should -Be ''
        $result.Message | Should -Be ''
        $result.Detail | Should -Be ''

        [Convert]::ToBase64String($script:TestContentStream.ToArray()) |
            Should -Be ([Convert]::ToBase64String($payload))

        $script:TestContentStream.WriteCallCount | Should -BeGreaterThan 1
        $script:TestContentStream.WasFlushed | Should -BeTrue
        $script:TestContentStream.WasDisposed | Should -BeTrue

        $script:NewTemporaryStreamCall.Path |
            Should -Be $script:ContentTemporaryFile

        $script:NewTemporaryStreamCall.FailureMessage |
            Should -Be 'a temporary-storage write failed while staging: input.md'
    }

    It 'handles an empty source file successfully' {
        $sourceFile = New-TestSourceFile -Bytes ([byte[]]@())

        $result = Write-TemporaryFileContent -SourceFile $sourceFile

        $result.Success | Should -BeTrue
        $script:TestContentStream.ToArray().Length | Should -Be 0
        $script:TestContentStream.WasFlushed | Should -BeTrue
        $script:TestContentStream.WasDisposed | Should -BeTrue
    }

    It 'classifies a missing source file as file-disappeared' {
        $sourceFile = Join-Path $script:SourceDirectory 'missing.md'

        $result = Write-TemporaryFileContent -SourceFile $sourceFile

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'file-disappeared'
        $result.Message | Should -Be 'The file disappeared after the initial search.'
        $result.Detail | Should -Not -Match ([regex]::Escape($script:SourceDirectory))

        $script:NewTemporaryStreamCall | Should -BeNullOrEmpty
    }

    It 'classifies a missing parent directory as file-disappeared' {
        $missingDirectory = Join-Path $script:SourceDirectory 'missing'
        $sourceFile = Join-Path $missingDirectory 'input.md'

        $result = Write-TemporaryFileContent -SourceFile $sourceFile

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'file-disappeared'
        $script:NewTemporaryStreamCall | Should -BeNullOrEmpty
    }

    It 'classifies a directory supplied as a source file as file-unreadable' {
        $sourceDirectory = Join-Path $script:SourceDirectory 'subdirectory'
        [void][System.IO.Directory]::CreateDirectory($sourceDirectory)

        $result = Write-TemporaryFileContent -SourceFile $sourceDirectory

        $result.Success | Should -BeFalse
        $result.Type | Should -Be 'file-unreadable'
        $result.Message | Should -Be 'The file is not readable in the current session.'
        $result.Detail | Should -Not -Match ([regex]::Escape($script:SourceDirectory))

        $script:NewTemporaryStreamCall | Should -BeNullOrEmpty
    }

    It 'classifies a source file locked by another process as file-read-error' {
        $sourceFile = New-TestSourceFile -Bytes ([System.Text.Encoding]::UTF8.GetBytes('Locked content'))
        $lockStream = $null

        try {
            $lockStream = [System.IO.File]::Open(
                $sourceFile,
                [System.IO.FileMode]::Open,
                [System.IO.FileAccess]::ReadWrite,
                [System.IO.FileShare]::None
            )

            $result = Write-TemporaryFileContent -SourceFile $sourceFile

            $result.Success | Should -BeFalse
            $result.Type | Should -Be 'file-read-error'
            $result.Message | Should -Match 'The file could not be read'
            $result.Detail | Should -Not -Match ([regex]::Escape($script:SourceDirectory))

            $script:NewTemporaryStreamCall | Should -BeNullOrEmpty
        }
        finally {
            if ($null -ne $lockStream) {
                $lockStream.Dispose()
            }
        }
    }

    It 'treats temporary stream creation failures as fatal' {
        $sourceFile = New-TestSourceFile -Bytes ([System.Text.Encoding]::UTF8.GetBytes('Content'))
        $script:NewTemporaryStreamException = [System.IO.IOException]::new(
            'Simulated staging creation failure.'
        )

        $capturedException = $null

        try {
            $null = Write-TemporaryFileContent -SourceFile $sourceFile
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'a temporary-storage write failed while staging: input.md. Simulated staging creation failure.'

        $script:RequestedExitCode | Should -Be 2
        $script:NewTemporaryStreamCall.Path | Should -Be $script:ContentTemporaryFile
    }

    It 'treats temporary stream write failures as fatal and disposes both streams' {
        $sourceFile = New-TestSourceFile -Bytes ([System.Text.Encoding]::UTF8.GetBytes('Content'))
        $script:TestContentStream = [MarkdownMergerTemporaryTestStream]::new($true, $false)

        $capturedException = $null

        try {
            $null = Write-TemporaryFileContent -SourceFile $sourceFile
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'a temporary-storage write failed while staging: input.md'

        $script:RequestedExitCode | Should -Be 2
        $script:TestContentStream.WasDisposed | Should -BeTrue

        $reopenedStream = [System.IO.File]::Open(
            $sourceFile,
            [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::ReadWrite,
            [System.IO.FileShare]::None
        )

        $reopenedStream.Dispose()
    }

    It 'treats temporary stream flush failures as fatal' {
        $sourceFile = New-TestSourceFile -Bytes ([System.Text.Encoding]::UTF8.GetBytes('Content'))
        $script:TestContentStream = [MarkdownMergerTemporaryTestStream]::new($false, $true)

        $capturedException = $null

        try {
            $null = Write-TemporaryFileContent -SourceFile $sourceFile
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'a temporary-storage write failed while staging: input.md'

        $script:RequestedExitCode | Should -Be 2
        $script:TestContentStream.WasDisposed | Should -BeTrue
    }

    It 'preserves an existing exit code when temporary stream creation fails' {
        $sourceFile = New-TestSourceFile -Bytes ([System.Text.Encoding]::UTF8.GetBytes('Content'))
        $script:RequestedExitCode = 1
        $script:NewTemporaryStreamException = [System.IO.IOException]::new(
            'Simulated staging creation failure.'
        )

        $capturedException = $null

        try {
            $null = Write-TemporaryFileContent -SourceFile $sourceFile
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message | Should -Be 'Simulated staging creation failure.'
        $script:RequestedExitCode | Should -Be 1
    }
}
