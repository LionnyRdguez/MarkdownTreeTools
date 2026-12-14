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
        'Invoke-DirectoryError'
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

    function Add-WarningRecord {
        param(
            [Parameter(Mandatory = $true)][string]$RelativePath,
            [Parameter(Mandatory = $true)][string]$ProblemType,
            [Parameter(Mandatory = $true)][string]$Message
        )

        $script:CapturedWarnings.Add(
            [pscustomobject]@{
                RelativePath = $RelativePath
                ProblemType  = $ProblemType
                Message      = $Message
            }
        )
    }

    function Write-ConsoleError {
        param([Parameter(Mandatory = $true)][string]$Message)

        $script:CapturedConsoleErrors.Add($Message)
    }
}

Describe 'Invoke-DirectoryError' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.InvokeDirectoryError.Tests." + [guid]::NewGuid().ToString('N'))

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)

        $script:SourceDirectory = Join-Path $script:TestRoot 'source'
        [void][System.IO.Directory]::CreateDirectory($script:SourceDirectory)

        $script:ContinueMode = $false
        $script:DirectoriesSkipped = 0
        $script:RequestedExitCode = $null

        $script:CapturedWarnings = [System.Collections.Generic.List[object]]::new()
        $script:CapturedConsoleErrors = [System.Collections.Generic.List[string]]::new()
    }

    AfterEach {
        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'treats nested directory errors as fatal in strict mode' {
        $directory = Join-Path $script:SourceDirectory 'restricted'
        $message = "Access denied at $directory\private.md"

        $capturedException = $null

        try {
            Invoke-DirectoryError `
                -DirectoryPath $directory `
                -Message $message `
                -WarningType 'directory-unavailable'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'could not enumerate directory restricted: Access denied at restricted\private.md'

        $script:RequestedExitCode | Should -Be 2
        $script:DirectoriesSkipped | Should -Be 0
        $script:CapturedWarnings.Count | Should -Be 0
        $script:CapturedConsoleErrors.Count | Should -Be 0
    }

    It 'records a directory-unavailable warning in continue mode' {
        $script:ContinueMode = $true

        $directory = Join-Path $script:SourceDirectory 'restricted'
        $message = "Access denied at $directory\private.md"

        Invoke-DirectoryError `
            -DirectoryPath $directory `
            -Message $message `
            -WarningType 'directory-unavailable'

        $script:CapturedWarnings.Count | Should -Be 1

        $warning = $script:CapturedWarnings[0]

        $warning.RelativePath | Should -Be 'restricted'
        $warning.ProblemType | Should -Be 'directory-unavailable'
        $warning.Message | Should -Be 'Access denied at restricted\private.md'

        $script:CapturedWarnings[0].Message |
            Should -Not -Match ([regex]::Escape($script:SourceDirectory))

        $script:DirectoriesSkipped | Should -Be 1
        $script:RequestedExitCode | Should -BeNullOrEmpty

        $script:CapturedConsoleErrors.Count | Should -Be 2
        $script:CapturedConsoleErrors[0] |
            Should -Be 'Warning: skipped directory: restricted'
        $script:CapturedConsoleErrors[1] |
            Should -Be '  Access denied at restricted\private.md'
    }

    It 'explains that the number of files is unknown after an enumeration failure' {
        $script:ContinueMode = $true

        $directory = Join-Path $script:SourceDirectory 'unreadable'
        $message = "Enumeration failed at $directory"

        Invoke-DirectoryError `
            -DirectoryPath $directory `
            -Message $message `
            -WarningType 'directory-enumeration-error'

        $script:CapturedWarnings.Count | Should -Be 1

        $warning = $script:CapturedWarnings[0]

        $warning.RelativePath | Should -Be 'unreadable'
        $warning.ProblemType | Should -Be 'directory-enumeration-error'
        $warning.Message |
            Should -Be 'Directory enumeration failed. All content under this directory was excluded; the number of files is unknown. Enumeration failed at unreadable'

        $script:DirectoriesSkipped | Should -Be 1
        $script:CapturedConsoleErrors.Count | Should -Be 2
    }

    It 'always treats source directory enumeration failures as fatal in continue mode' {
        $script:ContinueMode = $true

        $capturedException = $null

        try {
            Invoke-DirectoryError `
                -DirectoryPath $script:SourceDirectory `
                -Message 'Source enumeration failed.' `
                -WarningType 'directory-enumeration-error'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'could not enumerate the source directory: Source enumeration failed.'

        $script:RequestedExitCode | Should -Be 2
        $script:DirectoriesSkipped | Should -Be 0
        $script:CapturedWarnings.Count | Should -Be 0
        $script:CapturedConsoleErrors.Count | Should -Be 0
    }

    It 'recognizes the source directory regardless of path casing' {
        $script:ContinueMode = $true

        $capturedException = $null

        try {
            Invoke-DirectoryError `
                -DirectoryPath $script:SourceDirectory.ToUpperInvariant() `
                -Message 'Source enumeration failed.' `
                -WarningType 'directory-unavailable'
        }
        catch {
            $capturedException = $_.Exception.GetBaseException()
        }

        $capturedException | Should -Not -BeNullOrEmpty
        $capturedException.Message |
            Should -Be 'could not enumerate the source directory: Source enumeration failed.'

        $script:RequestedExitCode | Should -Be 2
        $script:CapturedWarnings.Count | Should -Be 0
    }

    It 'converts nested directory paths to portable relative paths' {
        $script:ContinueMode = $true

        $directory = Join-Path $script:SourceDirectory 'docs\private'
        $message = "Could not access $directory\guide.md"

        Invoke-DirectoryError `
            -DirectoryPath $directory `
            -Message $message `
            -WarningType 'directory-unavailable'

        $script:CapturedWarnings.Count | Should -Be 1

        $warning = $script:CapturedWarnings[0]

        $warning.RelativePath | Should -Be 'docs/private'
        $warning.Message | Should -Be 'Could not access docs/private\guide.md'

        $warning.RelativePath |
            Should -Not -Match ([regex]::Escape($script:SourceDirectory))

        $warning.Message |
            Should -Not -Match ([regex]::Escape($script:SourceDirectory))
    }

    It 'accumulates skipped directory counts and warning records across calls' {
        $script:ContinueMode = $true

        $firstDirectory = Join-Path $script:SourceDirectory 'first'
        $secondDirectory = Join-Path $script:SourceDirectory 'second'

        Invoke-DirectoryError `
            -DirectoryPath $firstDirectory `
            -Message 'First directory unavailable.' `
            -WarningType 'directory-unavailable'

        Invoke-DirectoryError `
            -DirectoryPath $secondDirectory `
            -Message 'Second directory unavailable.' `
            -WarningType 'directory-unavailable'

        $script:DirectoriesSkipped | Should -Be 2
        $script:CapturedWarnings.Count | Should -Be 2
        $script:CapturedConsoleErrors.Count | Should -Be 4

        $script:CapturedWarnings[0].RelativePath | Should -Be 'first'
        $script:CapturedWarnings[1].RelativePath | Should -Be 'second'
    }
}
