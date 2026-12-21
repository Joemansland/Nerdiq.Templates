# Releasing Nerdiq.Templates

This document describes how to validate, version, and publish
the Nerdiq.Templates NuGet package.

The release process is automated through GitHub Actions and
follows security-conscious engineering principles, including
least privilege, immutable action references, automated validation,
protected release tags, and OIDC-based NuGet Trusted Publishing.

Only successfully validated and verified packages are eligible
for publication.

## Prerequisites

- .NET 10 SDK
- PowerShell 7.4 or later
- Git
- GitHub repository access with permission to create releases
- An active NuGet.org account authorized to publish on behalf
  of the `nerdiq` organization
- A configured NuGet Trusted Publishing policy
- A configured GitHub publishing environment

## Release infrastructure

| Component | Responsibility |
| --- | --- |
| `.github/workflows/ci.yml` | Cross-platform continuous integration and automated regression testing. |
| `.github/workflows/publish.yml` | Manual release validation and automated NuGet publishing. |
| `.github/dependabot.yml` | Automated NuGet and GitHub Actions dependency updates. |
| `scripts/Test-Template.ps1` | Validate template source, package content, generated applications, configuration, and publishing. |
| `scripts/Test-PackageHardening.ps1` | Verify package exclusion rules and execute the complete template validation process. |
| `scripts/Test-PackageIdentity.ps1` | Execute automated regression tests against the package identity validation logic. |
| `scripts/Run-PowerShell.cmd` | Shared Windows PowerShell launcher. |
| `scripts/Test-Template.cmd` | Optional Windows entry point for template validation. |
| `scripts/Test-PackageHardening.cmd` | Optional Windows entry point for package hardening validation. |
| `scripts/Test-PackageIdentity.cmd` | Optional Windows entry point for package identity validation. |
| `Nerdiq.Templates.csproj` | Define package metadata and template content. |
| `global.json` | Define .NET SDK selection policy. |
| `CHANGELOG.md` | Document changes included in each release. |

## Release architecture

The publishing workflow separates package creation, verification,
and privileged publishing into three dedicated jobs.

```mermaid
flowchart TD
    A["Manual Dry Run"] --> C["Validate"]
    B["Published GitHub Release"] --> C
    C --> D["Upload Validated Package"]
    D --> E["Verify"]
    E --> F{"Release Event?"}
    F -->|No| G["Dry Run Completed"]
    F -->|Yes| H["Publish"]
    H --> I["NuGet Trusted Publishing"]
    I --> J["NuGet.org"]
```

| Job | Responsibility | Permissions |
| --- | --- | --- |
| `validate` | Validate the version and commit, build and test the template package, and upload the validated artifact. | `contents: read` |
| `verify` | Download the validated artifact and verify the embedded package identity and version. | `contents: read` |
| `publish` | Download the verified artifact, authenticate with NuGet.org, and publish the package. | `contents: read`, `id-token: write` |

The `publish` job runs only for a published GitHub release
and uses the protected `nuget` environment.

The verification and publishing jobs download the same
workflow artifact using its unique artifact ID.

The package is not rebuilt during publishing.


## Initial setup

The following configuration must be established before
the first automated release.

### NuGet organization

The intended package owner is the NuGet organization `nerdiq`.

| Setting | Value |
| --- | --- |
| Organization | `nerdiq` |
| Package ID | `Nerdiq.Templates` |
| Publishing mechanism | NuGet Trusted Publishing |

Personal NuGet accounts are used for administration
and authorized publishing.

Organization ownership is maintained independently
of individual account identities.

### GitHub environment

In the [repository settings](https://github.com/Joemansland/Nerdiq.Templates/settings),
navigate to **Environments** and configure an environment
named `nuget`.

| Setting | Value |
| --- | --- |
| Environment name | `nuget` |
| Required reviewers | None for the current single-maintainer setup |
| Wait timer | Disabled |
| Deployment branches and tags | Selected branches and tags |
| Allowed reference type | Tag |
| Allowed tag pattern | `v*` |
| Administrator bypass | Disabled |

Configure the following environment variable:

| Name | Value |
| --- | --- |
| `NUGET_USER` | Personal NuGet.org profile name associated with the Trusted Publishing policy. |

The username must identify the authorized NuGet user,
not the user's email address.

The organization name must not automatically be used
as the login username.

No permanent NuGet API keys are required in GitHub
repository or environment secrets.

The publishing job declares `environment: nuget`
and requests `id-token: write` permission.

### NuGet Trusted Publishing

Sign in to [NuGet.org](https://www.nuget.org/)
and open the Trusted Publishing configuration.

Create a GitHub Actions Trusted Publishing policy
using the following values:

| Setting | Value |
| --- | --- |
| Policy name | `Nerdiq.Templates` |
| Policy owner | `nerdiq` |
| Repository owner | `Joemansland` |
| Repository | `Nerdiq.Templates` |
| Workflow file | `publish.yml` |
| Environment | `nuget` |
| Glob pattern | `Nerdiq.Templates` |

Configure the publishing scopes as follows:

| Scope | Configuration |
| --- | --- |
| Push new packages | Enabled for initial publication |
| Push new package versions | Enabled |
| Unlist or relist package versions | Disabled |
| Stage packages | Disabled |

The policy is intentionally restricted to the exact
package ID rather than the `Nerdiq.*` namespace.

After the initial publication, review whether the
permission to push new packages can be removed.

The policy must match the repository, workflow,
environment, authorized user, and intended package owner.

Ensure that the policy is active before publishing.

See the [official NuGet Trusted Publishing documentation](https://learn.microsoft.com/en-us/nuget/nuget-org/trusted-publishing)
for current configuration requirements.

### Branch protection

Protect the `main` branch using a GitHub repository ruleset.

The ruleset should enforce:

- Pull requests before merging.
- Successful required CI status checks.
- Resolution of unresolved pull request conversations.
- Linear commit history.
- Protection against force pushes.
- Protection against branch deletion.

For the current single-maintainer setup, no independent
pull request approval is required.

Review this configuration when additional maintainers
join the project.

### Release tag protection

Create a tag ruleset named `Protect release tags`.

| Setting | Value |
| --- | --- |
| Enforcement status | Active |
| Target tags | Include by pattern: `v*` |
| Restrict creations | Disabled |
| Restrict updates | Enabled |
| Restrict deletions | Enabled |
| Require status checks to pass | Enabled |
| Do not require status checks on creation | Disabled |

Configure the required status checks:

- `Validate (windows-latest)`
- `Validate (ubuntu-latest)`
- `Validate (macos-latest)`

Use GitHub Actions as the expected check source.

Release tags must reference commits that have successfully
passed CI and belong to the history of the `main` branch.

The publishing workflow independently verifies main
branch ancestry before creating the release package.

When additional maintainers receive write access,
review and restrict release tag creation permissions.

A workflow-level ancestry check does not replace
repository-level release authorization.

### GitHub Actions security

All explicitly referenced GitHub Actions in the
repository workflows must be pinned to full-length
commit SHAs.

Human-readable action versions are maintained as comments.

Enable the following GitHub repository setting after
confirming that all affected workflows are compatible:

**Settings > Actions > General > Actions permissions**

- Require actions to be pinned to a full-length commit SHA.

Use Dependabot to maintain action versions and
their corresponding commit SHAs.

Workflow permissions must follow the principle of
least privilege.

OIDC token permissions must only be granted to the
privileged publishing job.

Persistent checkout credentials are not required
and must remain disabled.

## Versioning

Nerdiq.Templates follows [Semantic Versioning](https://semver.org/).

| Change | Example |
| --- | --- |
| Patch: backward-compatible fixes | `0.1.0` to `0.1.1` |
| Minor: new functionality or templates | `0.1.0` to `0.2.0` |
| Major: incompatible changes after the stable release | `1.2.0` to `2.0.0` |
| Pre-release: experimental or preview versions | `0.2.0-preview.1` |
| Release candidate | `0.2.0-rc.1` |

During initial development (`0.x`), breaking changes
may occur in minor releases and must be documented
explicitly.

Git release tags use a `v` prefix.

Examples:

- `v0.1.0`
- `v0.2.0`
- `v0.2.0-preview.1`
- `v1.0.0-rc.1`
- `v1.0.0`

The release tag is the authoritative package version
for automated publishing.

The publishing workflow removes the `v` prefix,
validates the resulting version, and passes it to
the package validation process.

Build metadata using the `+` separator is not supported
by the current release version convention.

The version in `Nerdiq.Templates.csproj` serves
as the default for local packaging and should be
kept consistent with the intended development version.

Published package versions must not be reused.

## Preparing a release

Before creating a release:

1. Complete and review the intended changes.
2. Review open dependency updates and security findings.
3. Update `CHANGELOG.md` with the intended release version
   and actual release date.
4. Review package metadata, documentation, and template content.
5. Confirm that no credentials, local configuration,
   or unintended build artifacts are included in the package.
6. Run local validation using the intended release version.
7. Merge release preparation changes through a pull request.
8. Ensure CI succeeds on all supported operating systems
   for the actual release commit on `main`.
9. Execute a manual release dry run.
10. Review the dry run results and validated package.

Do not create a release tag before the intended release
commit has successfully completed these checks.

## Local validation

### Template and package hardening validation

From the repository root, execute the complete
validation process:

```powershell
pwsh -NoProfile -File ./scripts/Test-PackageHardening.ps1 -PackageVersion 0.1.0
```

On Windows, the corresponding command wrapper can
also be used:

```cmd
.\scripts\Test-PackageHardening.cmd -PackageVersion 0.1.0
```

The package hardening script creates temporary test
files representing potentially sensitive and
machine-specific content.

It then executes the complete template validation
process and verifies that the tested files are
excluded from the distributable package.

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

Always verify that the current validation run completed
successfully.

An existing package in the output directory alone is
not evidence of successful validation.

### Package identity regression tests

Execute the automated package identity validation tests:

```powershell
pwsh -NoProfile -File ./scripts/Test-PackageIdentity.ps1
```

On Windows:

```cmd
.\scripts\Test-PackageIdentity.cmd
```

The tests execute the validation logic extracted
directly from the publishing workflow.

This avoids maintaining a separate copy of the
production validation implementation.

The regression suite covers positive and negative
validation scenarios, including:

- Valid release and pre-release versions.
- Incorrect package identities.
- Incorrect package versions.
- Incorrect package ID casing.
- Missing or ambiguous nuspec files.
- Invalid XML metadata.
- DTD-based XML processing.
- Duplicate identity metadata elements.
- Missing or multiple NuGet packages.
- Invalid ZIP archives.

Rejected packages must not produce a validated
publishing path.

The suite also tests the release tag format using the actual pattern
from the publishing workflow. These syntax tests do not replace the
manual dry run or verification of release event and branch ancestry.

The tests use isolated temporary artifacts and
do not require NuGet authentication.

### Troubleshooting local validation

To retain the temporary template validation workspace:

```powershell
pwsh -NoProfile -File ./scripts/Test-Template.ps1 -KeepWorkspace
```

Local validation does not publish packages to NuGet.org.

Package exclusion tests are not a substitute for
reviewing package contents and preventing actual
secrets from entering source control.

## Continuous integration

The CI workflow validates the repository on:

- Windows
- Linux
- macOS

It executes:

1. Template validation and package hardening.
2. Package identity regression tests.

The workflow uses a fail-independent operating
system matrix so that a failure on one platform
does not prevent validation on the others.

All required CI status checks must pass before
a pull request is merged or a release tag is created.

After a squash merge, verify CI again on the resulting
commit on `main`.

The successful checks of the original pull request
are not sufficient evidence for a new squash commit.

## Release dry run

The publishing workflow supports manual execution
without publishing a package to NuGet.org.

The dry run validates the release process using
an explicitly supplied package version.

It is restricted to the `main` branch.

### Execute a dry run

1. Open the [GitHub Actions page](https://github.com/Joemansland/Nerdiq.Templates/actions).
2. Select the workflow **Publish NuGet package**.
3. Select **Run workflow**.
4. Select the `main` branch.
5. Enter the intended package version, for example `0.1.0`.
6. Start the workflow.
7. Wait for validation and verification to complete.

Enter the package version without the `v` prefix.

The manual workflow trigger must already be present
on the default branch.

### Expected workflow result

| Job | Expected result |
| --- | --- |
| Validate NuGet package | Success |
| Verify validated NuGet package | Success |
| Publish verified NuGet package | Skipped |

The dry run performs:

- Release version validation.
- Main branch ancestry validation.
- Template source validation.
- Package creation.
- Package hardening.
- Generated application validation.
- Artifact upload.
- Artifact download by artifact ID.
- Package identity and version verification.
- Secure processing of embedded XML metadata.

The privileged publishing job is skipped entirely.

The dry run does not request a NuGet publishing token,
authenticate with NuGet.org, or publish a NuGet package.

Consequently, a successful dry run does not prove that
Trusted Publishing authentication or package publication
will succeed.

### Review the validated package

Download the validated NuGet package from the
workflow artifacts.

Verify:

- Expected package ID.
- Expected package version.
- Intended template content.
- Package metadata and README.
- Absence of unintended files and sensitive data.

Record the commit SHA of the successful dry run.

If the intended release commit changes, repeat the
dry run for the new commit.

The subsequent public release performs a new package
build and validation from the tagged commit.

The dry run artifact is not directly promoted to
the public release.

## Publishing a release

### Synchronize the local repository

Switch to `main` and retrieve the latest changes:

```sh
git switch main
git pull --ff-only
git status
git rev-parse HEAD
```

Ensure that:

- The working tree is clean.
- The intended release changes have been merged.
- All required CI checks have passed.
- The current commit matches the reviewed release commit.
- The release dry run has succeeded for that commit.

### Create the release tag

Create an annotated release tag:

```sh
git tag -a v0.1.0 -m "Release 0.1.0"
```

Verify the tag before pushing:

```sh
git show --no-patch v0.1.0
```

Confirm that the tag references the intended
validated commit.

Push the release tag:

```sh
git push origin v0.1.0
```

Replace `0.1.0` with the intended release version.

Release tags are protected against updates and deletion.

Do not move, overwrite, or force-push an existing
release tag.

Creating and pushing a tag does not itself publish
a package to NuGet.org.

### Publish the GitHub release

Open the [GitHub releases page](https://github.com/Joemansland/Nerdiq.Templates/releases)
and create a release for the existing tag.

| Setting | Example |
| --- | --- |
| Tag | `v0.1.0` |
| Release title | `v0.1.0` |
| Release notes | Corresponding changes from `CHANGELOG.md` |
| Pre-release | Disabled for versions without a pre-release suffix |

Enable the GitHub pre-release option when publishing
a pre-release version such as `v0.2.0-rc.1`.

Review the selected tag and release notes before
publishing the release.

Publishing the GitHub release triggers the automated
NuGet publishing workflow.

Saving a draft release alone does not trigger
package publication.

## Automated publishing

The `Publish NuGet package` workflow performs
the following stages.

### Stage 1: Validate

The `validate` job:

1. Checks out the release commit.
2. Validates the release tag and derives the package version.
3. Verifies that the release commit belongs to the history of `main`.
4. Installs the .NET 10 SDK.
5. Executes package hardening and complete template validation.
6. Uploads the validated NuGet package as a workflow artifact.
7. Exposes the package version and unique artifact ID.

This job does not receive OIDC token permissions.

### Stage 2: Verify

The `verify` job:

1. Downloads the artifact using its unique artifact ID.
2. Requires exactly one NuGet package.
3. Opens the package archive without fully extracting its contents.
4. Requires exactly one root-level nuspec file.
5. Processes the XML metadata with DTD processing prohibited
   and external XML resource resolution disabled.
6. Verifies the package ID against `Nerdiq.Templates`.
7. Verifies the package version against the expected release version.

Verification failures prevent the publishing
job from executing.

With `actions/download-artifact` v4.3.0, use
`merge-multiple: true` when downloading by artifact ID
to ensure the expected extraction path.

This job does not receive OIDC token permissions.

### Stage 3: Publish

The `publish` job:

1. Runs only for a published GitHub release.
2. Requires successful completion of validation and verification.
3. Uses the protected GitHub environment `nuget`.
4. Downloads the same verified artifact by its unique ID.
5. Installs the .NET SDK required for publishing.
6. Resolves the previously verified NuGet package.
7. Authenticates with NuGet.org using OIDC-based Trusted Publishing.
8. Publishes the package using `dotnet nuget push`.

Only this job receives `id-token: write` permission.

No repository checkout or application rebuild is
required in the privileged publishing job.

The package is published to:

```text
https://api.nuget.org/v3/index.json
```

Publishing must not proceed if validation,
verification, or authentication fails.

The release workflow runs on Ubuntu.

Cross-platform validation is performed separately
by the CI workflow.

## Post-release verification

After the publishing workflow succeeds:

1. Open the [NuGet package page](https://www.nuget.org/packages/Nerdiq.Templates).
2. Verify the published package ID and version.
3. Verify that the intended package owner is `nerdiq`.
4. Verify package metadata, license, and README.
5. Verify the corresponding GitHub release.
6. Allow sufficient time for NuGet indexing and availability.
7. Install the published package in a clean test environment.
8. Generate, build, and execute a fresh application.

Example:

```sh
dotnet new install Nerdiq.Templates@0.1.0
dotnet new nerdiq-console -n ReleaseSmokeTest -o ReleaseSmokeTest
cd ReleaseSmokeTest
dotnet build -c Release -warnaserror
dotnet run -c Release --no-build
```

Use a clean test environment where possible to avoid
conflicts with locally installed template versions.

Verify:

- Template installation succeeds.
- Application generation succeeds.
- The generated application builds without warnings.
- The application executes successfully.
- Diagnostic output remains separate from application output.
- The process returns the expected exit code.

After the initial release, review the Trusted Publishing
policy and remove unnecessary publishing permissions
where supported.

## Failed releases and recovery

| Failure | Recommended action |
| --- | --- |
| CI validation fails | Correct the failure before creating a release tag. |
| Release dry run fails | Correct the workflow or package and repeat the dry run. |
| Package hardening fails | Review package content and exclusion rules. |
| Artifact upload or download fails | Review artifact availability, action inputs, extraction paths, and retention. |
| Package identity verification fails | Review the embedded nuspec metadata, package ID, and release version. |
| Trusted Publishing authentication fails | Check the account, policy ownership, package scope, environment, workflow filename, and OIDC permissions. |
| Package version already exists | Determine whether the package was already published. Do not overwrite or reuse the version. |
| NuGet indexing is delayed | Wait for indexing and verify package availability before retrying publication. |
| Published package contains a defect | Prepare a corrected release with a new version. Consider unlisting the defective version manually. |

A failed workflow may be rerun when:

- The tagged source is unchanged.
- The failure was caused by transient infrastructure
  or external configuration issues.
- Required artifacts remain available or can be recreated
  through a complete workflow rerun.
- The intended package version has not already been published.

If source code or workflow changes are required,
prepare a corrected release using a new release version.

Do not silently move an existing release tag.

Package versions must remain immutable.

Do not automatically ignore duplicate package versions.
A duplicate version may indicate that the publication
already succeeded during an earlier attempt.

## Release checklist

### Release preparation

- [ ] Release version selected.
- [ ] CHANGELOG updated.
- [ ] Documentation and package metadata reviewed.
- [ ] Dependency updates and security findings reviewed.
- [ ] Package content reviewed for unintended files and secrets.
- [ ] Local template validation completed successfully.
- [ ] Local package hardening completed successfully.
- [ ] Local package identity regression tests passed.
- [ ] Pull request merged.
- [ ] CI passed on Windows, Linux, and macOS for the release commit.

### Security and publishing infrastructure

- [ ] Branch protection ruleset verified.
- [ ] Release tag protection ruleset verified.
- [ ] GitHub Actions SHA-pinning verified.
- [ ] NuGet organization ownership verified.
- [ ] NuGet Trusted Publishing policy verified.
- [ ] Publishing environment configuration verified.
- [ ] OIDC permissions restricted to the publishing job.
- [ ] No long-lived NuGet API keys stored in GitHub.

### Release dry run

- [ ] Dry run executed on main with the intended package version.
- [ ] Validate job completed successfully.
- [ ] Verify job completed successfully.
- [ ] Publish job skipped.
- [ ] Validated package reviewed.
- [ ] Dry run commit matches the intended release commit.

### Public release

- [ ] Release commit verified.
- [ ] Git release tag created and pushed.
- [ ] GitHub release created with the correct release notes.
- [ ] GitHub release published.
- [ ] NuGet publishing workflow completed successfully.

### Post-release verification

- [ ] Published package verified on NuGet.org.
- [ ] Package ID and version verified.
- [ ] Package ownership verified.
- [ ] Published template installed successfully.
- [ ] Fresh application generated successfully.
- [ ] Generated application built and executed successfully.
- [ ] Trusted Publishing scopes reviewed.

## Security principles

The release process follows these security principles:

- **Least Privilege:** Grant permissions only where required.
- **Defense in Depth:** Combine repository protection,
  automated validation, package verification, and publishing controls.
- **Immutable Dependencies:** Pin GitHub Actions to full-length commit SHAs.
- **Credential Minimization:** Prefer short-lived credentials
  over permanent API keys.
- **Separation of Concerns:** Isolate validation, verification,
  and privileged publishing.
- **Artifact Integrity:** Verify and publish the same
  workflow artifact without rebuilding it.
- **Fail Closed:** Prevent publishing when validation
  or verification fails.
- **Secure by Default:** Exclude known sensitive and
  machine-specific files from distributable packages.
- **Release Immutability:** Protect release tags and
  published package versions.
- **Continuous Validation:** Test security controls
  through automated regression tests.
- **Traceability:** Maintain understandable release
  history and workflow execution evidence.

The release process follows the same principles
as the templates themselves:

Explicit responsibilities, repeatable validation,
and minimal operational complexity.

## References

- [Semantic Versioning](https://semver.org/)
- [NuGet Trusted Publishing](https://learn.microsoft.com/en-us/nuget/nuget-org/trusted-publishing)
- [GitHub Rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets)
- [GitHub Actions workflow events](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows)
- [GitHub Actions security hardening](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions)
- [.NET CLI template installation](https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-new-install)
