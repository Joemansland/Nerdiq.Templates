# Changelog

All notable changes to Nerdiq.Templates will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project follows [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-16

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
- Package content validation and exclusion rules for generated, local, and potentially sensitive files.
- Automated negative tests for package exclusion rules.
- Configuration source, precedence, and environment isolation tests.
- Startup validation and success and failure exit code tests.
- Framework-dependent publish and runtime smoke tests.
- Isolated runtime test processes with execution timeouts.
- Validation summaries and optional workspace retention for troubleshooting.
- Windows command wrappers for local validation scripts.

#### CI/CD and documentation

- Cross-platform GitHub Actions validation workflow for Windows, Linux, and macOS.
- Automated NuGet publishing workflow using Trusted Publishing and OpenID Connect.
- Repository and generated application documentation.
- Design philosophy and release guidelines.
