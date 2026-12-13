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

    $requiredFunctions = @(
        'Stop-Merger',
        'Get-PathAttributes',
        'Test-IsReparsePoint',
        'Test-PathEntryExists',
        'Assert-WorkspaceDirectory',
        'New-ResetTemporaryFileStream'
    )

    foreach ($functionName in $requiredFunctions) {
        $functionAst = @(
            $ast.FindAll(
                {
                    param($node)

                    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
                    $node.Name -eq $functionName
                },
                $true
            )
        )

        if ($functionAst.Count -ne 1) {
            throw "Expected exactly one $functionName definition. Found: $($functionAst.Count)"
        }

        Invoke-Expression $functionAst[0].Extent.Text
    }

    function Get-CapturedException {
        param([scriptblock]$Action)

        try {
            & $Action
        }
        catch {
            return $_.Exception
        }

        return $null
    }
}

Describe 'New-ResetTemporaryFileStream' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.ResetStream." + [guid]::NewGuid().ToString('N'))

        $script:WorkDirectory = Join-Path $script:TestRoot 'workspace'
        $script:NestedDirectory = Join-Path $script:WorkDirectory 'nested'
        $script:OutsideDirectory = Join-Path $script:TestRoot 'outside'

        [System.IO.Directory]::CreateDirectory($script:NestedDirectory) | Out-Null
        [System.IO.Directory]::CreateDirectory($script:OutsideDirectory) | Out-Null

        $script:OwnedWorkspaceFiles = New-Object 'System.Collections.Generic.HashSet[string]'
        $script:RequestedExitCode = $null
        $script:ActiveStreams = New-Object 'System.Collections.Generic.List[System.IO.Stream]'
    }

    AfterEach {
        foreach ($stream in $script:ActiveStreams) {
            $stream.Dispose()
        }

        if ($script:TestRoot -and [System.IO.Directory]::Exists($script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'creates a new temporary file and registers ownership' {
        $targetFile = Join-Path $script:WorkDirectory 'new.tmp'

        $stream = New-ResetTemporaryFileStream `
            -Path $targetFile `
            -FailureMessage 'Could not create staging file.'

        $script:ActiveStreams.Add($stream)

        $null -ne $stream | Should -BeTrue
        $stream.CanWrite | Should -BeTrue
        [System.IO.File]::Exists($targetFile) | Should -BeTrue
        $script:OwnedWorkspaceFiles.Contains($targetFile) | Should -BeTrue

        $bytes = [System.Text.Encoding]::UTF8.GetBytes('temporary content')
        $stream.Write($bytes, 0, $bytes.Length)
        $stream.Dispose()

        [System.IO.File]::ReadAllText($targetFile) | Should -Be 'temporary content'
    }

    It 'opens a new temporary file with exclusive sharing' {
        $targetFile = Join-Path $script:WorkDirectory 'exclusive.tmp'

        $stream = New-ResetTemporaryFileStream `
            -Path $targetFile `
            -FailureMessage 'Could not create staging file.'

        $script:ActiveStreams.Add($stream)

        $exception = Get-CapturedException {
            $probe = [System.IO.File]::Open(
                $targetFile,
                [System.IO.FileMode]::Open,
                [System.IO.FileAccess]::Read,
                [System.IO.FileShare]::ReadWrite
            )

            $probe.Dispose()
        }

        $exception.GetBaseException() | Should -BeOfType ([System.IO.IOException])
    }

    It 'replaces the contents of a previously owned regular file' {
        $targetFile = Join-Path $script:WorkDirectory 'reusable.tmp'

        [System.IO.File]::WriteAllText($targetFile, 'old content')
        $null = $script:OwnedWorkspaceFiles.Add($targetFile)

        $stream = New-ResetTemporaryFileStream `
            -Path $targetFile `
            -FailureMessage 'Could not recreate staging file.'

        $script:ActiveStreams.Add($stream)

        $stream.Length | Should -Be 0
        [System.IO.File]::Exists($targetFile) | Should -BeTrue
        $script:OwnedWorkspaceFiles.Contains($targetFile) | Should -BeTrue

        $bytes = [System.Text.Encoding]::UTF8.GetBytes('new content')
        $stream.Write($bytes, 0, $bytes.Length)
        $stream.Dispose()

        [System.IO.File]::ReadAllText($targetFile) | Should -Be 'new content'
    }

    It 'clears stale ownership when the previous file has disappeared' {
        $targetFile = Join-Path $script:WorkDirectory 'previously-owned.tmp'
        $null = $script:OwnedWorkspaceFiles.Add($targetFile)

        $stream = New-ResetTemporaryFileStream `
            -Path $targetFile `
            -FailureMessage 'Could not recreate staging file.'

        $script:ActiveStreams.Add($stream)

        [System.IO.File]::Exists($targetFile) | Should -BeTrue
        $script:OwnedWorkspaceFiles.Contains($targetFile) | Should -BeTrue
        $stream.CanWrite | Should -BeTrue
    }

    It 'rejects a path outside the owned workspace' {
        $targetFile = Join-Path $script:OutsideDirectory 'outside.tmp'

        $exception = Get-CapturedException {
            New-ResetTemporaryFileStream `
                -Path $targetFile `
                -FailureMessage 'Could not create staging file.'
        }

        $exception.Message | Should -Be (
            'Could not create staging file. The temporary path is outside the owned workspace.'
        )

        $script:RequestedExitCode | Should -Be 2
        [System.IO.File]::Exists($targetFile) | Should -BeFalse
    }

    It 'rejects a path inside a nested workspace subdirectory' {
        $targetFile = Join-Path $script:NestedDirectory 'nested.tmp'

        $exception = Get-CapturedException {
            New-ResetTemporaryFileStream `
                -Path $targetFile `
                -FailureMessage 'Could not create staging file.'
        }

        $exception.Message | Should -Be (
            'Could not create staging file. The temporary path is outside the owned workspace.'
        )

        $script:RequestedExitCode | Should -Be 2
        [System.IO.File]::Exists($targetFile) | Should -BeFalse
    }

    It 'does not overwrite an existing file that is not owned' {
        $targetFile = Join-Path $script:WorkDirectory 'unowned.tmp'
        [System.IO.File]::WriteAllText($targetFile, 'preserve this content')

        $exception = Get-CapturedException {
            New-ResetTemporaryFileStream `
                -Path $targetFile `
                -FailureMessage 'Could not create staging file.'
        }

        $exception.Message | Should -Be (
            'Could not create staging file. The temporary path is unexpectedly occupied.'
        )

        $script:RequestedExitCode | Should -Be 2
        [System.IO.File]::ReadAllText($targetFile) | Should -Be 'preserve this content'
        $script:OwnedWorkspaceFiles.Contains($targetFile) | Should -BeFalse
    }

    It 'rejects an owned path that has become a directory' {
        $targetFile = Join-Path $script:WorkDirectory 'directory.tmp'
        [System.IO.Directory]::CreateDirectory($targetFile) | Out-Null
        $null = $script:OwnedWorkspaceFiles.Add($targetFile)

        $exception = Get-CapturedException {
            New-ResetTemporaryFileStream `
                -Path $targetFile `
                -FailureMessage 'Could not recreate staging file.'
        }

        $exception.Message | Should -Be (
            'Could not recreate staging file. The temporary path is not a regular file.'
        )

        $script:RequestedExitCode | Should -Be 2
        [System.IO.Directory]::Exists($targetFile) | Should -BeTrue
    }

    It 'rejects an owned file marked with the Device attribute' {
        $targetFile = Join-Path $script:WorkDirectory 'device.tmp'
        [System.IO.File]::WriteAllText($targetFile, 'preserve')
        $null = $script:OwnedWorkspaceFiles.Add($targetFile)

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $targetFile) {
                return [System.IO.FileAttributes]::Device
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        $exception = Get-CapturedException {
            New-ResetTemporaryFileStream `
                -Path $targetFile `
                -FailureMessage 'Could not recreate staging file.'
        }

        $exception.Message | Should -Match 'The temporary path is not a regular file.'
        $script:RequestedExitCode | Should -Be 2
        [System.IO.File]::ReadAllText($targetFile) | Should -Be 'preserve'
    }

    It 'rejects an owned file marked as a reparse point' {
        $targetFile = Join-Path $script:WorkDirectory 'reparse.tmp'
        [System.IO.File]::WriteAllText($targetFile, 'preserve')
        $null = $script:OwnedWorkspaceFiles.Add($targetFile)

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $targetFile) {
                return [System.IO.FileAttributes]::ReparsePoint
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        $exception = Get-CapturedException {
            New-ResetTemporaryFileStream `
                -Path $targetFile `
                -FailureMessage 'Could not recreate staging file.'
        }

        $exception.Message | Should -Match 'The temporary path is not a regular file.'
        $script:RequestedExitCode | Should -Be 2
        [System.IO.File]::ReadAllText($targetFile) | Should -Be 'preserve'
    }

    It 'rejects an owned file whose attributes cannot be read' {
        $targetFile = Join-Path $script:WorkDirectory 'unavailable.tmp'
        [System.IO.File]::WriteAllText($targetFile, 'preserve')
        $null = $script:OwnedWorkspaceFiles.Add($targetFile)

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $targetFile) {
                throw [System.UnauthorizedAccessException]::new(
                    'Temporary file access denied.'
                )
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        $exception = Get-CapturedException {
            New-ResetTemporaryFileStream `
                -Path $targetFile `
                -FailureMessage 'Could not recreate staging file.'
        }

        $exception.Message | Should -Be (
            'Could not recreate staging file. Temporary file access denied.'
        )

        $script:RequestedExitCode | Should -Be 2
        [System.IO.File]::ReadAllText($targetFile) | Should -Be 'preserve'
    }

    It 'rejects an invalid workspace before creating a temporary file' {
        $targetFile = Join-Path $script:WorkDirectory 'must-not-exist.tmp'

        Mock -CommandName Get-PathAttributes -MockWith {
            if ($Path -eq $script:WorkDirectory) {
                throw [System.UnauthorizedAccessException]::new(
                    'Workspace access denied.'
                )
            }

            return [System.IO.File]::GetAttributes($Path)
        }

        $exception = Get-CapturedException {
            New-ResetTemporaryFileStream `
                -Path $targetFile `
                -FailureMessage 'Could not create staging file.'
        }

        $exception.Message | Should -Be (
            'the temporary workspace is unavailable: Workspace access denied.'
        )

        $script:RequestedExitCode | Should -Be 2
        [System.IO.File]::Exists($targetFile) | Should -BeFalse
    }
}
