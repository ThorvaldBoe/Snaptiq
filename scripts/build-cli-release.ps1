[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$VersionTag,

    [string[]]$Runtimes = @(
        "win-x64",
        "linux-x64",
        "osx-x64",
        "osx-arm64"
    ),

    [string]$OutputRoot = "artifacts\releases"
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

function Invoke-External {
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,

        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    & $FilePath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$FilePath exited with code $LASTEXITCODE."
    }
}

function Normalize-VersionTag {
    param([string]$RawVersionTag)

    $trimmed = $RawVersionTag.Trim()
    if ([string]::IsNullOrWhiteSpace($trimmed)) {
        throw "VersionTag must not be empty."
    }

    if ($trimmed.StartsWith("v")) {
        $versionTag = $trimmed
        $version = $trimmed.Substring(1)
    }
    else {
        $version = $trimmed
        $versionTag = "v$trimmed"
    }

    if ($version -notmatch '^\d+\.\d+\.\d+$') {
        throw "VersionTag must be in vMAJOR.MINOR.PATCH or MAJOR.MINOR.PATCH format."
    }

    return @{
        VersionTag = $versionTag
        Version = $version
    }
}

function Get-PlatformLabel {
    param([string]$Runtime)

    switch ($Runtime) {
        "win-x64" { return "Windows x64" }
        "linux-x64" { return "Linux x64" }
        "osx-x64" { return "macOS Intel" }
        "osx-arm64" { return "macOS Apple Silicon" }
        default { return $Runtime }
    }
}

$normalized = Normalize-VersionTag -RawVersionTag $VersionTag
$versionTag = $normalized.VersionTag
$version = $normalized.Version

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$resolvedOutputRoot = if ([System.IO.Path]::IsPathRooted($OutputRoot)) {
    $OutputRoot
}
else {
    Join-Path $repoRoot $OutputRoot
}
$solutionPath = Join-Path $repoRoot "Snaptiq.sln"
$cliProjectPath = Join-Path $repoRoot "src\Snaptiq.Cli\Snaptiq.Cli.csproj"
$releaseRoot = Join-Path $resolvedOutputRoot $versionTag
$publishRoot = Join-Path $releaseRoot "publish"
$packageRoot = Join-Path $releaseRoot "package"
$dotnetArtifactsRoot = Join-Path $releaseRoot "dotnet-artifacts"

New-Item -ItemType Directory -Force -Path $publishRoot | Out-Null
New-Item -ItemType Directory -Force -Path $packageRoot | Out-Null
New-Item -ItemType Directory -Force -Path $dotnetArtifactsRoot | Out-Null

Write-Host "Restoring solution..."
Invoke-External -FilePath "dotnet" -Arguments @(
    "restore",
    $solutionPath,
    "--artifacts-path",
    $dotnetArtifactsRoot
)

Write-Host "Building solution in Release configuration..."
Invoke-External -FilePath "dotnet" -Arguments @(
    "build",
    $solutionPath,
    "-c",
    "Release",
    "--no-restore",
    "--artifacts-path",
    $dotnetArtifactsRoot
)

Write-Host "Running tests in Release configuration..."
Invoke-External -FilePath "dotnet" -Arguments @(
    "test",
    $solutionPath,
    "-c",
    "Release",
    "--no-build",
    "--artifacts-path",
    $dotnetArtifactsRoot
)

$artifacts = @()

foreach ($runtime in $Runtimes) {
    $artifactBaseName = "snaptiq-cli-$runtime-$versionTag"
    $runtimePublishDir = Join-Path $publishRoot $runtime
    $runtimePackageDir = Join-Path $packageRoot $artifactBaseName
    $zipPath = Join-Path $releaseRoot "$artifactBaseName.zip"

    if (Test-Path $runtimePublishDir) {
        Remove-Item -LiteralPath $runtimePublishDir -Recurse -Force
    }

    if (Test-Path $runtimePackageDir) {
        Remove-Item -LiteralPath $runtimePackageDir -Recurse -Force
    }

    if (Test-Path $zipPath) {
        Remove-Item -LiteralPath $zipPath -Force
    }

    Write-Host "Publishing $runtime..."
    Invoke-External -FilePath "dotnet" -Arguments @(
        "publish",
        $cliProjectPath,
        "-c",
        "Release",
        "-r",
        $runtime,
        "--self-contained",
        "true",
        "--artifacts-path",
        $dotnetArtifactsRoot,
        "-p:PublishSingleFile=true",
        "-p:PublishTrimmed=false",
        "-p:Version=$version",
        "-p:InformationalVersion=$version",
        "-o",
        $runtimePublishDir
    )

    New-Item -ItemType Directory -Force -Path $runtimePackageDir | Out-Null
    Get-ChildItem -LiteralPath $runtimePublishDir -Force | Copy-Item -Destination $runtimePackageDir -Recurse -Force

    Compress-Archive -Path $runtimePackageDir -DestinationPath $zipPath -CompressionLevel Optimal
    $artifacts += [pscustomobject]@{
        Runtime = $runtime
        Label = Get-PlatformLabel -Runtime $runtime
        ZipPath = $zipPath
        FileName = Split-Path -Path $zipPath -Leaf
    }
}

$releaseNotesPath = Join-Path $releaseRoot "release-notes.md"
$markdownCodeQuote = [char]96
$downloadLines = ($artifacts | ForEach-Object {
    "- $($_.Label): $markdownCodeQuote$($_.FileName)$markdownCodeQuote"
}) -join [Environment]::NewLine

$releaseNotes = @(
    "# Snaptiq CLI $versionTag",
    '',
    'Initial public CLI release.',
    '',
    'Snaptiq fixes PNG alpha transparency issues commonly found in print-on-demand workflows.',
    '',
    '## Downloads',
    '',
    $downloadLines,
    '',
    '## Basic usage',
    '',
    '```bash',
    'snaptiq --help',
    '```'
) -join [Environment]::NewLine

Set-Content -LiteralPath $releaseNotesPath -Value $releaseNotes

Write-Host ""
Write-Host "Release artifacts created in $releaseRoot"
$artifacts | ForEach-Object { Write-Host " - $($_.ZipPath)" }
Write-Host " - $releaseNotesPath"
