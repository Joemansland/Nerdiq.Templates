# NerdiqApplicationName

A production-oriented .NET console application with asynchronous execution, dependency injection, structured logging, configuration management, and graceful shutdown.

## Getting started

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

Use `ApplicationOptions` for strongly typed and validated application settings.

Store local development secrets using:

```shell
dotnet user-secrets set "Example:ApiKey" "your-api-key"
```

Never commit credentials or secrets to source control.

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

Deploy the published application together with its required configuration files.
