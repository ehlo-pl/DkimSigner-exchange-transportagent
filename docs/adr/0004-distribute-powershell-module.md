# ADR 0004: Distribute the release as the DkimSigner PowerShell module

* Status: Accepted
* Date: 2026-12-19

## Drivers

* Exchange administration already happens in PowerShell.
* Install has to stop `MSExchangeTransport`, copy files, register the transport agent, and start the service again.
* A module can sit next to the agent DLL and the configuration library in one folder.
* Operators need install, configure, DNS check, export, and uninstall without a separate desktop program.

## Context

Adding a CLI was not enough by itself. The release still needed a shape that Exchange admins can import, and that can call both the configuration library and Exchange cmdlets.

## Decision

The release is the `DkimSigner` PowerShell module.

The zip contains one `DkimSigner` folder with:

* `DkimSigner.psd1` and `DkimSigner.psm1`
* `ExchangeDkimSigner.dll`
* `DkimSigner.Cli.dll`
* dependencies, one HTML manual, and the CycloneDX SBOM

`Install-DkimSigner` copies that module to `C:\Program Files\Exchange DkimSigner` and registers the agent from there. Every exported command supports `-WhatIf`.

## Alternatives considered

* Ship only `DkimSigner.Cli.exe` and leave Exchange registration to a README.
* Keep the GUI as the installer and add PowerShell later.
* Publish the module to the PowerShell Gallery as the primary install path. The current contract is a versioned zip plus `SHA256SUMS.txt`.

## Consequences

* Documentation and CI talk about a module, not `install.ps1`.
* The agent and the configuration library stay DLL files inside the module.
* Older flat 3.5.x packages are still accepted by extract logic.
* See [ADR 0003](0003-remove-windows-forms-gui.md) and [ADR 0005](0005-cli-as-dll.md).
