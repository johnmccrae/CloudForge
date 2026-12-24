using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.Testing;
using Reqnroll;

namespace CloudForge.AcceptanceTests;

[Binding]
public sealed class ApiSteps : IDisposable
{
    private readonly WebApplicationFactory<Program> factory = new();
    private HttpResponseMessage response = null!;

    [When("I request {string}")]
    public async Task Request(string path)
    {
        using var client = factory.CreateClient();
        response = await client.GetAsync(path);
    }

    [Then("the response status is {int}")]
    public void CheckStatus(int expected) => Assert.Equal(expected, (int)response.StatusCode);

    [Then("the JSON field {string} is {string}")]
    public async Task CheckField(string field, string expected)
    {
        var body = await response.Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal(expected, body.GetProperty(field).GetString());
    }

    public void Dispose()
    {
        response?.Dispose();
        factory.Dispose();
    }
}
