#Requires -Version 7.4

# Validates the Nerdiq.Templates NuGet package by generating,
# building, and executing applications from the template.
#
# Usage:
# pwsh -NoProfile -File ./scripts/Test-Template.ps1
# pwsh -NoProfile -File ./scripts/Test-Template.ps1 -PackageVersion 0.1.0

param(
    [string]$PackageVersion,
    [switch]$KeepWorkspace
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = Split-Path $PSScriptRoot -Parent

$tempRoot = [System.IO.Path]::GetTempPath()

# Resolve symbolic links in the temporary directory path on macOS.
if ($IsMacOS) {
    $tempRoot = (& realpath $tempRoot).Trim()
}

$work = Join-Path $tempRoot ('nerdiq-' + [guid]::NewGuid())
$packages = Join-Path $work 'packages'
$hive = Join-Path $work 'template-hive'
$destination = Join-Path $root 'artifacts/validated'

# Cover common project naming conventions and identifier transformations.
$projectNames = @(
    'SmokeTest'
    'Company.Tools'
    'Company.Tools.DataExport'
    'my-cli'
    'my_cli'
    'Tool2'
    'My CLI'
)

$script:runtimeCount = 0
$timer = [System.Diagnostics.Stopwatch]::StartNew()

function Write-Section {
    param([string]$Message)
    Write-Host "`n== $Message ==" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "[PASS] $Message" -ForegroundColor Green
}


function Test-PackageContent {
    param(
        [Parameter(Mandatory)]
        [string]$PackagePath
    )

    Write-Host 'Validating package content...'

    $archive = [System.IO.Compression.ZipFile]::OpenRead(
        $PackagePath
    )

    try {
        $entries = @(
            $archive.Entries |
                ForEach-Object {
                    $_.FullName.Replace('\', '/')
                }
        )

        # Define the expected package content independently
        # of the MSBuild packaging configuration.
        $requiredEntries = @(
            'README.md'

            # NuGet package metadata
            'Nerdiq.Templates.nuspec'
            '[Content_Types].xml'
            '_rels/.rels'

            # Template metadata
            'content/console/.template.config/template.json'

            # Template root
            'content/console/NerdiqConsole.csproj'
            'content/console/Program.cs'
            'content/console/appsettings.json'
            'content/console/appsettings.Development.json'
            'content/console/.editorconfig'
            'content/console/.gitattributes'
            'content/console/.gitignore'
            'content/console/README.md'

            # Application
            'content/console/Application/ExitCodes.cs'
            'content/console/Application/IRunner.cs'
            'content/console/Application/Runner.cs'

            # Configuration
            'content/console/Configuration/ApplicationOptions.cs'

            # Dependency injection
            'content/console/DependencyInjection/ServiceCollectionExtensions.cs'

            # Development tooling
            'content/console/Properties/launchSettings.json'
        )

        # NuGet generates a core properties file with
        # a non-deterministic file name.
        $corePropertiesPattern = '\Apackage/services/metadata/core-properties/[^/]+\.psmdcp\z'

        # Reject duplicate archive entries.
        $duplicates = @(
            $entries |
                Group-Object -CaseSensitive |
                Where-Object { $_.Count -gt 1 }
        )

        if ($duplicates.Count -gt 0) {
            throw @"
Duplicate package entries detected:

$($duplicates.Name -join [Environment]::NewLine)
"@
        }

        # Reject missing required entries.
        $missingEntries = @(
            foreach ($requiredEntry in $requiredEntries) {
                if ($entries -cnotcontains $requiredEntry) {
                    $requiredEntry
                }
            }
        )

        if ($missingEntries.Count -gt 0) {
            throw @"
Missing required package entries:

$($missingEntries -join [Environment]::NewLine)
"@
        }

        # Require exactly one NuGet core properties file.
        $corePropertiesEntries = @(
            $entries |
                Where-Object {
                    $_ -cmatch $corePropertiesPattern
                }
        )

        if ($corePropertiesEntries.Count -ne 1) {
            throw 'Expected exactly one NuGet core properties file.'
        }

        # Reject everything that is not explicitly allowed.
        $unexpectedEntries = @(
            foreach ($entry in $entries) {
                if (
                    $requiredEntries -cnotcontains $entry -and
                    $entry -cnotmatch $corePropertiesPattern
                ) {
                    $entry
                }
            }
        )

        if ($unexpectedEntries.Count -gt 0) {
            throw @"
Unexpected package entries detected:

$($unexpectedEntries -join [Environment]::NewLine)
"@
        }

        Write-Host "Validated package entries: $($entries.Count)"
        Write-Success 'Package content validation passed.'
    }
    finally {
        $archive.Dispose()
    }
}


function Test-ApplicationRuntime {
    param(
        [Parameter(Mandatory)] [string]$AssemblyPath,
        [Parameter(Mandatory)] [string]$WorkingDirectory,
        [Parameter(Mandatory)] [string]$TestName,
        [string[]]$Arguments = @(),
        [string]$EnvironmentName = 'Production',
        [string]$ApplicationName,
        [int]$ExpectedExitCode = 0,
        [Parameter(Mandatory)] [string]$ExpectedLog
    )

    # Configure only the child process; leave the caller's environment intact.
    $startInfo = [System.Diagnostics.ProcessStartInfo]::new('dotnet')
    $startInfo.WorkingDirectory = $WorkingDirectory
    $startInfo.UseShellExecute = $false
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $startInfo.Environment['DOTNET_ENVIRONMENT'] = $EnvironmentName
    foreach ($key in @($startInfo.Environment.Keys)) {
        if ($key -ieq 'Application__Name' -or $key -ieq 'Application:Name') {
            [void]$startInfo.Environment.Remove($key)
        }
    }
    if ($PSBoundParameters.ContainsKey('ApplicationName')) {
        $startInfo.Environment['Application__Name'] = $ApplicationName
    }
    $startInfo.ArgumentList.Add($AssemblyPath)
    foreach ($argument in $Arguments) {
        $startInfo.ArgumentList.Add($argument)
    }

    $process = [System.Diagnostics.Process]::Start($startInfo)
    try {
        # Read both streams concurrently to avoid pipe deadlocks.
        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()
        if (!$process.WaitForExit(60000)) {
            $process.Kill($true)
            $process.WaitForExit()
            throw "Runtime test timed out: $TestName"
        }
        $stdout = $stdoutTask.GetAwaiter().GetResult()
        $stderr = $stderrTask.GetAwaiter().GetResult()
        if ($process.ExitCode -ne $ExpectedExitCode -or
            $stdout.Length -ne 0 -or !$stderr.Contains($ExpectedLog)) {
            throw @"
Runtime validation failed: $TestName
Expected exit code: $ExpectedExitCode
Actual exit code:   $($process.ExitCode)
Expected stderr:    $ExpectedLog
Actual stdout:
$stdout
Actual stderr:
$stderr
"@
        }
        $script:runtimeCount++
        Write-Success $TestName
    }
    finally {
        $process.Dispose()
    }
}

function Test-ApplicationConfiguration {
    param([string]$AssemblyPath, [string]$ProjectFile, [string]$WorkingDirectory)

    $common = @{ AssemblyPath = $AssemblyPath; WorkingDirectory = $WorkingDirectory }
    $cases = @(
        @{ TestName = 'Invalid configuration'; Arguments = @('--Application:Name='); ExpectedExitCode = 1; ExpectedLog = 'OptionsValidationException' }
        @{ TestName = 'Environment variable override'; ApplicationName = 'EnvironmentTest'; ExpectedLog = 'Running EnvironmentTest' }
        @{ TestName = 'Command-line argument override'; Arguments = @('--Application:Name=CommandLineTest'); ExpectedLog = 'Running CommandLineTest' }
        @{ TestName = 'Configuration precedence'; ApplicationName = 'EnvironmentTest'; Arguments = @('--Application:Name=PrecedenceTest'); ExpectedLog = 'Running PrecedenceTest' }
    )
    foreach ($case in $cases) {
        Test-ApplicationRuntime @common @case
    }

    # Modify only the generated application's build output.
    $path = Join-Path (Split-Path $AssemblyPath -Parent) 'appsettings.Development.json'
    $settings = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -AsHashtable
    $settings['Application'] = @{ Name = 'DevelopmentTest' }
    $settings | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $path -Encoding utf8

    Test-ApplicationRuntime @common -TestName 'Environment-specific configuration' `
        -EnvironmentName Development -ExpectedLog 'Running DevelopmentTest'
    Test-ApplicationRuntime @common -TestName 'Production configuration isolation' `
        -ExpectedLog 'Running SmokeTest'

    try {
        dotnet user-secrets set 'Application:Name' 'UserSecretsTest' --project $ProjectFile
        Test-ApplicationRuntime @common -TestName 'User Secrets configuration' `
            -EnvironmentName Development -ExpectedLog 'Running UserSecretsTest'
        Test-ApplicationRuntime @common -TestName 'Environment variable overrides User Secrets' `
            -EnvironmentName Development -ApplicationName EnvironmentTest -ExpectedLog 'Running EnvironmentTest'
        Test-ApplicationRuntime @common -TestName 'User Secrets production isolation' `
            -ExpectedLog 'Running SmokeTest'
    }
    finally {
        dotnet user-secrets clear --project $ProjectFile
    }
}

function Test-LocalConfigurationExclusion {
    param(
        [Parameter(Mandatory)]
        [string]$Directory,

        [Parameter(Mandatory)]
        [string]$OutputName
    )

    if (!(Test-Path -LiteralPath $Directory -PathType Container)) {
        throw "Missing $OutputName directory: $Directory"
    }

    $localFiles = @(
        Get-ChildItem -LiteralPath $Directory -Recurse -File -Force |
            Where-Object {
                $_.Name -ieq 'appsettings.Local.json' -or
                $_.Name -ilike 'appsettings.*.Local.json'
            }
    )

    if ($localFiles.Count -gt 0) {
        throw @"
Local configuration files detected in ${OutputName}:

$($localFiles.FullName -join [Environment]::NewLine)
"@
    }

    Write-Success "Local configuration excluded from $OutputName."
}

function Test-PublishedApplication {
    param(
        [Parameter(Mandatory)]
        [string]$ProjectFile,

        [Parameter(Mandatory)]
        [string]$ProjectName,

        [Parameter(Mandatory)]
        [string]$WorkingDirectory
    )

    Write-Section "Validate published application: $ProjectName"

    $projectDirectory = Split-Path $ProjectFile -Parent
    $buildDirectory = Join-Path $projectDirectory 'bin/Release/net10.0'
    $publishDirectory = Join-Path $WorkingDirectory 'publish'

    # Simulate local configuration files created after template generation.
    $testFiles = @(
        'appsettings.Local.json'
        'appsettings.Development.Local.json'
        'appsettings.Production.Local.json'
    ) | ForEach-Object {
        Join-Path $projectDirectory $_
    }

    # Never overwrite existing configuration files.
    foreach ($file in $testFiles) {
        if (Test-Path -LiteralPath $file) {
            throw "Test file already exists: $file"
        }
    }

    $createdFiles = @()

    try {
        Write-Host 'Creating local configuration test files...'

        foreach ($file in $testFiles) {
            New-Item -ItemType File -Path $file -Value '{"HardeningTest":"TEST_ONLY"}' |
                Out-Null

            $createdFiles += $file
        }

        # Rebuild with the local files present to verify that they
        # are not copied to the build output.
        dotnet build $ProjectFile `
            -c Release `
            --no-restore `
            --no-incremental `
            -warnaserror

        Test-LocalConfigurationExclusion `
            -Directory $buildDirectory `
            -OutputName 'build output'

        # Publish outside the project directory to validate
        # the standalone deployment artifact.
        dotnet publish $ProjectFile `
            -c Release `
            -o $publishDirectory `
            --no-restore `
            -warnaserror

        $expectedFiles = @(
            "$ProjectName.dll"
            "$ProjectName.deps.json"
            "$ProjectName.runtimeconfig.json"
            'appsettings.json'
            'appsettings.Development.json'
        )

        foreach ($file in $expectedFiles) {
            $path = Join-Path $publishDirectory $file

            if (!(Test-Path -LiteralPath $path -PathType Leaf)) {
                throw "Missing published file: $file"
            }
        }

        Write-Success 'Published files validated.'

        Test-LocalConfigurationExclusion `
            -Directory $publishDirectory `
            -OutputName 'publish output'

        $dll = Join-Path $publishDirectory "$ProjectName.dll"

        # Verify that the published application resolves its
        # configuration independently of the working directory.
        Test-ApplicationRuntime `
            -AssemblyPath $dll `
            -WorkingDirectory $WorkingDirectory `
            -TestName 'Published application runtime' `
            -ExpectedLog "Running $ProjectName"

        Write-Success 'Publish validation passed.'
    }
    finally {
        # Remove only files created by this test run.
        foreach ($file in $createdFiles) {
            Remove-Item -LiteralPath $file -Force
        }
    }
}

function Test-GeneratedApplication {
    param([string]$Project, [string]$Name, [string]$ProjectFile, [System.Collections.Generic.HashSet[guid]]$SeenIds)

    $expectedFiles = @(
        "$name.csproj"
        'Program.cs'
        'Application/ExitCodes.cs'
        'Application/IRunner.cs'
        'Application/Runner.cs'
        'Configuration/ApplicationOptions.cs'
        'DependencyInjection/ServiceCollectionExtensions.cs'
        'Properties/launchSettings.json'
        'appsettings.json'
        'appsettings.Development.json'
        'README.md'
        '.editorconfig'
        '.gitattributes'
        '.gitignore'
    )

    foreach ($file in $expectedFiles) {
        if (!(Test-Path (Join-Path $project $file) -PathType Leaf)) {
            throw "Missing generated file: $file"
        }
    }

    # Preserve the original project name in application configuration.
    $configuration = Get-Content `
        (Join-Path $project 'appsettings.json') -Raw |
        ConvertFrom-Json

    $applicationName = $configuration.Application.Name

    if ($applicationName -cne $name) {
        throw @"
Unexpected application name for '$name'.

Expected: $name
Actual:   $applicationName
"@
    }

    # Ensure development-time secrets are isolated per application.
    [xml]$xml = Get-Content $projectFile -Raw

    $id = [string]$xml.Project.PropertyGroup.UserSecretsId
    $parsedId = [guid]::Empty

    if (![guid]::TryParse($id, [ref]$parsedId)) {
        throw "Invalid UserSecretsId: $id"
    }

    if ($parsedId -eq [guid]'71d12bc8-cc2e-46f8-bb29-4dfbb47e6fa1' -or
        !$SeenIds.Add($parsedId)) {
        throw "Original or reused UserSecretsId: $id"
    }
}

Push-Location $root

try {
    # Prevent previously validated packages from being mistaken
    # for the result of the current validation run.
    New-Item -ItemType Directory -Force $destination | Out-Null

    Get-ChildItem $destination -Filter '*.nupkg' -File |
        Remove-Item

    # Build the template source independently of the packaging project.
    Write-Section 'Build template source'

    dotnet build (Join-Path $root 'templates/console/NerdiqConsole.csproj') `
        -c Release `
        -warnaserror

    # Create the NuGet template package.
    Write-Section 'Create template package'

    $packArgs = @(
        'pack'
        (Join-Path $root 'Nerdiq.Templates.csproj')
        '-c'
        'Release'
        '-o'
        $packages
        '-warnaserror'
    )

    if ($PackageVersion) {
        $packArgs += "-p:PackageVersion=$PackageVersion"
    }

    dotnet @packArgs

    $package = @(Get-ChildItem $packages -Filter 'Nerdiq.Templates.*.nupkg')

    if ($package.Count -ne 1) {
        throw 'Expected exactly one template package.'
    }

    # Validate package content before installing the template.
    Test-PackageContent -PackagePath $package[0].FullName

    # Isolate template installation from the developer's environment.
    Write-Section "Install $($package[0].Name)"

    dotnet new install $package[0].FullName `
        --debug:custom-hive $hive

    $ids = [System.Collections.Generic.HashSet[guid]]::new()

    foreach ($name in $projectNames) {
        Write-Host ''
        Write-Section "Validate application: $name"

        $project = Join-Path $work $name
        $projectFile = Join-Path $project "$name.csproj"

        # Generate a standalone application outside the repository.
        dotnet new nerdiq-console `
            -n $name `
            -o $project `
            --debug:custom-hive $hive

        Test-GeneratedApplication -Project $project -Name $name -ProjectFile $projectFile -SeenIds $ids

        # Verify that the generated application builds without warnings.
        dotnet build $projectFile `
            -c Release `
            -warnaserror

        $dll = Join-Path $project "bin/Release/net10.0/$name.dll"

        # Execute outside the application directory to verify content root resolution.
        Test-ApplicationRuntime -AssemblyPath $dll -WorkingDirectory $work `
            -TestName "$name - Default configuration" -ExpectedLog "Running $name"

        if ($name -eq 'SmokeTest') {
            Test-PublishedApplication `
                -ProjectFile $projectFile `
                -ProjectName $name `
                -WorkingDirectory $work

            Test-ApplicationConfiguration `
                -AssemblyPath $dll `
                -ProjectFile $projectFile `
                -WorkingDirectory $work
        }

        Write-Success "Application validation passed: $name"
    }

    # Retain only the package that passed all validation steps.
    Copy-Item $package[0].FullName $destination

    Write-Host ''
    Write-Success 'All template validation checks passed.'
    Write-Host "Runtime tests passed: $script:runtimeCount"
    Write-Host "Duration: $($timer.Elapsed.ToString('g'))"
    Write-Host "Validated applications: $($projectNames.Count)"
    Write-Host "Validated package: $destination/$($package[0].Name)"
}
finally {
    Pop-Location

    if ($KeepWorkspace) {
        Write-Host "Workspace retained: $work"
    }
    else {
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }
}
