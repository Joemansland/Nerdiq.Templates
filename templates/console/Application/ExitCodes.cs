namespace NerdiqConsole.Application;

/// <summary>
/// Defines process exit codes for callers, scripts, and automation pipelines.
/// </summary>
public static class ExitCodes
{
    public const int Success = 0;
    public const int Failure = 1;
    public const int InvalidArguments = 2;

    // Conventional exit code for interruption by Ctrl+C.
    public const int Cancelled = 130;
}
