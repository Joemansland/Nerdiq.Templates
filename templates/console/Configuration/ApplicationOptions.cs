using System.ComponentModel.DataAnnotations;

namespace NerdiqConsole.Configuration;

public sealed class ApplicationOptions
{
    public const string SectionName = "Application";

    [Required]
    public string Name { get; set; } = "NerdiqApplicationName";
}
