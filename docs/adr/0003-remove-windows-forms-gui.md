# ADR 0003: Remove the Windows Forms configuration tool

* Status: Accepted
* Date: 2026-12-19

## Drivers

* The useful runtime component is the Exchange transport agent. The GUI did not sign mail.
* `MainWindow.cs` was about 1,300 lines and mixed UI, DNS, key generation, install, and event-log reading.
* Exchange administrators already work in an elevated Exchange Management Shell.
* Shipping both a GUI and a module would leave two installers, two sets of docs, and leftover screenshots of a window the package no longer needs.
* After the CLI and PowerShell module existed, the GUI was a second way to do the same work.

## Context

The original product was a routing agent plus `Configuration.DkimSigner.exe`. The 3.5.x fork first kept that GUI, including DNS Check and the Information tab. Once the same operations were available without WinForms, the remaining GUI work was packaging, screenshots, and dead helpers.

## Decision

Stop building and shipping the Windows Forms tool.

* Remove the WinForms sources.
* Move the remaining helper files into `DkimSigner.Cli`.
* Leave `ExchangeDkimSigner.dll` as the transport agent.
* Point operators at Event Viewer and `Get-WinEvent` for the `Exchange DKIM` log that the GUI used to show.
* Remove unused GUI assets and documentation screenshots.

## Alternatives considered

* Keep the GUI as an optional extra. That would keep the 1,300-line window, its updater, and a second install path.
* Replace the GUI with a new desktop UI. That would recreate the same split between Exchange PowerShell and a custom window.

## Consequences

* The release zip no longer contains `Configuration.DkimSigner.exe`.
* Install, uninstall, settings, keys, and DNS checks go through the PowerShell module.
* Troubleshooting starts with the Application log, source `Exchange DKIM`.
* Older 3.4.0 documentation and packages remain on the original project.
* Some later cleanup was still needed: unused GUI helpers, screenshots, and product strings that still assumed a window.
