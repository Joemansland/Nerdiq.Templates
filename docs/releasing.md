# Releasing Nerdiq.Templates

This document describes how to validate, version, and publish the Nerdiq.Templates NuGet package.

The release process is automated through GitHub Actions. Only successfully validated packages are published. Authentication uses NuGet Trusted Publishing (OpenID Connect), avoiding long-lived NuGet API keys in the repository.

## Prerequisites

- .NET 10 SDK
- PowerShell 7.4 or later
- Git
- GitHub repository access with permission to create releases
- A NuGet.org account authorized to publish `Nerdiq.Templates`


## Release infrastructure

| Component | Responsibility |
| --- | --- |
| `.github/workflows/ci.yml` | Validate changes on Windows, Linux, and macOS. |
| `.github/workflows/publish.yml` | Build, validate, and publish the package when a GitHub release is published. |
| `scripts/Test-Template.ps1` | Validate template source, package content, generated applications, configuration, and publishing. |
| `scripts/Test-Template.cmd` | Optional Windows entry point for template validation. |
| `scripts/Test-PackageHardening.ps1` | Verify package exclusion rules and execute the complete template validation process. |
| `scripts/Test-PackageHardening.cmd` | Optional Windows entry point for package hardening validation. |
| `Nerdiq.Templates.csproj` | Define package metadata and template content. |
| `CHANGELOG.md` | Document changes included in each release. |


## Initial setup

The following configuration is required once before the first automated release.

### GitHub environment

In the [repository settings](https://github.com/Joemansland/Nerdiq.Templates/settings), navigate to **Environments** and create an environment named `release`.

Configure the following environment secret:

| Name | Value |
| --- | --- |
| `NUGET_USER` | NuGet.org account username, not the email address. |

Consider restricting deployments to release tags matching `v*` and requiring approval where supported and appropriate.

The publishing job already declares `environment: release` and `id-token: write`. No permanent NuGet API key needs to be stored in GitHub.

### NuGet Trusted Publishing

Sign in to [NuGet.org](https://www.nuget.org/) and open the Trusted Publishing configuration for the publishing account.

Create a trusted publishing policy for GitHub Actions using the following values:

| Setting | Value |
| --- | --- |
| Repository owner | `Joemansland` |
| Repository | `Nerdiq.Templates` |
| Workflow file | `publish.yml` |
| Environment | `release` |
| Package ID, where requested | `Nerdiq.Templates` |

Ensure the policy authorizes the intended package and publishing account. For the initial publication, follow NuGet.org's new-package onboarding requirements and confirm that the package ID is available.

The policy must match the repository, workflow, and environment used by the publishing job.

See the [official NuGet Trusted Publishing documentation](https://learn.microsoft.com/en-us/nuget/nuget-org/trusted-publishing) for current setup requirements.

## Versioning

Nerdiq.Templates follows [Semantic Versioning](https://semver.org/).

| Change | Example |
| --- | --- |
| Patch: backward-compatible fixes | `0.1.0` → `0.1.1` |
| Minor: new functionality or templates | `0.1.0` → `0.2.0` |
| Major: incompatible changes after the stable release | `1.2.0` → `2.0.0` |
| Pre-release: experimental or preview versions | `0.2.0-preview.1` |

During initial development (`0.x`), breaking changes may occur in minor releases and must be documented explicitly.

Git release tags use a `v` prefix, for example `v0.1.0`. The publishing workflow removes this prefix and passes the resulting version to the validation script as `PackageVersion`.

The release tag is the authoritative package version for automated publishing. The version in the package project serves as the default for local packaging and should be kept consistent with the intended development version.

Published package versions must not be reused.

## Preparing a release

1. Complete and review the intended changes.
2. Update `CHANGELOG.md`, replacing the unreleased marker with the release version and date.
3. Review package metadata, documentation, and template content.
4. Confirm that no credentials, local configuration, or build artifacts are included in the package.
5. Run local validation using the intended release version.
6. Commit the release preparation changes and ensure CI succeeds on all supported operating systems.

### Local validation

From the repository root, run the complete validation process using the intended release version:

```powershell
pwsh -NoProfile -File ./scripts/Test-PackageHardening.ps1 -PackageVersion 0.1.0
```

On Windows, the optional command wrapper can also be used:

```powershell
.\scripts\Test-PackageHardening.cmd -PackageVersion 0.1.0
```

The package hardening script creates temporary test files representing potentially sensitive and machine-specific content. It then invokes the complete template validation process and verifies that these files are excluded from the distributable package.

The validation process covers:

- Template source builds with warnings treated as errors.
- NuGet package creation and content validation.
- Package exclusion rules and hardening.
- Template installation in an isolated template environment.
- Application generation using common project naming conventions.
- Generated project structure and unique User Secrets identifiers.
- Application builds and runtime execution.
- Configuration sources, precedence, and environment isolation.
- Startup validation and success and failure exit codes.
- Separation of diagnostic output and application results.
- Framework-dependent publishing and published application execution.

A successful run places the validated package in:

```text
artifacts/validated/Nerdiq.Templates.0.1.0.nupkg
```

Always confirm that the current validation run completed successfully. An existing package in the output directory alone is not evidence of a successful run.

Local validation does not publish anything to NuGet.org.


## Publishing a release

### Create the release tag

Ensure the working tree is clean and the intended commit has passed CI. Create and push an annotated tag:

```sh
git status
git tag -a v0.1.0 -m "Release 0.1.0"
git push origin v0.1.0
```

Replace `0.1.0` with the intended release version.

### Publish the GitHub release

Open the [GitHub releases page](https://github.com/Joemansland/Nerdiq.Templates/releases) and create a release for the existing tag.

- Tag: `v0.1.0`
- Release title: `v0.1.0`
- Release notes: corresponding changes from `CHANGELOG.md`
- Pre-release: enable only for a pre-release version

Publish the release to trigger the publishing workflow. Creating a tag or saving a draft release alone does not trigger publication.

### Automated publishing

The `Publish NuGet package` workflow performs the following steps:

1. Check out the release tag.
2. Install the .NET 10 SDK.
3. Validate the release tag and derive the package version.
4. Execute package hardening and complete template validation using `Test-PackageHardening.ps1`.
5. Authenticate with NuGet.org using `NuGet/login@v1` and OpenID Connect.
6. Publish the validated package using `dotnet nuget push`.

The workflow runs on Ubuntu. Cross-platform validation is performed separately by the CI workflow and must be checked before publishing the release.

If validation or authentication fails, the publishing step must not proceed.

## Post-release verification

After the publishing workflow succeeds:

1. Verify the package version and metadata on [NuGet.org](https://www.nuget.org/packages/Nerdiq.Templates).
2. Allow time for package indexing and availability.
3. Install the published version and generate a fresh application outside the repository.

```sh
dotnet new install Nerdiq.Templates::0.1.0
dotnet new nerdiq-console -n ReleaseSmokeTest -o ReleaseSmokeTest
cd ReleaseSmokeTest
dotnet build -c Release
dotnet run -c Release --no-build
```

Use a clean test environment where possible to avoid conflicts with locally installed template versions. Verify that the application builds and executes successfully and that diagnostic output remains separate from application output.

## Failed releases and recovery

| Failure | Action |
| --- | --- |
| Template validation fails | Correct the source or test failure and validate again before publishing a corrected release. |
| Trusted Publishing authentication fails | Check the account, policy, environment, workflow filename, and OIDC permissions. |
| Package version already exists | Verify whether the intended package was already published. Do not overwrite or reuse the version. |
| Published package contains a defect | Prepare a corrected release with a new version. Consider unlisting the defective version if necessary. |

A failed workflow may be rerun when the tagged source is unchanged and the failure was caused by transient infrastructure or configuration issues. If source changes are required, use a new release version rather than silently moving a published release tag.

## Release checklist

- [ ] Release version selected and changelog updated.
- [ ] Documentation and package metadata reviewed.
- [ ] Package content reviewed for unintended files and secrets.
- [ ] Local validation completed successfully.
- [ ] CI passed on Windows, Linux, and macOS.
- [ ] Git release tag created and pushed.
- [ ] GitHub release published.
- [ ] NuGet publishing workflow completed successfully.
- [ ] Published package verified on NuGet.org.
- [ ] Fresh application generated, built, and executed.

## Security principles

- Prefer short-lived credentials through Trusted Publishing over permanent API keys.
- Grant publishing permissions only to the release workflow.
- Publish only packages that have passed validation.
- Keep release tags and published package versions immutable.
- Never include credentials or machine-specific development files in template packages.

The release process follows the same principles as the templates themselves: explicit responsibilities, reproducible validation, and minimal operational complexity.
