# Changelog

All notable changes to Nerdiq.Templates will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project follows [Semantic Versioning](https://semver.org/).

## [0.1.1] - 2026-12-25

### Changed

#### Dependencies

- Update Microsoft.Extensions.Hosting from 10.0.0 to 10.0.16.
- Update Microsoft.Extensions.Options.DataAnnotations from 10.0.0 to 10.0.16.

#### CI/CD

- Update actions/upload-artifact from v4.6.2 to v7.0.2.
- Update actions/download-artifact from v4.3.0 to v8.0.2.
- Migrate artifact handling to Node.js 24.
- Preserve immutable action SHA pinning and existing publishing safeguards.


## [0.1.0] - 2026-12-21

### Added

#### Console application template

- Initial .NET 10 console application template (`nerdiq-console`).
- Explicit asynchronous entry point and Generic Host lifecycle.
- DryIoc integration with Microsoft dependency injection abstractions.
- Serilog bootstrap and configuration-based structured logging.
- Strongly typed application options with startup validation.
- Environment-specific configuration and development-time User Secrets.
- Configuration resolution independent of the caller's working directory.
- Cooperative cancellation and graceful shutdown support.
- Asynchronous service scope and host disposal.
- Standard process exit codes.
- Separation of diagnostic output (stderr) and application results (stdout).
- EditorConfig, Git conventions, nullable reference types, and .NET static code analysis.
- Independent, editable generated source code without a Nerdiq runtime dependency.

#### Packaging and quality assurance

- NuGet template package with explicit package metadata and MIT licensing.
- Support for common project naming conventions.
- Unique User Secrets identifiers for generated applications.
- Automated template installation, generation, build, and runtime validation.
- Explicit packaging allowlist and independent validation of required and unexpected archive entries.
- Package hardening tests using synthetic local, generated, and potentially sensitive files.
- Package identity and version validation based on the embedded NuSpec metadata.
- Automated package identity regression tests covering valid and invalid packages, malformed archives, malformed XML, missing or ambiguous metadata, and prohibited DTD processing.
- Automated release tag format regression tests using the publishing workflow pattern.
- Exclusion of local configuration files from generated application build and publish outputs, with automated regression tests.
- Configuration source, precedence, and environment isolation tests.
- Startup validation and success and failure exit code tests.
- Framework-dependent publish and runtime smoke tests.
- Isolated runtime test processes with execution timeouts.
- Validation summaries and optional workspace retention for troubleshooting.
- Windows command wrappers with a shared PowerShell launcher, argument forwarding, and exit code propagation.

#### CI/CD and documentation

- Cross-platform GitHub Actions validation workflow for Windows, Linux, and macOS.
- Automated NuGet publishing workflow using Trusted Publishing and OpenID Connect.
- Separate package validation, verification, and privileged publishing jobs, with OIDC permissions restricted to publishing.
- Release version validation for stable and prerelease versions, including strict ASCII matching and absolute string boundaries.
- Verification that release commits belong to the history of the main branch.
- Manual release workflow dry runs without NuGet authentication or publication.
- Publishing of the verified package artifact by artifact ID without rebuilding, with distinct artifact names for workflow reruns.
- Full-length commit SHA pinning for GitHub Actions and disabled checkout credential persistence.
- Repository and generated application documentation.
- Design philosophy and release guidelines.
- Security policy with private vulnerability reporting and coordinated disclosure guidelines.
