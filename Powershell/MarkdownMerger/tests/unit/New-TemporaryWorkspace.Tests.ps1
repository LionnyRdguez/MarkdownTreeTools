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
        'Initialize-NativeMethods',
        'New-TemporaryWorkspace'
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

    $script:TemporaryRoot = [System.IO.Path]::GetTempPath().TrimEnd('\')
}

Describe 'New-TemporaryWorkspace' {
    BeforeEach {
        $script:WorkDirectory = ''
        $script:RequestedExitCode = $null
        $script:CreatedWorkspaces = New-Object 'System.Collections.Generic.List[string]'
    }

    AfterEach {
        $candidates = @($script:CreatedWorkspaces)

        if (-not [string]::IsNullOrEmpty($script:WorkDirectory)) {
            $candidates += $script:WorkDirectory
        }

        foreach ($candidate in @($candidates | Select-Object -Unique)) {
            if ([System.IO.Directory]::Exists($candidate)) {
                $parent = [System.IO.Path]::GetDirectoryName($candidate)
                $name = [System.IO.Path]::GetFileName($candidate)

                if ($parent.Equals(
                    $script:TemporaryRoot,
                    [System.StringComparison]::OrdinalIgnoreCase
                ) -and $name.StartsWith(
                    '.markdown-merger.',
                    [System.StringComparison]::Ordinal
                )) {
                    [System.IO.Directory]::Delete($candidate, $false)
                }
            }
        }
    }

    It 'creates a unique regular directory inside the system temporary root' {
        New-TemporaryWorkspace

        $script:WorkDirectory | Should -Not -BeNullOrEmpty
        [System.IO.Directory]::Exists($script:WorkDirectory) | Should -BeTrue

        $parent = [System.IO.Path]::GetDirectoryName($script:WorkDirectory)
        $name = [System.IO.Path]::GetFileName($script:WorkDirectory)

        $parent.Equals(
            $script:TemporaryRoot,
            [System.StringComparison]::OrdinalIgnoreCase
        ) | Should -BeTrue

        $name.StartsWith(
            '.markdown-merger.',
            [System.StringComparison]::Ordinal
        ) | Should -BeTrue

        $attributes = [System.IO.File]::GetAttributes($script:WorkDirectory)

        (($attributes -band [System.IO.FileAttributes]::Directory) -ne 0) |
            Should -BeTrue

        (($attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0) |
            Should -BeTrue
    }

    It 'initializes both native helper types required by the merger' {
        New-TemporaryWorkspace

        $null -ne ('MarkdownMergerNativeMethods' -as [type]) |
            Should -BeTrue

        $null -ne ('MarkdownMergerUtf8PathComparer' -as [type]) |
            Should -BeTrue
    }

    It 'creates different workspace directories on consecutive invocations' {
        New-TemporaryWorkspace
        $firstWorkspace = $script:WorkDirectory
        $script:CreatedWorkspaces.Add($firstWorkspace)

        New-TemporaryWorkspace
        $secondWorkspace = $script:WorkDirectory
        $script:CreatedWorkspaces.Add($secondWorkspace)

        $secondWorkspace | Should -Not -Be $firstWorkspace

        [System.IO.Directory]::Exists($firstWorkspace) | Should -BeTrue
        [System.IO.Directory]::Exists($secondWorkspace) | Should -BeTrue
    }

    It 'rejects a newly created workspace that is not a directory' {
        Mock -CommandName Get-PathAttributes -MockWith {
            [System.IO.FileAttributes]::Normal
        }

        $exception = Get-CapturedException {
            New-TemporaryWorkspace
        }

        $exception.Message | Should -Match '^the temporary working directory is not safe:'
        $script:RequestedExitCode | Should -Be 2

        [System.IO.Directory]::Exists($script:WorkDirectory) |
            Should -BeTrue
    }

    It 'rejects a newly created workspace marked as a reparse point' {
        Mock -CommandName Get-PathAttributes -MockWith {
            [System.IO.FileAttributes](
                [int][System.IO.FileAttributes]::Directory -bor
                [int][System.IO.FileAttributes]::ReparsePoint
            )
        }

        $exception = Get-CapturedException {
            New-TemporaryWorkspace
        }

        $exception.Message | Should -Match '^the temporary working directory is not safe:'
        $script:RequestedExitCode | Should -Be 2

        [System.IO.Directory]::Exists($script:WorkDirectory) |
            Should -BeTrue
    }

    It 'reports an error when the newly created workspace cannot be validated' {
        Mock -CommandName Get-PathAttributes -MockWith {
            throw [System.UnauthorizedAccessException]::new(
                'Workspace validation denied.'
            )
        }

        $exception = Get-CapturedException {
            New-TemporaryWorkspace
        }

        $exception.Message | Should -Match '^could not validate the temporary working directory:'
        $script:RequestedExitCode | Should -Be 2

        [System.IO.Directory]::Exists($script:WorkDirectory) |
            Should -BeTrue
    }
}
