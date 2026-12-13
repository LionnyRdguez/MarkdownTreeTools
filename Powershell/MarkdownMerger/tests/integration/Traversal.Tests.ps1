BeforeAll {
    $script:ProductionScript = 'C:\Users\LIONNY\Scripts\MarkdownMerger.ps1'
    $script:WindowsPowerShell = Join-Path `
        $env:WINDIR `
        'System32\WindowsPowerShell\v1.0\powershell.exe'

    $script:TestUtf8 = [System.Text.UTF8Encoding]::new($false)
    $script:TestUtf8Strict = [System.Text.UTF8Encoding]::new($false, $true)

    if (-not (Test-Path -LiteralPath $script:ProductionScript -PathType Leaf)) {
        throw "Production script was not found: $script:ProductionScript"
    }

    function ConvertTo-WindowsProcessArgument {
        param(
            [Parameter(Mandatory = $true)]
            [AllowEmptyString()]
            [string]$Value
        )

        $builder = [System.Text.StringBuilder]::new()
        [void]$builder.Append('"')
        $backslashCount = 0

        foreach ($character in $Value.ToCharArray()) {
            if ($character -eq '\') {
                $backslashCount++
                continue
            }

            if ($character -eq '"') {
                [void]$builder.Append(('\' * ((2 * $backslashCount) + 1)))
                [void]$builder.Append('"')
                $backslashCount = 0
                continue
            }

            if ($backslashCount -gt 0) {
                [void]$builder.Append(('\' * $backslashCount))
                $backslashCount = 0
            }

            [void]$builder.Append($character)
        }

        if ($backslashCount -gt 0) {
            [void]$builder.Append(('\' * (2 * $backslashCount)))
        }

        [void]$builder.Append('"')
        return $builder.ToString()
    }

    function Invoke-MergerProcess {
        param(
            [Parameter(Mandatory = $true)]
            [AllowEmptyCollection()]
            [AllowEmptyString()]
            [string[]]$Arguments,

            [Parameter(Mandatory = $true)]
            [string]$WorkingDirectory
        )

        $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
        $startInfo.FileName = $script:WindowsPowerShell
        $startInfo.WorkingDirectory = $WorkingDirectory
        $startInfo.UseShellExecute = $false
        $startInfo.CreateNoWindow = $true
        $startInfo.RedirectStandardOutput = $true
        $startInfo.RedirectStandardError = $true

        $commandArguments = @(
            '-NoLogo'
            '-NoProfile'
            '-NonInteractive'
            '-ExecutionPolicy'
            'Bypass'
            '-File'
            (ConvertTo-WindowsProcessArgument -Value $script:ProductionScript)
        )

        foreach ($argument in $Arguments) {
            $commandArguments += ConvertTo-WindowsProcessArgument -Value $argument
        }

        $startInfo.Arguments = $commandArguments -join ' '

        $process = [System.Diagnostics.Process]::new()

        try {
            $process.StartInfo = $startInfo

            if (-not $process.Start()) {
                throw 'Could not start the MarkdownMerger process.'
            }

            $stdoutTask = $process.StandardOutput.ReadToEndAsync()
            $stderrTask = $process.StandardError.ReadToEndAsync()

            $process.WaitForExit()

            return [PSCustomObject]@{
                ExitCode       = $process.ExitCode
                StandardOutput = $stdoutTask.GetAwaiter().GetResult()
                StandardError  = $stderrTask.GetAwaiter().GetResult()
            }
        }
        finally {
            $process.Dispose()
        }
    }

    function New-TestMarkdownFile {
        param(
            [Parameter(Mandatory = $true)]
            [string]$Path,

            [Parameter(Mandatory = $true)]
            [AllowEmptyString()]
            [string]$Content
        )

        $parent = [System.IO.Path]::GetDirectoryName($Path)

        if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
            [void][System.IO.Directory]::CreateDirectory($parent)
        }

        [System.IO.File]::WriteAllText($Path, $Content, $script:TestUtf8)
    }

    function Read-TestMarkdownOutput {
        param([Parameter(Mandatory = $true)][string]$Path)

        $bytes = [System.IO.File]::ReadAllBytes($Path)

        return [PSCustomObject]@{
            HasBom = (
                $bytes.Length -ge 3 -and
                $bytes[0] -eq 0xEF -and
                $bytes[1] -eq 0xBB -and
                $bytes[2] -eq 0xBF
            )
            Text = $script:TestUtf8Strict.GetString($bytes)
        }
    }

    function New-TestJunction {
        param(
            [Parameter(Mandatory = $true)][string]$Path,
            [Parameter(Mandatory = $true)][string]$Target
        )

        New-Item -ItemType Junction -Path $Path -Target $Target -ErrorAction Stop |
            Out-Null

        $attributes = [System.IO.File]::GetAttributes($Path)

        if (($attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0) {
            throw "The created path is not a reparse point: $Path"
        }
    }
}

Describe 'MarkdownMerger directory traversal integration' {
    BeforeEach {
        $script:TestRoot = Join-Path `
            ([System.IO.Path]::GetTempPath()) `
            ("MarkdownMerger.Traversal Tests." + [guid]::NewGuid().ToString('N'))

        $script:JunctionPath = $null

        [void][System.IO.Directory]::CreateDirectory($script:TestRoot)
    }

    AfterEach {
        # Remove the junction itself before removing the temporary test root.
        # This prevents cleanup from following or deleting its target.
        if (
            $script:JunctionPath -and
            (Test-Path -LiteralPath $script:JunctionPath)
        ) {
            [System.IO.Directory]::Delete($script:JunctionPath, $false)
        }

        if ($script:TestRoot -and (Test-Path -LiteralPath $script:TestRoot)) {
            Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
        }
    }

    It 'excludes files and directories carrying the Windows Hidden attribute' {
        $sourceDirectory = Join-Path $script:TestRoot 'hidden-attributes-source'

        $visibleFile = Join-Path $sourceDirectory 'visible.md'
        $hiddenFile = Join-Path $sourceDirectory 'hidden.md'
        $hiddenDirectory = Join-Path $sourceDirectory 'HiddenFolder'
        $hiddenDirectoryFile = Join-Path $hiddenDirectory 'inside.md'

        New-TestMarkdownFile -Path $visibleFile -Content 'Visible content.'
        New-TestMarkdownFile -Path $hiddenFile -Content 'Hidden file content.'
        New-TestMarkdownFile -Path $hiddenDirectoryFile -Content 'Hidden directory content.'

        [System.IO.File]::SetAttributes(
            $hiddenFile,
            [System.IO.File]::GetAttributes($hiddenFile) -bor
                [System.IO.FileAttributes]::Hidden
        )

        [System.IO.File]::SetAttributes(
            $hiddenDirectory,
            [System.IO.File]::GetAttributes($hiddenDirectory) -bor
                [System.IO.FileAttributes]::Hidden
        )

        $result = Invoke-MergerProcess `
            -Arguments @('--tree', $sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Files included: 1'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'hidden-attributes-source Markdown Merged') `
            'hidden-attributes-source Context_Tree.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.Text | Should -Match 'Visible content\.'
        $document.Text | Should -Not -Match 'Hidden file content\.'
        $document.Text | Should -Not -Match 'Hidden directory content\.'
        $document.Text | Should -Match 'Files included: 1'

        # The original hidden entries must remain untouched.
        (Test-Path -LiteralPath $hiddenFile -PathType Leaf) |
            Should -BeTrue

        (Test-Path -LiteralPath $hiddenDirectoryFile -PathType Leaf) |
            Should -BeTrue
    }

    It 'does not recurse into dot-prefixed directories' {
        $sourceDirectory = Join-Path $script:TestRoot 'dot-directory-source'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'root.md') `
            -Content 'Root content.'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory '.private\secret.md') `
            -Content 'Private content.'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'public\visible.md') `
            -Content 'Public nested content.'

        $result = Invoke-MergerProcess `
            -Arguments @('--tree', $sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Files included: 2'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'dot-directory-source Markdown Merged') `
            'dot-directory-source Context_Tree.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.Text | Should -Match 'Root content\.'
        $document.Text | Should -Match 'Public nested content\.'
        $document.Text | Should -Not -Match 'Private content\.'

        $document.Text |
            Should -Match 'SOURCE: \{"path":"public/visible\.md"\}'

        $document.Text |
            Should -Not -Match '\.private/secret\.md'
    }

    It 'does not traverse a junction pointing outside the source directory' {
        $sourceDirectory = Join-Path $script:TestRoot 'junction-source'
        $targetDirectory = Join-Path $script:TestRoot 'external-target'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'root.md') `
            -Content 'Local source content.'

        New-TestMarkdownFile `
            -Path (Join-Path $targetDirectory 'external.md') `
            -Content 'External content must never be collected.'

        $script:JunctionPath = Join-Path $sourceDirectory 'external-link'

        New-TestJunction `
            -Path $script:JunctionPath `
            -Target $targetDirectory

        $result = Invoke-MergerProcess `
            -Arguments @('--tree', $sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Files included: 1'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'junction-source Markdown Merged') `
            'junction-source Context_Tree.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.Text | Should -Match 'Local source content\.'
        $document.Text |
            Should -Not -Match 'External content must never be collected\.'

        $document.Text |
            Should -Not -Match 'external-link/external\.md'

        # The junction target and its original file must still exist.
        (Test-Path -LiteralPath $targetDirectory -PathType Container) |
            Should -BeTrue

        (Test-Path -LiteralPath (Join-Path $targetDirectory 'external.md') -PathType Leaf) |
            Should -BeTrue
    }

    It 'excludes previous output directories during recursive traversal' {
        $sourceDirectory = Join-Path $script:TestRoot 'previous-output-source'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'root.md') `
            -Content 'Root content.'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'documentation\guide.md') `
            -Content 'Current documentation.'

        New-TestMarkdownFile `
            -Path (Join-Path $sourceDirectory 'archive Markdown Merged\old.md') `
            -Content 'Old generated content.'

        $result = Invoke-MergerProcess `
            -Arguments @('--tree', $sourceDirectory) `
            -WorkingDirectory $script:TestRoot

        $result.ExitCode | Should -Be 0
        $result.StandardError | Should -BeNullOrEmpty
        $result.StandardOutput | Should -Match 'Files included: 2'

        $outputFile = Join-Path `
            (Join-Path $sourceDirectory 'previous-output-source Markdown Merged') `
            'previous-output-source Context_Tree.md'

        $document = Read-TestMarkdownOutput -Path $outputFile

        $document.Text | Should -Match 'Root content\.'
        $document.Text | Should -Match 'Current documentation\.'
        $document.Text | Should -Not -Match 'Old generated content\.'

        $document.Text |
            Should -Not -Match 'archive Markdown Merged/old\.md'

        $document.Text | Should -Match 'Files included: 2'
    }
}
