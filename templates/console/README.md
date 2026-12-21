# NerdiqApplicationName

A production-oriented .NET console application with asynchronous execution, dependency injection, structured logging, configuration management, and graceful shutdown.

## Getting started

Install the [.NET 10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0)
to build and run the application.

Build and run the application:

```shell
dotnet build
dotnet run
```

Pass command-line arguments to the application:

```shell
dotnet run -- --Application:Name=Example
```

## Project structure

| Component | Responsibility |
|---|---|
| `Program.cs` | Composition root and application lifecycle |
| `Application/IRunner.cs` | Application execution contract |
| `Application/Runner.cs` | Application orchestration |
| `Application/ExitCodes.cs` | Process exit codes |
| `Configuration/ApplicationOptions.cs` | Strongly typed application configuration |
| `DependencyInjection/ServiceCollectionExtensions.cs` | Dependency registration |

Implement application orchestration in `Runner` and register additional services in `ServiceCollectionExtensions`.

Introduce dedicated services and abstractions as application complexity grows.

## Configuration

Configuration is loaded relative to the application binaries, independently of the caller's working directory.

Configuration sources include:

- `appsettings.json`
- `appsettings.{Environment}.json`
- User Secrets in the Development environment
- Environment variables
- Command-line arguments

Later configuration sources override earlier ones.

Use `DOTNET_ENVIRONMENT` to select the environment. The supplied launch
profile uses `Development` for local execution. Launch profiles are
development tooling settings, not deployment configuration.

Use `ApplicationOptions` for strongly typed and validated application settings.

### Local development secrets

Store local development secrets using:

```shell
dotnet user-secrets set "Example:ApiKey" "your-api-key"
```

User Secrets are intended for local development only. Use an appropriate
secret management solution for production.

Never commit credentials or secrets to source control.

### Local configuration files

The project excludes local configuration files matching:

- `appsettings.Local.json`
- `appsettings.*.Local.json`

These files are not copied to the build or publish output. The application
does not add a dedicated configuration provider for these local override
files.

Git ignore rules alone do not prevent files from being included in
deployment artifacts. Review project-specific configuration and
publishing requirements when extending the application.

## Logging

Structured logging is provided by Serilog.

- **stderr:** Diagnostic and operational logging.
- **stdout:** Application results and machine-readable output.

Configure log levels and sinks through `appsettings.json` and environment-specific configuration files.

Keep stdout free of diagnostic messages to support scripting, automation, and output redirection.

## Application lifecycle

The application uses the .NET Generic Host to manage dependency injection, configuration, logging, and graceful shutdown.

Propagate the provided `CancellationToken` to asynchronous operations and return an appropriate exit code from the runner.

### Exit codes

| Code | Meaning |
|---|---|
| `0` | Successful execution |
| `1` | Application failure |
| `2` | Invalid arguments (reserved for application use) |
| `130` | Application cancelled |

## Publishing

Create a release build for deployment:

```shell
dotnet publish -c Release
```

The default publish operation produces a framework-dependent deployment
that requires the compatible .NET runtime on the target system.

Deploy the contents of the publish directory together with the required
non-sensitive configuration. Provide production secrets separately
through the deployment environment or an appropriate secret management
solution.

Review the published files before distribution and do not include
credentials, development secrets, or machine-specific configuration.
