# Design Philosophy

Nerdiq.Templates provides opinionated yet lightweight foundations for building modern, maintainable, and production-oriented .NET applications.

Rather than introducing another application framework, Nerdiq builds upon established .NET abstractions, proven libraries, and practical engineering principles.

The goal is to establish a consistent engineering foundation without imposing unnecessary architectural constraints.

## Core Design Principles

- **Async by Design** — Asynchronous execution, cooperative cancellation, and graceful shutdown from the start.
- **Dependency Injection by Default** — Explicit dependencies, well-defined service lifetimes, loose coupling, and testability.
- **Observability by Default** — Structured logging and consistent application lifecycle diagnostics.
- **Configuration by Convention** — Standard .NET configuration mechanisms, environment-specific settings, strongly typed options, and development-time secrets management.
- **Cross-platform by Design** — Consistent development and execution across supported operating systems (Windows, Linux, and macOS).
- **Code Quality by Default** — Consistent coding conventions, static code analysis, and modern C# language features.
- **Secure by Default** — Security-conscious defaults, explicit configuration, and separation of secrets from source code.
- **Simplicity by Design** — Minimal boilerplate, explicit responsibilities, and abstractions introduced only where they provide meaningful value.
- **Source Code Ownership** — Generated applications are fully owned by their developers and do not depend on a proprietary Nerdiq runtime or application framework.

## Console Application Principles

The Nerdiq Console Application template applies these principles to command-line applications, automation tools, and background processing utilities.

- **CLI-first Design** — Meaningful exit codes, separation of standard output and diagnostic output, and compatibility with scripts and automation pipelines.
- **Explicit Application Lifecycle** — Predictable initialization, execution, cancellation, shutdown, and resource disposal.
- **Separation of Responsibilities** — Application orchestration is separated from hosting, dependency registration, and configuration.
- **Automation Readiness** — Applications can be integrated into unattended execution environments without requiring interactive input by default.

## Architectural Approach

Nerdiq favors established .NET conventions over custom infrastructure.

SOLID principles guide the design where they improve maintainability, extensibility, and testability. Additional layers, interfaces, and abstractions are introduced only when justified by actual responsibilities or application complexity.

The generated project is a starting point, not a prescribed architecture. Developers remain free to replace dependencies, reorganize components, and evolve the application according to their requirements.

## Guiding Principle

> Opinionated defaults. Minimal boilerplate. Explicit responsibilities.

Nerdiq provides the foundation. Developers own the architecture.

**Architecture as a Template.**
