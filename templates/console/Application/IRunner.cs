namespace NerdiqConsole.Application;

public interface IRunner
{
    Task<int> RunAsync(CancellationToken cancellationToken);
}
