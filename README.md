# Nerdiq.Templates

[![.NET](https://img.shields.io/badge/.NET-10-512BD4)](https://dotnet.microsoft.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://github.com/Joemansland/Nerdiq.Templates/blob/main/LICENSE)

**Architecture as a Template.**

Opinionated, production-oriented .NET application templates with async-first execution, dependency injection, structured logging, convention-based configuration, and graceful shutdown.

## Overview

Nerdiq.Templates bridges the gap between minimal .NET project templates and full application frameworks. It provides a practical engineering foundation while leaving developers in control of their source code, dependencies, and architecture.

### Available templates

| Template | Short name | Target framework |
| --- | --- | --- |
| Nerdiq Console Application | `nerdiq-console` | .NET 10 |

#### nerdiq-console

Unlike `dotnet new console`, the Nerdiq Console Application template includes a configured Generic Host, dependency injection, structured logging, and an explicit application lifecycle. No Nerdiq runtime library is required.

##### Features

- Explicit asynchronous entry point (`Task<int> Main`).
- .NET Generic Host with DryIoc dependency injection.
- Serilog bootstrap and configuration-based structured logging.
- Strongly typed options with startup validation.
- Environment-specific configuration and development-time User Secrets.
- Cooperative cancellation, graceful shutdown, and asynchronous disposal.
- Meaningful process exit codes and diagnostic output on stderr.
- EditorConfig, Git conventions, and .NET static code analysis.
- Independent, editable generated source code.


## Getting started

### Prerequisites

To install the template and develop generated applications, use the
[.NET 10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0).

To develop and validate this repository, also install:

- PowerShell 7.4 or later
- Git

Generated applications do not depend on PowerShell.

### Installation

Install the template package from NuGet.org:

```sh
dotnet new install Nerdiq.Templates
```

For a version that has not yet been published, follow the local development instructions below.


### Usage

```sh
dotnet new nerdiq-console -n MyCli -o MyCli
cd MyCli
dotnet run
```

Use `dotnet new nerdiq-console --help` to discover available options. Standard template options such as `--name`, `--output`, and `--force` are provided by the .NET template engine. Use `--force` only when intentionally overwriting conflicting files.


## Project structure

A generated console application follows a lightweight,
responsibility-oriented structure:

    MyCli/
    ├── Application/
    │   ├── ExitCodes.cs
    │   ├── IRunner.cs
    │   └── Runner.cs
    ├── Configuration/
    │   └── ApplicationOptions.cs
    ├── DependencyInjection/
    │   └── ServiceCollectionExtensions.cs
    ├── Properties/
    │   └── launchSettings.json
    ├── appsettings.json
    ├── appsettings.Development.json
    ├── MyCli.csproj
    └── Program.cs

`Program.cs` is the composition root. Implement application
orchestration in `Runner` and register additional services
in `ServiceCollectionExtensions`.

Introduce dedicated services and abstractions as application
complexity grows.

## Configuration

Configuration uses the standard .NET Generic Host providers, including JSON files, environment variables, development-time User Secrets, and command-line configuration.

```json
{
  "Application": {
    "Name": "MyCli"
  }
}
```

Configuration files are resolved relative to the application binaries rather than the caller's working directory. `DOTNET_ENVIRONMENT` selects the environment; the supplied launch profile selects `Development` for local execution. Launch profiles are development tooling settings, not deployment configuration.

Each generated project receives its own User Secrets ID. Never commit credentials or secrets to source control. User Secrets are intended for local development, not production secret storage.

Local configuration files matching `appsettings.Local.json` or
`appsettings.*.Local.json` are excluded from the build and publish output
of generated applications. The template does not add a dedicated
configuration provider for these files.

Use User Secrets for development and an appropriate secret management
solution for production. Review application-specific configuration and
deployment requirements before distributing a generated application.


## Application lifecycle

The entry point initializes bootstrap logging, builds and starts the Generic Host, executes the application runner within an asynchronous service scope, and stops and disposes the host before flushing logging resources.

The runner receives the host's application-stopping cancellation token. Application services should propagate it to cancellable operations.

| Exit code | Meaning |
| --- | --- |
| `0` | Success |
| `1` | Unexpected failure |
| `2` | Invalid arguments (reserved for application use) |
| `130` | Cooperative application cancellation |


## Logging

Serilog is configured through `appsettings.json` and environment-specific overrides. Diagnostic output is directed to stderr by default, leaving stdout available for application results. Application services can use `ILogger<T>` without directly depending on Serilog APIs.


## Dependency injection

DryIoc integrates with the standard Microsoft dependency injection abstractions. Register application-specific dependencies in `AddApplicationServices` and use constructor injection. The runner is registered as a scoped service.


## Code quality

Generated projects include consistent formatting conventions, Git line-ending rules, nullable reference types, and .NET analyzers. These settings are starting points and may be adapted to project requirements.


## Design philosophy

**Opinionated defaults. Minimal boilerplate. Explicit responsibilities.**

Nerdiq provides the foundation. Developers own the architecture.

See the [design philosophy](https://github.com/Joemansland/Nerdiq.Templates/blob/main/docs/design-philosophy.md) for the architectural principles and engineering decisions behind Nerdiq.Templates.


## Local development

Clone the repository and build the template source:

```sh
git clone https://github.com/Joemansland/Nerdiq.Templates.git
cd Nerdiq.Templates
dotnet build templates/console/NerdiqConsole.csproj -c Release -warnaserror
dotnet pack Nerdiq.Templates.csproj -c Release -o artifacts -warnaserror
```

Install the resulting local development package (replace the version if necessary):

```sh
dotnet new install artifacts/Nerdiq.Templates.0.1.0.nupkg
```

Generate and run a test application in a directory outside the repository to verify that it is self-contained. Uninstall the template package when finished:

```sh
dotnet new uninstall Nerdiq.Templates
```

### Automated validation

The recommended pre-commit validation runs both the package hardening
and package identity test suites from the repository root:

```powershell
pwsh -NoProfile -File ./scripts/Test-PackageHardening.ps1
pwsh -NoProfile -File ./scripts/Test-PackageIdentity.ps1
```

On Windows, equivalent CMD entry points are available:

```cmd
.\scripts\Test-PackageHardening.cmd
.\scripts\Test-PackageIdentity.cmd
```

The Windows wrappers use a shared `Run-PowerShell.cmd` launcher for
PowerShell availability checks, argument forwarding, and exit code
propagation.

#### Template validation

`Test-Template.ps1` covers:

- Template source builds with warnings treated as errors.
- NuGet package creation and strict package content validation.
- Template installation in an isolated template environment.
- Application generation using common project naming conventions.
- Generated project structure and unique User Secrets identifiers.
- Application builds and runtime execution.
- Configuration sources, precedence, and environment isolation.
- Startup validation and success and failure exit codes.
- Separation of diagnostic output and application results.
- Framework-dependent publishing and published application execution.
- Exclusion of local configuration files from build and publish outputs.

To run template validation independently:

```powershell
pwsh -NoProfile -File ./scripts/Test-Template.ps1
```

On Windows:

```cmd
.\scripts\Test-Template.cmd
```

Successfully validated template packages are available in
`artifacts/validated/`. These are local artifacts, not published releases.

To retain the temporary validation workspace for troubleshooting, use:

```powershell
pwsh -NoProfile -File ./scripts/Test-Template.ps1 -KeepWorkspace
```

#### Package hardening

The packaging project uses an explicit allowlist of distributable files
rather than including the template directory through a broad wildcard.
An independent archive content check rejects missing, duplicate, or
unexpected entries, while allowing the expected NuGet-generated metadata.

`Test-PackageHardening.ps1` creates synthetic files to verify that local,
generated, and potentially sensitive files are excluded from the template
package. It includes the complete template validation suite and cleans up
its test fixtures.

This complements Git ignore rules; files do not become safe to distribute
simply because they are excluded from source control.

#### Package identity validation

`Test-PackageIdentity.ps1` executes the actual package identity
validation logic from the publishing workflow against valid and invalid
test packages. It checks package identity and version, archive structure,
and embedded NuSpec metadata, including malformed XML, ambiguous
metadata, and prohibited DTD processing.

The suite also tests the release tag pattern directly from the workflow,
covering valid and invalid formats, Unicode digits, leading zeros,
and trailing whitespace.

The tests verify that rejected packages do not produce a validated
publishing path. No NuGet authentication is required to run them.

#### Continuous integration

GitHub Actions runs package hardening and package identity validation
on Windows, Linux, and macOS. Both suites should pass before changes
are merged.


## Releasing

The GitHub Actions release workflow is designed to validate and publish
packages using NuGet Trusted Publishing with OpenID Connect.

Package creation, verification, and publishing are separate jobs.
The publishing job downloads the previously verified artifact rather than
rebuilding it. Only that job receives OIDC token permissions.

The workflow also supports a manual dry run from `main` to validate a
package without authenticating to NuGet or publishing it.

See the [release guide](https://github.com/Joemansland/Nerdiq.Templates/blob/main/docs/releasing.md) for versioning, required
repository configuration, validation, publishing, and post-release
verification.


## Roadmap

Planned improvements include configurable dependency injection and logging providers, application profiles, optional test projects, and additional .NET templates. These features are not part of the initial foundation.


## Contributing

Issues and pull requests are welcome. Keep changes focused, preserve the independence of generated applications, and run both validation suites before submitting changes.

When intentionally adding or removing template files, update the packaging allowlist and the independent package content validation accordingly.


## Security

To report a security vulnerability, please follow the
[Security Policy](https://github.com/Joemansland/Nerdiq.Templates/blob/main/SECURITY.md).

Do not disclose vulnerability details through public issues
or pull requests before coordinated disclosure.


## License

Licensed under the [MIT License](https://github.com/Joemansland/Nerdiq.Templates/blob/main/LICENSE).


## Author

**nerdiq - Joachim Buehler** · [GitHub](https://github.com/Joemansland)
