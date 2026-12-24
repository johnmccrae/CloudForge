using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.Testing;

namespace CloudForge.IntegrationTests;

public class DiscoveryTests
{
    [Fact]
    public async Task RootAdvertisesWorkingEndpointsForTheSameApplication()
    {
        using var factory = new WebApplicationFactory<Program>();
        using var client = factory.CreateClient();
        var root = await client.GetFromJsonAsync<JsonElement>("/");
        var endpoints = root.GetProperty("endpoints");
        Assert.Equal("/health", endpoints.GetProperty("health").GetString());
        Assert.Equal("/version", endpoints.GetProperty("version").GetString());

        var version = await client.GetFromJsonAsync<JsonElement>(endpoints.GetProperty("version").GetString());
        Assert.Equal(root.GetProperty("application").GetString(), version.GetProperty("application").GetString());
        Assert.False(string.IsNullOrWhiteSpace(version.GetProperty("version").GetString()));
    }
}
