using DryIoc.Microsoft.DependencyInjection;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using NerdiqConsole.Application;
using NerdiqConsole.DependencyInjection;
using Serilog;
using Serilog.Events;
using System.Globalization;

namespace NerdiqConsole;

internal static class Program
{
    public static async Task<int> Main(string[] args)
    {
        // Capture early startup failures and reserve stdout for application output
        // before the host and its logging infrastructure have been initialized.
        Log.Logger = new LoggerConfiguration()
            .MinimumLevel.Debug()
            .WriteTo.Console(
                formatProvider: CultureInfo.InvariantCulture,
                standardErrorFromLevel: LogEventLevel.Verbose)
            .CreateBootstrapLogger();

        // Keep the host alive until exception handling is complete.
        IHost? host = null;
        var stoppingCancellationToken = CancellationToken.None;

        try
        {
            Log.Debug("Initializing application host");

            host = BuildHost(args);

            Log.Debug("Starting application host");

            // Propagate host shutdown signals, including Ctrl+C and SIGTERM to the application runner.
            var lifetime = host.Services.GetRequiredService<IHostApplicationLifetime>();

            stoppingCancellationToken = lifetime.ApplicationStopping;

            await host.StartAsync();

            Log.Debug("Application host started");

            int exitCode;

            try
            {
                exitCode = await RunAsync(host.Services, stoppingCancellationToken);
            }
            finally
            {
                // Allow graceful shutdown even if cancellation has already been requested.
                await host.StopAsync();
            }

            Log.Debug("Application execution completed with exit code {ExitCode}", exitCode);

            return exitCode;
        }
        catch (OperationCanceledException)
            when (stoppingCancellationToken.IsCancellationRequested)
        {
            // Distinguish application shutdown from unrelated cancellations.
            Log.Information("Application cancelled");

            return ExitCodes.Cancelled;
        }
        catch (Exception exception)
        {
            Log.Fatal(exception, "Application terminated unexpectedly");

            return ExitCodes.Failure;
        }
        finally
        {
            try
            {
                // Prefer asynchronous disposal when supported.
                if (host is IAsyncDisposable asyncDisposable)
                {
                    await asyncDisposable.DisposeAsync();
                }
                else
                {
                    host?.Dispose();
                }
            }
            finally
            {
                // Ensure buffered log events are flushed before exiting.
                await Log.CloseAndFlushAsync();
            }
        }
    }


    /// <summary>
    /// Configures and builds the application host.
    /// </summary>
    private static IHost BuildHost(string[] args)
    {
        // Resolve configuration relative to the application binaries
        // rather than the caller's working directory.
        var builder = Host.CreateApplicationBuilder(
            new HostApplicationBuilderSettings
            {
                Args = args,
                ContentRootPath = AppContext.BaseDirectory
            });

        // Replace the default DI container with DryIoc.
        builder.ConfigureContainer(new DryIocServiceProviderFactory());

        // Replace bootstrap logging with the configured Serilog pipeline.
        builder.Services.AddSerilog((services, configuration) =>
            configuration
                .ReadFrom.Configuration(builder.Configuration)
                .ReadFrom.Services(services)
                .Enrich.FromLogContext());

        // Register application-specific services and options.
        builder.Services.AddApplicationServices(builder.Configuration);

        return builder.Build();
    }

    /// <summary>
    /// Executes the application within a dedicated service scope.
    /// </summary>
    private static async Task<int> RunAsync(
        IServiceProvider serviceProvider,
        CancellationToken cancellationToken)
    {
        // Execute the application within a dedicated scope to support
        // scoped services and asynchronous resource disposal.
        await using var scope = serviceProvider.CreateAsyncScope();

        var runner = scope.ServiceProvider.GetRequiredService<IRunner>();

        return await runner.RunAsync(cancellationToken);
    }
}
