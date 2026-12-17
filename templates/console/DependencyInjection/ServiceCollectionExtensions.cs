using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using NerdiqConsole.Application;
using NerdiqConsole.Configuration;

namespace NerdiqConsole.DependencyInjection;

internal static class ServiceCollectionExtensions
{
    public static IServiceCollection AddApplicationServices(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddOptions<ApplicationOptions>()
            .Bind(configuration.GetSection(ApplicationOptions.SectionName))
            .ValidateDataAnnotations()
            .ValidateOnStart();

        services.AddScoped<IRunner, Runner>();

        return services;
    }
}
