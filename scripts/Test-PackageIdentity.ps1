#Requires -Version 7.4

# Verifies release version syntax and package identity validation
# implemented in the NuGet publishing workflow.
#
# Usage:
# pwsh -NoProfile -File ./scripts/Test-PackageIdentity.ps1

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = Split-Path $PSScriptRoot -Parent
$workflow = Join-Path $root '.github/workflows/publish.yml'

$work = Join-Path `
    ([System.IO.Path]::GetTempPath()) `
    ('nerdiq-identity-' + [guid]::NewGuid())

$timer = [System.Diagnostics.Stopwatch]::StartNew()

$packageId = 'Nerdiq.Templates'
$version = '0.1.0'

function Get-ValidationScript {
    param(
        [Parameter(Mandatory)]
        [string]$WorkflowPath
    )

    $content = Get-Content -LiteralPath $WorkflowPath -Raw

    # Extract the literal PowerShell block from the
    # dedicated package identity validation step.
    $pattern = '(?m)^      - name: Verify package identity and version\r?\n        shell: pwsh\r?\n        run: \|\r?\n(?<code>(?:^          [^\r\n]*\r?\n|^[ \t]*\r?\n)+)'

    $matches = [regex]::Matches($content, $pattern)

    if ($matches.Count -ne 1) {
        throw 'Expected exactly one package identity validation step.'
    }

    $code = $matches[0].Groups['code'].Value

    $code = $code -replace '(?m)^ {10}', ''

    return [scriptblock]::Create($code)
}

function Test-ReleaseVersionFormat {
    param(
        [Parameter(Mandatory)]
        [string]$WorkflowPath
    )

    $content = Get-Content -LiteralPath $WorkflowPath -Raw

    # Read the actual case-sensitive release tag pattern.
    # Fail if the production guard can no longer be identified.
    $extractionPattern = '(?m)^ {10}if \(\$tag -cnotmatch ''(?<versionPattern>[^''\r\n]+)''\) \{\r?$'
    $patternMatches = [regex]::Matches($content, $extractionPattern)

    if ($patternMatches.Count -ne 1) {
        throw 'Expected exactly one release version validation pattern.'
    }

    $releasePattern = $patternMatches[0].Groups['versionPattern'].Value

    $validTags = @(
        'v0.1.0'
        'v1.0.0'
        'v1.2.3-preview'
        'v1.2.3-rc.1'
        'v1.2.3-beta.10'
        'v1.2.3-01a'
        'v0.0.0-0'
        'v1.2.3-alpha.1.beta'
    )

    $invalidTags = @(
        'v01.2.3'
        'v1.2.3-rc.01'
        'v1.2'
        'V1.2.3'
        "v1$([char]0x0662).2.3"
        "v1.2.3`n"
        "v1.2.3`r`n"
        'v1.2.3+build.123'
        'v1.2.3-'
        'v1.2.3-.'
        ' v1.2.3'
        'v1.2.3 '
        'v1.2.3-alpha..1'
        '1.2.3'
        'v1.2.3-alpha_1'
        ''
    )

    foreach ($tag in $validTags) {
        if ($tag -cnotmatch $releasePattern) {
            throw "Valid release tag was rejected: $tag"
        }
    }

    foreach ($tag in $invalidTags) {
        if ($tag -cmatch $releasePattern) {
            $displayTag = ConvertTo-Json -InputObject $tag -Compress
            throw "Invalid release tag was accepted: $displayTag"
        }
    }

    $count = $validTags.Count + $invalidTags.Count
    Write-Host "[PASS] Release version format tests passed: $count/$count" -ForegroundColor Green
}

function New-Nuspec {
    param(
        [string]$Id = 'Nerdiq.Templates',
        [string]$Version = '0.1.0'
    )

    return @"
<?xml version="1.0" encoding="utf-8"?>
<package xmlns="http://schemas.microsoft.com/packaging/2013/05/nuspec.xsd">
  <metadata>
    <id>$Id</id>
    <version>$Version</version>
  </metadata>
</package>
"@
}

function New-TestPackage {
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [hashtable]$Entries = @{}
    )

    $archive = [System.IO.Compression.ZipFile]::Open(
        $Path,
        [System.IO.Compression.ZipArchiveMode]::Create
    )

    try {
        foreach ($name in $Entries.Keys) {
            $entry = $archive.CreateEntry($name)
            $stream = $entry.Open()

            try {
                $writer = [System.IO.StreamWriter]::new(
                    $stream
                )

                try {
                    $writer.Write([string]$Entries[$name])
                }
                finally {
                    $writer.Dispose()
                }
            }
            finally {
                $stream.Dispose()
            }
        }
    }
    finally {
        $archive.Dispose()
    }
}

$validation = Get-ValidationScript -WorkflowPath $workflow

Test-ReleaseVersionFormat -WorkflowPath $workflow

$validNuspec = New-Nuspec

$cases = @(
    @{
        Name = 'Valid package identity and version'
        Entries = @{
            'Nerdiq.Templates.nuspec' = $validNuspec
        }
        Accept = $true
    }
    @{
        Name = 'Valid prerelease version'
        Version = '0.1.0-rc.1'
        Entries = @{
            'Nerdiq.Templates.nuspec' = (
                New-Nuspec -Version '0.1.0-rc.1'
            )
        }
        Accept = $true
    }
    @{
        Name = 'Incorrect package ID'
        Entries = @{
            'Nerdiq.Templates.nuspec' = (
                New-Nuspec -Id 'Unexpected.Package'
            )
        }
        Error = 'Package ID mismatch'
    }
    @{
        Name = 'Incorrect package version'
        Entries = @{
            'Nerdiq.Templates.nuspec' = (
                New-Nuspec -Version '9.9.9'
            )
        }
        Error = 'Package version mismatch'
    }
    @{
        Name = 'Incorrect package ID casing'
        Entries = @{
            'Nerdiq.Templates.nuspec' = (
                New-Nuspec -Id 'nerdiq.templates'
            )
        }
        Error = 'Package ID mismatch'
    }
    @{
        Name = 'Missing nuspec file'
        Entries = @{
            'README.md' = 'Test package'
        }
        Error = 'Expected exactly one root-level nuspec file'
    }
    @{
        Name = 'Multiple root-level nuspec files'
        Entries = @{
            'First.nuspec' = $validNuspec
            'Second.nuspec' = $validNuspec
        }
        Error = 'Expected exactly one root-level nuspec file'
    }
    @{
        Name = 'Nested nuspec file only'
        Entries = @{
            'content/Nerdiq.Templates.nuspec' = $validNuspec
        }
        Error = 'Expected exactly one root-level nuspec file'
    }
    @{
        Name = 'Invalid XML'
        Entries = @{
            'Nerdiq.Templates.nuspec' = '<package>'
        }
        ExceptionType = [System.Xml.XmlException]
    }
    @{
        Name = 'XML containing DTD'
        Entries = @{
            'Nerdiq.Templates.nuspec' = @'
<!DOCTYPE package [
  <!ENTITY test "Nerdiq.Templates">
]>
<package>
  <metadata>
    <id>&test;</id>
    <version>0.1.0</version>
  </metadata>
</package>
'@
        }
        ExceptionType = [System.Xml.XmlException]
    }
    @{
        Name = 'Missing package metadata'
        Entries = @{
            'Nerdiq.Templates.nuspec' = '<package />'
        }
        Error = 'Expected exactly one nuspec metadata element'
    }
    @{
        Name = 'Duplicate package metadata elements'
        Entries = @{
            'Nerdiq.Templates.nuspec' = @'
<package>
    <metadata>
    <id>Nerdiq.Templates</id>
    <version>0.1.0</version>
    </metadata>
    <metadata>
    <id>Unexpected.Package</id>
    <version>9.9.9</version>
    </metadata>
</package>
'@
        }
        Error = 'Expected exactly one nuspec metadata element'
    }
    @{
        Name = 'Duplicate package ID elements'
        Entries = @{
            'Nerdiq.Templates.nuspec' = @'
<package>
  <metadata>
    <id>Nerdiq.Templates</id>
    <id>Unexpected.Package</id>
    <version>0.1.0</version>
  </metadata>
</package>
'@
        }
        Error = 'Invalid package identity metadata'
    }
    @{
        Name = 'Duplicate package version elements'
        Entries = @{
            'Nerdiq.Templates.nuspec' = @'
<package>
  <metadata>
    <id>Nerdiq.Templates</id>
    <version>0.1.0</version>
    <version>9.9.9</version>
  </metadata>
</package>
'@
        }
        Error = 'Invalid package identity metadata'
    }
    @{
        Name = 'Multiple NuGet packages'
        Entries = @{
            'Nerdiq.Templates.nuspec' = $validNuspec
        }
        PackageCount = 2
        Error = 'Expected exactly one validated NuGet package'
    }
    @{
        Name = 'Missing NuGet package'
        PackageCount = 0
        Error = 'Expected exactly one validated NuGet package'
    }
    @{
        Name = 'Invalid ZIP archive'
        InvalidArchive = $true
        ExceptionType = [System.IO.InvalidDataException]
    }
)

# Preserve the caller's environment.
$environmentVariables = @(
    'PACKAGE_ID'
    'PACKAGE_VERSION'
    'GITHUB_ENV'
)

$originalEnvironment = @{}

foreach ($name in $environmentVariables) {
    $originalEnvironment[$name] = (
        [Environment]::GetEnvironmentVariable($name)
    )
}

$passed = 0

try {
    New-Item -ItemType Directory -Path $work |
        Out-Null

    $env:PACKAGE_ID = $packageId

    foreach ($case in $cases) {
        Write-Host ''
        Write-Host "== $($case.Name) ==" -ForegroundColor Cyan

        $caseDirectory = Join-Path $work ([guid]::NewGuid())
        $destination = Join-Path $caseDirectory 'artifacts/validated'

        New-Item -ItemType Directory -Path $destination -Force |
            Out-Null

        $env:PACKAGE_VERSION = $case.Version ?? $version
        $env:GITHUB_ENV = Join-Path $caseDirectory 'github.env'

        New-Item -ItemType File -Path $env:GITHUB_ENV |
            Out-Null

        $packageCount = $case.PackageCount ?? 1

        for ($i = 0; $i -lt $packageCount; $i++) {
            $path = Join-Path $destination "package-$i.nupkg"

            if ($case.InvalidArchive) {
                Set-Content `
                    -LiteralPath $path `
                    -Value 'Not a ZIP archive'
            }
            else {
                New-TestPackage `
                    -Path $path `
                    -Entries $case.Entries
            }
        }

        $failure = $null

        Push-Location $caseDirectory

        try {
            & $validation
        }
        catch {
            $failure = $_
        }
        finally {
            Pop-Location
        }

        $output = Get-Content -LiteralPath $env:GITHUB_ENV -Raw

        if ($case.Accept) {
            if ($null -ne $failure) {
                throw "Unexpected rejection: $($failure.Exception.Message)"
            }

            $expectedPath = Join-Path $destination 'package-0.nupkg'
            $expectedOutput = "PACKAGE_PATH=$expectedPath"

            if ([string]$output -and
                $output.Trim() -ceq $expectedOutput) {
                # Expected publishing path was produced.
            }
            else {
                throw 'Expected validated package path was not produced.'
            }
        }
        else {
            if ($null -eq $failure) {
                throw 'Invalid package was unexpectedly accepted.'
            }

            if ($case.Error -and
                $failure.Exception.Message -notlike "*$($case.Error)*") {
                throw "Unexpected validation error: $($failure.Exception.Message)"
            }

            if ($case.ExceptionType) {
                $exception = $failure.Exception
                $matched = $false

                while ($null -ne $exception) {
                    if ($case.ExceptionType.IsInstanceOfType($exception)) {
                        $matched = $true
                        break
                    }

                    $exception = $exception.InnerException
                }

                if (!$matched) {
                    throw "Unexpected exception: $($failure.Exception)"
                }
            }

            if (![string]::IsNullOrWhiteSpace($output)) {
                throw 'Rejected package produced publishing output.'
            }
        }

        $passed++

        Write-Host "[PASS] $($case.Name)" -ForegroundColor Green
    }

    Write-Host ''
    Write-Host 'All package identity validation tests passed.' `
        -ForegroundColor Green

    Write-Host "Tests passed: $passed/$($cases.Count)"
    Write-Host "Duration: $($timer.Elapsed.ToString('g'))"
}
finally {
    foreach ($name in $environmentVariables) {
        [Environment]::SetEnvironmentVariable(
            $name,
            $originalEnvironment[$name]
        )
    }

    if (Test-Path -LiteralPath $work) {
        Remove-Item -LiteralPath $work -Recurse -Force
    }
}
