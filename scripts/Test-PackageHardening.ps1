#Requires -Version 7.4

# Verifies that potentially sensitive, machine-specific,
# generated, and unexpected files are excluded from
# the distributable template package.
#
# Usage:
# pwsh -NoProfile -File ./scripts/Test-PackageHardening.ps1
# pwsh -NoProfile -File ./scripts/Test-PackageHardening.ps1 -PackageVersion 0.1.0

param(
    [string]$PackageVersion
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = Split-Path $PSScriptRoot -Parent
$template = Join-Path $root 'templates/console'

$testFiles = @(
    # Local configuration and credentials
    '.env.hardening-test'
    'appsettings.HardeningTest.Local.json'
    'secrets.json'
    '.envrc'
    'local.settings.json'

    # Keys and credential containers
    'hardening-test.key'
    'hardening-test.pfx'
    'hardening-test.snk'
    'hardening-test.kdbx'
    'hardening-test.publishsettings'

    # Development tooling
    'hardening-test.user'

    # Nested machine-specific and generated content
    '.ssh/nerdiq-hardening-test'
    'publish/nerdiq-hardening-test.txt'

    # Arbitrary content not present in the package allowlist
    'unexpected.hardening-test.txt'
) | ForEach-Object {
    Join-Path $template $_
}

# Protect existing files from accidental modification.
foreach ($file in $testFiles) {
    if (Test-Path -LiteralPath $file) {
        throw "Test file already exists: $file"
    }
}

$createdFiles = @()
$createdDirectories = @()

try {
    Write-Host 'Creating package hardening test files...'

    foreach ($file in $testFiles) {
        $directory = Split-Path $file -Parent

        if (!(Test-Path -LiteralPath $directory)) {
            New-Item `
                -ItemType Directory `
                -Path $directory |
                Out-Null

            $createdDirectories += $directory
        }

        New-Item `
            -ItemType File `
            -Path $file `
            -Value 'TEST_ONLY' |
            Out-Null

        $createdFiles += $file
    }

    Write-Host "Created hardening test files: $($createdFiles.Count)"
    Write-Host 'Running template validation...'

    $validationParameters = @{}

    if ($PackageVersion) {
        $validationParameters['PackageVersion'] = $PackageVersion
    }

    & (Join-Path $PSScriptRoot 'Test-Template.ps1') `
        @validationParameters

    Write-Host ''
    Write-Host 'Package hardening tests passed.' `
        -ForegroundColor Green

    Write-Host "Excluded test files: $($createdFiles.Count)"
}
finally {
    # Remove only files created by this test run.
    foreach ($file in $createdFiles) {
        if (Test-Path -LiteralPath $file -PathType Leaf) {
            Remove-Item -LiteralPath $file -Force
        }
    }

    # Remove only directories created by this test run.
    # Preserve directories containing other files.
    foreach ($directory in $createdDirectories) {
        if (Test-Path -LiteralPath $directory -PathType Container) {
            $remainingEntries = @(
                Get-ChildItem -LiteralPath $directory -Force
            )

            if ($remainingEntries.Count -eq 0) {
                Remove-Item -LiteralPath $directory -Force
            }
        }
    }
}
