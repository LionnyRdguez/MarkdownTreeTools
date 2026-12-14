Describe 'Write-InfoLine and Write-ErrorLine' {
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

        foreach ($functionName in @('Write-InfoLine', 'Write-ErrorLine')) {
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
    }

    It 'Writes the message to standard output' {
        $originalOut = [Console]::Out
        $writer = [System.IO.StringWriter]::new()

        try {
            [Console]::SetOut($writer)

            Write-InfoLine 'Information message'

            $writer.ToString() | Should -Be (
                'Information message' + [Environment]::NewLine
            )
        }
        finally {
            [Console]::SetOut($originalOut)
            $writer.Dispose()
        }
    }

    It 'Writes an empty line when the message is empty' {
        $originalOut = [Console]::Out
        $writer = [System.IO.StringWriter]::new()

        try {
            [Console]::SetOut($writer)

            Write-InfoLine ''

            $writer.ToString() | Should -Be ([Environment]::NewLine)
        }
        finally {
            [Console]::SetOut($originalOut)
            $writer.Dispose()
        }
    }

    It 'Writes the message to standard error' {
        $originalError = [Console]::Error
        $writer = [System.IO.StringWriter]::new()

        try {
            [Console]::SetError($writer)

            Write-ErrorLine 'Error message'

            $writer.ToString() | Should -Be (
                'Error message' + [Environment]::NewLine
            )
        }
        finally {
            [Console]::SetError($originalError)
            $writer.Dispose()
        }
    }

    It 'Declares Message as a mandatory parameter' {
        $parameter = (Get-Command Write-ErrorLine).Parameters['Message']

        $parameter | Should -Not -BeNullOrEmpty

        $mandatoryAttribute = $parameter.Attributes |
            Where-Object {
                $_ -is [System.Management.Automation.ParameterAttribute]
            }

        $mandatoryAttribute.Mandatory | Should -BeTrue
    }
}
