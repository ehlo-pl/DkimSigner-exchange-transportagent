# ADR 0005: Ship the configuration library as DkimSigner.Cli.dll

* Status: Accepted
* Date: 2026-12-19

## Drivers

* The PowerShell module already runs inside the operator's session.
* A separate `DkimSigner.Cli.exe` would be another process, another set of binding redirects, and another file to explain.
* The module can load a DLL, call `CliApp`, and turn the result into PowerShell objects.
* The agent and the configuration library already ship as DLLs next to each other.

## Context

The first CLI design could have been an executable. After the module became the distribution, an extra EXE added little except process startup and packaging noise.

## Decision

Build `Configuration.DkimSigner.Cli` as a .NET Framework 4.8 library named `DkimSigner.Cli.dll`.

The PowerShell module loads that assembly from the module folder and invokes it. There is no supported `DkimSigner.Cli.exe` in the release.

## Alternatives considered

* Ship a console EXE and have PowerShell parse its stdout.
* Have PowerShell call the helper classes directly through `Add-Type` without a CLI command layer. The command layer keeps settings, keys, DNS, and package operations in one place.

## Consequences

* The package layout is module plus DLLs.
* `Install-DkimSigner` reads the product version from `DkimSigner.Cli.dll`.
* Tests can invoke the same library the module uses.
* Direct use of the DLL command line is possible, but the documented operator interface is the module.
