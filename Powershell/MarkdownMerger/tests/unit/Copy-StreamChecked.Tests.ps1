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

    $functionAst = @(
        $ast.FindAll(
            {
                param($node)

                $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
                $node.Name -eq 'Copy-StreamChecked'
            },
            $true
        )
    )

    if ($functionAst.Count -ne 1) {
        throw "Expected exactly one Copy-StreamChecked definition. Found: $($functionAst.Count)"
    }

    Invoke-Expression $functionAst[0].Extent.Text

    if (-not ('MarkdownMergerThrowingWriteStream' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.IO;

public sealed class MarkdownMergerThrowingWriteStream : MemoryStream
{
    public override void Write(byte[] buffer, int offset, int count)
    {
        throw new IOException("Simulated output failure.");
    }
}

public sealed class MarkdownMergerThrowingReadStream : MemoryStream
{
    public override int Read(byte[] buffer, int offset, int count)
    {
        throw new IOException("Simulated input failure.");
    }
}
'@
    }

    function Stop-Merger {
        param(
            [Parameter(Mandatory = $true)][int]$Code,
            [Parameter(Mandatory = $true)][string]$Message
        )

        $script:StopMergerCall = [pscustomobject]@{
            Code    = $Code
            Message = $Message
        }

        throw [System.InvalidOperationException]::new($Message)
    }
}

Describe 'Copy-StreamChecked' {
    BeforeEach {
        $script:StopMergerCall = $null
    }

    It 'copies a small stream without changing its contents' {
        $payload = [System.Text.Encoding]::UTF8.GetBytes('MarkdownMerger stream test')
        $inputStream = [System.IO.MemoryStream]::new($payload)
        $outputStream = [System.IO.MemoryStream]::new()

        try {
            Copy-StreamChecked `
                -InputStream $inputStream `
                -OutputStream $outputStream `
                -FailureMessage 'Output stream failed.'

            [Convert]::ToBase64String($outputStream.ToArray()) |
                Should -Be ([Convert]::ToBase64String($payload))

            $script:StopMergerCall | Should -BeNullOrEmpty
        }
        finally {
            $inputStream.Dispose()
            $outputStream.Dispose()
        }
    }

    It 'does not change the destination when the input stream is empty' {
        $inputStream = [System.IO.MemoryStream]::new()
        $outputStream = [System.IO.MemoryStream]::new()
        $existingBytes = [System.Text.Encoding]::UTF8.GetBytes('Existing content')

        try {
            $outputStream.Write($existingBytes, 0, $existingBytes.Length)

            Copy-StreamChecked `
                -InputStream $inputStream `
                -OutputStream $outputStream `
                -FailureMessage 'Output stream failed.'

            [System.Text.Encoding]::UTF8.GetString($outputStream.ToArray()) |
                Should -Be 'Existing content'

            $script:StopMergerCall | Should -BeNullOrEmpty
        }
        finally {
            $inputStream.Dispose()
            $outputStream.Dispose()
        }
    }

    It 'copies content larger than one internal buffer' {
        $payload = [byte[]]::new(150000)

        for ($index = 0; $index -lt $payload.Length; $index++) {
            $payload[$index] = [byte]($index % 251)
        }

        $inputStream = [System.IO.MemoryStream]::new($payload)
        $outputStream = [System.IO.MemoryStream]::new()

        try {
            Copy-StreamChecked `
                -InputStream $inputStream `
                -OutputStream $outputStream `
                -FailureMessage 'Output stream failed.'

            $outputStream.Length | Should -Be $payload.Length

            [Convert]::ToBase64String($outputStream.ToArray()) |
                Should -Be ([Convert]::ToBase64String($payload))

            $script:StopMergerCall | Should -BeNullOrEmpty
        }
        finally {
            $inputStream.Dispose()
            $outputStream.Dispose()
        }
    }

    It 'calls Stop-Merger with exit code 2 when writing fails' {
        $payload = [System.Text.Encoding]::UTF8.GetBytes('Trigger output failure')
        $inputStream = [System.IO.MemoryStream]::new($payload)
        $outputStream = [MarkdownMergerThrowingWriteStream]::new()

        try {
            {
                Copy-StreamChecked `
                    -InputStream $inputStream `
                    -OutputStream $outputStream `
                    -FailureMessage 'Output stream failed.'
            } | Should -Throw 'Output stream failed.'

            $script:StopMergerCall.Code | Should -Be 2
            $script:StopMergerCall.Message | Should -Be 'Output stream failed.'
        }
        finally {
            $inputStream.Dispose()
            $outputStream.Dispose()
        }
    }

    It 'propagates input read failures without calling Stop-Merger' {
        $inputStream = [MarkdownMergerThrowingReadStream]::new()
        $outputStream = [System.IO.MemoryStream]::new()

        try {
            $capturedException = $null

            try {
                Copy-StreamChecked `
                    -InputStream $inputStream `
                    -OutputStream $outputStream `
                    -FailureMessage 'Output stream failed.'
            }
            catch {
                $capturedException = $_.Exception.GetBaseException()
            }

            $capturedException | Should -Not -BeNullOrEmpty
            $capturedException.Message | Should -Be 'Simulated input failure.'
            $capturedException | Should -BeOfType ([System.IO.IOException])

            $script:StopMergerCall | Should -BeNullOrEmpty
        }
        finally {
            $inputStream.Dispose()
            $outputStream.Dispose()
        }
    }
}
