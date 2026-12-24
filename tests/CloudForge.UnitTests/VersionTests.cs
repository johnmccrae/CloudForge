namespace CloudForge.UnitTests;

public class VersionTests
{
    [Fact]
    public void VersionIdentifiesCloudForgeAndUsesThreeNumericComponents()
    {
        var result = Program.GetVersion();

        Assert.Equal("CloudForge", result.Application);
        Assert.Matches(@"^[0-9]+\.[0-9]+\.[0-9]+$", result.Version);
    }
}
