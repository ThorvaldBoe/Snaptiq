# Feature Specification: Publish Snaptiq CLI with GitHub Releases

## Scope
This specification covers publishing the Snaptiq CLI as downloadable release artifacts.

This applies to:

- `src/Snaptiq.Cli`
- GitHub release workflow/configuration
- Release documentation
- Optional integration guidance for the ArtsyVista website download button

This does not apply to:

- Snaptiq Web runtime behavior
- Snaptiq Core image processing logic, except where required for build/test validation
- ArtsyVistaWeb implementation, except for documenting the expected download target

---

## Summary
Create a repeatable release process for the Snaptiq CLI.

The preferred distribution channel is **GitHub Releases** in the `ThorvaldBoe/Snaptiq` repository.

Each release should provide downloadable CLI ZIP artifacts for supported platforms.

The ArtsyVista website can then link its existing download button to either:

- the latest Snaptiq GitHub release page, or
- a specific release asset URL later if platform-specific download buttons are added.

---

## Purpose
Snaptiq currently has a web tool and a CLI project. The web tool can be embedded into ArtsyVista, but the CLI should be distributed in a way that is standard, versioned, and suitable for open-source users.

GitHub Releases provide:

- Versioned downloads
- Public release history
- Stable source of truth for CLI artifacts
- A natural path toward automated publishing
- A simple target for the ArtsyVista download button

---

## Release Strategy
Use semantic version tags such as:

```text
v0.1.0
v0.1.1
v0.2.0
```

A release is created from a Git tag.

Initial release target:

```text
v0.1.0
```

---

## Versioning Policy
Use repository-level semantic versioning for Snaptiq releases.

Snaptiq currently has one product family:

```text
Snaptiq
├── Core
├── CLI
└── Web tool
```

Even though the CLI and web tool are delivered differently, they share the same purpose and core behavior. They should not be versioned independently yet.

The Git tag is the source of truth for released versions.

When a tag like `v0.1.0` is pushed:

- Extract `0.1.0` from the tag.
- Use `0.1.0` as the release version.
- Use `0.1.0` for .NET publish version properties.
- Use `0.1.0` in artifact filenames.
- Use `v0.1.0` or `0.1.0` in the GitHub Release title.
- Do not require manually editing project files for each release.

Recommended version format:

```text
vMAJOR.MINOR.PATCH
```

Examples:

```text
v0.1.0
v0.1.1
v0.2.0
v1.0.0
```

### Version Meaning

Before `v1.0.0`, Snaptiq should be considered pre-stable. Breaking changes are acceptable, but they should still be documented in release notes.

Use this practical interpretation:

| Version change | Meaning | Example |
|---|---|---|
| Patch | Bug fix, documentation fix, packaging fix, small UI fix | `v0.1.0` → `v0.1.1` |
| Minor | New feature or meaningful behavior improvement | `v0.1.1` → `v0.2.0` |
| Major | Stable breaking change after `v1.0.0` | `v1.0.0` → `v2.0.0` |

Examples:

Patch release:

```text
v0.1.0 → v0.1.1
```

Suitable for:

- Fixing CLI argument parsing
- Fixing output filename handling
- Fixing release packaging
- Updating documentation

Minor release:

```text
v0.1.1 → v0.2.0
```

Suitable for:

- Adding batch processing
- Adding new CLI options
- Adding web full screen preview
- Adding background color preview

Major release:

```text
v1.0.0 → v2.0.0
```

Suitable for:

- Breaking established CLI arguments after Snaptiq is stable
- Breaking expected output behavior after Snaptiq is stable

### First Stable Version
Use `v1.0.0` only when the tool has a reasonably stable user-facing contract:

- CLI arguments feel right.
- Output behavior is trusted.
- Web tool is stable.
- Download/release process works.
- README is clear.
- It is acceptable for users to depend on the current behavior.

Until then, stay in `0.x` versions.

### .NET Version Stamping
During automated release builds, the workflow should pass version properties derived from the Git tag to `dotnet publish`.

Example for tag `v0.1.0`:

```bash
dotnet publish src/Snaptiq.Cli/Snaptiq.Cli.csproj \
  -c Release \
  -p:Version=0.1.0 \
  -p:InformationalVersion=0.1.0
```

If runtime-specific publishing is used, these properties should be included in each publish command.

Optional future improvement:

- Add `Directory.Build.props` for shared default project metadata.

However, the release workflow should not require manually changing `Directory.Build.props`, `.csproj`, or `package.json` for every release. The tag should remain the release source of truth.

---

## Artifact Strategy
Publish the CLI as platform-specific ZIP files.

Recommended initial artifacts:

```text
snaptiq-cli-win-x64-v0.1.0.zip
snaptiq-cli-linux-x64-v0.1.0.zip
snaptiq-cli-osx-x64-v0.1.0.zip
snaptiq-cli-osx-arm64-v0.1.0.zip
```

If a smaller first release is preferred, it is acceptable to start with Windows only:

```text
snaptiq-cli-win-x64-v0.1.0.zip
```

The release workflow should be designed so more platforms can be added without changing the overall release process.

---

## Publish Configuration
The CLI should be published using .NET publish.

Recommended approach:

- Release configuration
- Platform-specific runtime identifier
- Self-contained binary
- Single-file publish where practical
- Version values derived from the Git tag

Example command:

```bash
dotnet publish src/Snaptiq.Cli/Snaptiq.Cli.csproj \
  -c Release \
  -r win-x64 \
  --self-contained true \
  /p:PublishSingleFile=true \
  /p:PublishTrimmed=false \
  /p:Version=0.1.0 \
  /p:InformationalVersion=0.1.0
```

Recommended runtime identifiers:

```text
win-x64
linux-x64
osx-x64
osx-arm64
```

Use `PublishTrimmed=false` initially to reduce the risk of runtime issues. Trimming may be revisited later after release behavior is proven.

---

## GitHub Actions Workflow
Add a GitHub Actions workflow that builds release artifacts when a version tag is pushed.

Suggested path:

```text
.github/workflows/release-cli.yml
```

Trigger:

```yaml
on:
  push:
    tags:
      - "v*.*.*"
```

Workflow responsibilities:

1. Check out repository.
2. Extract version from the Git tag.
3. Install/setup the required .NET SDK.
4. Restore dependencies.
5. Run tests.
6. Publish CLI for each target runtime using the extracted version.
7. Package each publish output as a ZIP file with the extracted version in the filename.
8. Create or update a GitHub Release for the tag.
9. Upload ZIP artifacts to the GitHub Release.

---

## Validation Before Release
The workflow should fail if tests fail.

Recommended validation steps:

```bash
dotnet restore Snaptiq.sln
dotnet build Snaptiq.sln -c Release --no-restore
dotnet test Snaptiq.sln -c Release --no-build
```

If web tests are fast and stable, they may also be included:

```bash
npm ci
npm run web:test
```

The CLI release should not depend on web build success unless the project intentionally treats the repository as one unified release unit.

Recommended initial choice:

- Require .NET build/tests.
- Do not require web tests for CLI release unless already reliable in CI.

---

## Release Contents
Each GitHub Release should include:

- Release title, e.g. `Snaptiq CLI v0.1.0`
- Short summary of what Snaptiq CLI does
- List of downloadable artifacts
- Basic usage example
- Notes about supported platforms
- Notes about breaking changes if the release changes expected behavior

Example release notes:

```markdown
# Snaptiq CLI v0.1.0

Initial public CLI release.

Snaptiq fixes PNG alpha transparency issues commonly found in print-on-demand workflows.

## Downloads

- Windows x64: `snaptiq-cli-win-x64-v0.1.0.zip`
- Linux x64: `snaptiq-cli-linux-x64-v0.1.0.zip`
- macOS Intel: `snaptiq-cli-osx-x64-v0.1.0.zip`
- macOS Apple Silicon: `snaptiq-cli-osx-arm64-v0.1.0.zip`

## Basic usage

```bash
snaptiq --help
```
```

---

## README Updates
Update `README.md` with a section for CLI downloads.

Recommended section:

```markdown
## Snaptiq CLI

Download the latest CLI release from GitHub Releases:

https://github.com/ThorvaldBoe/Snaptiq/releases/latest

The CLI is distributed as platform-specific ZIP files.

After downloading, extract the ZIP and run:

```bash
snaptiq --help
```
```

If executable names are platform-specific, document them clearly.

---

## ArtsyVista Download Button
The ArtsyVista website already has a download button.

Recommended first target:

```text
https://github.com/ThorvaldBoe/Snaptiq/releases/latest
```

This is preferred initially because:

- It always points to the latest release.
- It avoids updating ArtsyVista for each version.
- It lets the user choose the correct platform artifact.

Future enhancement:

- Add platform-specific download buttons on ArtsyVista.
- Link each button directly to matching release assets.

---

## Manual Release Flow
Until the workflow is implemented, a manual release flow is acceptable.

Manual steps:

1. Ensure working tree is clean.
2. Run build and tests locally.
3. Decide the next version using the versioning policy.
4. Publish CLI for desired runtime(s), passing the selected version to .NET publish if practical.
5. ZIP publish output using the selected version in the filename.
6. Create a Git tag, e.g. `v0.1.0`.
7. Push the tag.
8. Create a GitHub Release from the tag.
9. Upload ZIP artifact(s).
10. Update README if needed.
11. Point ArtsyVista download button to `https://github.com/ThorvaldBoe/Snaptiq/releases/latest`.

---

## Automated Release Flow
Once GitHub Actions release automation is implemented, the release flow should be:

```bash
git checkout main
git pull
git tag v0.1.0
git push origin v0.1.0
```

The workflow should then:

1. Extract `0.1.0` from `v0.1.0`.
2. Build and test the solution.
3. Publish the CLI using version `0.1.0`.
4. Name artifacts with `v0.1.0` or `0.1.0` consistently.
5. Create the GitHub Release.
6. Upload artifacts.

---

## Acceptance Criteria

### Versioning

- Git tags are the source of truth for released versions.
- Workflow supports semantic version tags like `v0.1.0`.
- Workflow extracts `0.1.0` from `v0.1.0`.
- Extracted version is passed to `dotnet publish` as `Version` and `InformationalVersion`.
- Release artifacts include the release version in their filenames.
- Release titles include the release version.
- Releasing a new version does not require manually editing `.csproj`, `Directory.Build.props`, or `package.json`.

### Release Workflow

- A GitHub Actions workflow exists for CLI releases.
- Workflow runs when a semantic version tag like `v0.1.0` is pushed.
- Workflow builds Snaptiq CLI in Release configuration.
- Workflow runs .NET tests before publishing artifacts.
- Workflow publishes at least one platform artifact.
- Workflow creates a GitHub Release for the tag.
- Workflow uploads ZIP artifacts to the release.

### Artifact Naming

- Release artifacts use predictable names.
- Artifact names include:
  - `snaptiq-cli`
  - target platform/runtime
  - release version

Example:

```text
snaptiq-cli-win-x64-v0.1.0.zip
```

### Download Experience

- GitHub Releases page contains the CLI artifacts.
- README links to the latest release page.
- ArtsyVista can link to the latest release page without needing to host binaries directly.

### Safety

- Failed tests prevent release artifact publishing.
- Release process does not modify Snaptiq image processing behavior.
- Release process does not affect the web embed build.

---

## Non-Goals
This specification does not require:

- Independent versioning for Core, CLI, and Web
- Publishing to NuGet
- Publishing to npm
- Publishing to Homebrew
- Creating an installer/MSI
- Creating signed binaries
- Automatic update functionality inside the CLI
- ArtsyVista hosting binary downloads directly
- Platform-specific ArtsyVista download detection

These may be considered later if Snaptiq gets meaningful usage.

---

## Implementation Notes for Codex
Codex should inspect the existing repository before implementation.

Important files/directories likely involved:

```text
Snaptiq.sln
src/Snaptiq.Cli/
src/Snaptiq.Tests/
.github/workflows/
README.md
```

Codex should:

1. Determine the exact target framework used by `Snaptiq.Cli`.
2. Use the appropriate `actions/setup-dotnet` version.
3. Avoid changing CLI behavior unless required for publish compatibility.
4. Prefer a simple working release workflow over an over-engineered one.
5. Keep release automation isolated from the web embed deployment process.
6. Extract release version from the Git tag.
7. Pass the extracted version into .NET publish properties.
8. Avoid requiring manual version edits for every release.

If GitHub Actions cannot publish releases due to permission configuration, Codex should document the required repository setting:

```yaml
permissions:
  contents: write
```

The workflow should include this permission if it creates GitHub Releases.
