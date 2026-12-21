# Security Policy

## Supported versions

Once a stable version of Nerdiq.Templates has been published, security
fixes will focus on the latest stable release.

| Version | Security support |
| --- | --- |
| Latest stable release | Supported |
| Older stable releases | Not supported |
| Prereleases and development versions | Best effort |

Until the first stable release, vulnerability reports are welcome for the
current development version. No fixed response or remediation time is
guaranteed.

## Reporting a vulnerability

Please report suspected security vulnerabilities privately through
[GitHub Security Advisories](https://github.com/Joemansland/Nerdiq.Templates/security/advisories).
Select **Report a vulnerability** to submit a private report.

Do not disclose vulnerability details through public issues, pull
requests, or discussions before coordinated disclosure.

Where possible, include:

- The affected template or package version, and any relevant commit SHA.
- A description of the vulnerability and its potential impact.
- Steps to reproduce the issue using synthetic or sanitized data.
- The relevant operating system and .NET SDK or runtime version.
- Any proposed mitigation or fix, if available.

Do not include real credentials, API keys, access tokens, personal data,
or other confidential information in your report.

## Scope

This policy covers Nerdiq.Templates, including its template source,
distributed NuGet package, and build and release workflows.

Reports concerning vulnerabilities in third-party dependencies should
also be directed to the relevant upstream maintainers. If a dependency
or its configuration creates a security issue in Nerdiq.Templates,
please report that issue here as well.

Applications generated from the templates are independent projects.
Their maintainers are responsible for reviewing their dependencies,
configuration, application code, and deployment security.

Security fixes to the template do not automatically update previously
generated applications. Review the applicable fixes and update affected
generated applications as needed.

## Coordinated disclosure

Reports will be reviewed on a best-effort basis. We aim to assess the
impact, coordinate remediation, and communicate with the reporter
before public disclosure.

When appropriate, security fixes and advisories will be published to
help users identify and update affected versions.

Thank you for helping improve the security of Nerdiq.Templates.
