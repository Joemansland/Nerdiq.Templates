using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using NerdiqConsole.Configuration;

namespace NerdiqConsole.Application;

internal sealed class Runner(ILogger<Runner> logger, IOptions<ApplicationOptions> options) : IRunner
{
    public Task<int> RunAsync(CancellationToken cancellationToken)
    {
        cancellationToken.ThrowIfCancellationRequested();

        if (logger.IsEnabled(LogLevel.Information))
        {
            logger.LogInformation("Running {Application}", options.Value.Name);
        }

        // Implement application logic here.
        // Delegate complex operations to dedicated services.

        return Task.FromResult(ExitCodes.Success);
    }
}
