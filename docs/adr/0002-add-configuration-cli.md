# ADR 0002: Add a configuration CLI library

* Status: Accepted
* Date: 2026-12-19

## Drivers

* `Configuration.DkimSigner` did not sign mail. It installed the agent, wrote `settings.xml`, managed domains and keys, checked DNS, and read the event log.
* Those operations already had reusable helpers: `Settings`, `KeyHelper`, `ReleasePackage`, `KeyFolder`, and `DkimDnsCheck`.
* A GUI is a poor place to keep the only implementation of package checks, key parsing, and settings writes.
* Tests and later automation need the same operations without a window.

## Context

After the 18 December review, the configuration tool was still an elevated WinForms program. The next question was which of its functions were real product work, and whether PowerShell or a .NET CLI could do that work.

The first implementation step was a CLI that reused the existing helpers and did not depend on WinForms.

## Decision

Add a configuration CLI that owns settings, domains, keys, DNS checks, package verify/extract, and key-folder protection.

The CLI reuses the existing helper classes. It does not become a second copy of that logic. Exchange service control and transport-agent registration stay outside this library, because those are Exchange cmdlets.

## Alternatives considered

* Keep the GUI as the only configuration path.
* Reimplement settings, keys, and DNS entirely in PowerShell. That would duplicate PEM parsing, suggested TXT records, and package checks.
* Call the old GUI with command-line switches. The original tool already mixed UI and install logic, and that path would keep WinForms in the release.

## Consequences

* Settings, keys, DNS, and package operations can run without a desktop window.
* PowerShell and tests can call one library.
* The CLI help text is an implementation surface. Operators are expected to use the `DkimSigner` module.
* See [ADR 0005](0005-cli-as-dll.md) for the later choice to ship this library as a DLL.
