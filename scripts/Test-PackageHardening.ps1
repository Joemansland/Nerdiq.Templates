#Requires -Version 7.4

# Verifies that potentially sensitive and local files
# are excluded from the distributable template package.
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
    '.env.hardening-test'
    'appsettings.HardeningTest.Local.json'
    'hardening-test.key'
    'hardening-test.user'
    'hardening-test.pfx'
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

try {
    Write-Host 'Creating package hardening test files...'

    foreach ($file in $testFiles) {
        New-Item -ItemType File -Path $file -Value 'TEST_ONLY' |
            Out-Null

        $createdFiles += $file
    }

    Write-Host 'Running template validation...'

    $validationParameters = @{}

    if ($PackageVersion) {
        $validationParameters['PackageVersion'] = $PackageVersion
    }

    & (Join-Path $PSScriptRoot 'Test-Template.ps1') @validationParameters

    Write-Host ''
    Write-Host 'Package hardening tests passed.'
}
finally {
    # Remove only files created by this test run.
    foreach ($file in $createdFiles) {
        Remove-Item -LiteralPath $file -Force
    }
}
