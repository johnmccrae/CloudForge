var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();

const string application = Program.ApplicationName;
const string health = "/health";
const string version = "/version";

app.MapGet("/", () => new
{
    application,
    description = "A cloud-native platform engineering reference implementation.",
    endpoints = new { health, version }
});

app.MapGet(health, () => new { status = "healthy" });

app.MapGet(version, GetVersion);

app.Run();

public partial class Program
{
    public const string ApplicationName = "CloudForge";
    public static VersionResponse GetVersion() => new(ApplicationName, "0.1.0");
}

public record VersionResponse(string Application, string Version);
