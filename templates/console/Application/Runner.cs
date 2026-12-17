using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using NerdiqConsole.Configuration;

namespace NerdiqConsole.Application;

internal sealed partial class Runner(
    ILogger<Runner> logger,
    IOptions<ApplicationOptions> options) : IRunner
{
    public Task<int> RunAsync(CancellationToken cancellationToken)
    {
        cancellationToken.ThrowIfCancellationRequested();

        LogRunning(logger, options.Value.Name);

        // Implement application logic here.
        // Delegate complex operations to dedicated services.

        return Task.FromResult(ExitCodes.Success);
    }

    [LoggerMessage(EventId = 1000, Level = LogLevel.Information, Message = "Running {Application}")]
    private static partial void LogRunning(ILogger logger, string application);
}
