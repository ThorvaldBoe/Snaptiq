using Snaptiq.Cli;
using Snaptiq.Core;
using Xunit;

namespace Snaptiq.Tests;

public sealed class CliApplicationTests
{
    [Fact]
    public void Parse_NoArguments_ShowsHelp()
    {
        CliParseResult result = CliOptionsParser.Parse([]);

        Assert.True(result.ShowHelp);
        Assert.Equal(0, result.ExitCode);
        Assert.Null(result.ErrorMessage);
    }

    [Fact]
    public void Parse_InputOnly_UsesDefaultThreshold()
    {
        CliParseResult result = CliOptionsParser.Parse(["design.png"]);

        Assert.False(result.ShowHelp);
        Assert.NotNull(result.Options);
        Assert.Equal("design.png", result.Options.InputFile);
        Assert.Equal(ThresholdSettings.DefaultThreshold, result.Options.Threshold);
        Assert.Null(result.Options.OutputFile);
    }

    [Theory]
    [InlineData("--help")]
    [InlineData("-help")]
    [InlineData("-?")]
    public void Parse_HelpFlags_ShowHelp(string helpFlag)
    {
        CliParseResult result = CliOptionsParser.Parse([helpFlag]);

        Assert.True(result.ShowHelp);
        Assert.Equal(0, result.ExitCode);
    }

    [Fact]
    public void Parse_InvalidArguments_ShowHelpWithError()
    {
        CliParseResult result = CliOptionsParser.Parse(["--bogus"]);

        Assert.True(result.ShowHelp);
        Assert.Equal(1, result.ExitCode);
        Assert.Equal("Unknown option: --bogus", result.ErrorMessage);
    }

    [Fact]
    public void Run_InvalidArguments_WritesHelpToError()
    {
        StringWriter output = new();
        StringWriter error = new();

        int exitCode = CliApplication.Run(["--threshold"], output, error);

        Assert.Equal(1, exitCode);
        Assert.Equal(string.Empty, output.ToString());
        Assert.Contains("Missing value for --threshold.", error.ToString());
        Assert.Contains("Usage:", error.ToString());
    }
}
