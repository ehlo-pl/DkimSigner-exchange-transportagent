# DKIM Signing Transport Agent for Exchange Server SE

<p><strong><span style="color: red;">THIS IS NOT YET SUFFICIENTLY TESTED AND DOCUMENTED. TEST IT, BUT DO NOT USE IT IN PRODUCTION YET.</span></strong></p>

This repository continues development of [Pro/dkim-exchange](https://github.com/Pro/dkim-exchange), which has had no new release since 3.4.0 (April 2022 or January 2024 for minor changes).

* Version 3.5.0 and later are published on this repository's [Releases](https://github.com/ehlo-pl/DkimSigner-exchange-transportagent/releases) page under the new maintenance team (or single person - depend on volunteners number). I do not upgrade to 4.0 as fundamental value of that software do not change - Exchange.DkimSigner had only minor fixes and MIMEKit, BouncyCastle upgrades.
* Version 3.4.0 and earlier, and the Wiki, remain in the original repository.
* The configuration tool in 3.4.0 and earlier checks the original repository for updates, so it won't offer 3.5.0 or later. To upgrade, download `DkimSigner-Exchange-<version>.zip` from the Releases page.

## About

DKIM Signing Transport Agent for Exchange Server SE adds support for applying a [DomainKeys Identified Mail](https://en.wikipedia.org/wiki/DomainKeys_Identified_Mail) signature to outgoing messages.

DKIM is an email authentication method that can help detect forged sender addresses in email, a technique often used in phishing and email spam. It's often used along with other email authentication methods such as SPF and DMARC.

DKIM Signing Transport Agent for Exchange Server SE is 'clean' - it doesn't contain any advertising or send any telemetry.

## Requirements

DKIM Signing Transport Agent for Exchange Server SE is compatible with the following versions of Microsoft Exchange Server:
* Exchange Server Subscription Edition (SE) (RTM version and later)

It requires .NET Framework 4.8 or later, which is available for Windows Server 2019 and later.

For now the project focuses on sending mail from Edge Transport servers. Mailbox servers and other machines that act as MX hosts are outside that current focus.

If you run an earlier version of Exchange:
* Exchange Server 2019, Exchange Server 2016 (CU13 and later) or Exchange Server 2013 (CU23 and later): use [Exchange DKIM Signer 3.4.0](https://github.com/Pro/dkim-exchange/releases/tag/v3.4.0).
* Older versions: use [Exchange DKIM Signer 3.3.4](https://github.com/Pro/dkim-exchange/releases/tag/v3.3.4).

Install and configuration use the `DkimSigner` PowerShell module in an elevated Exchange Management Shell.

## Signing outgoing mail

The agent signs outgoing emails from your Exchange server according to the DKIM specifications. It uses the DKIM signing implementation from the [MimeKit](http://www.mimekit.net/) project.

We recommend to set up SPF (http://www.open-spf.org/) and DMARC (https://dmarc.org/) too. Test your email configuration by using a service such as [DKIM Test](https://www.appmaildev.com/en/dkim).

## Documentation

Documentation for 3.5.x is in the [`docs`](docs/Home.md) folder. The original [Wiki](https://github.com/Pro/dkim-exchange/wiki) still covers 3.4.0 and earlier.

AI tools may be used when contributing. A person still has to review the change and show that it was tested. The migration from 3.4.0 (2022) to 3.5+ was done that way. See the [Code of Conduct](.github/CODE_OF_CONDUCT.md).

## Repository structure

* [`.github/`](.github/) — CI, release from a version tag or a manual run, Dependabot, the [Code of Conduct](.github/CODE_OF_CONDUCT.md), and the [security policy](.github/SECURITY.md)
* [`docs/`](docs/Home.md) — operator and contributor documentation
* [`src/Exchange.DkimSigner/`](src/Exchange.DkimSigner/) — Exchange routing agent, DKIM signing, settings, logging, and key helpers
* [`src/Configuration.DkimSigner.Cli/`](src/Configuration.DkimSigner.Cli/) — configuration library used by the PowerShell module
* [`src/powershell/`](src/powershell/) — `DkimSigner` PowerShell module sources
* [`src/shared/`](src/shared/) — sources compiled into both the agent and the configuration library
* [`src/build/`](src/build/) — build, documentation, package, and SBOM scripts
* [`src/tests/`](src/tests/) — MSTest, Pester, the integration lab script, and test-only keys
* [`src/assets/`](src/assets/) — unversioned CycloneDX SBOM kept for git history
* [`DkimSigner.sln`](DkimSigner.sln) — Visual Studio solution
* [`AGENTS.md`](AGENTS.md) — notes for coding agents
* [`LICENSE`](LICENSE) — LGPL

The release zip contains one `DkimSigner` folder with the PowerShell module, `ExchangeDkimSigner.dll`, and `DkimSigner.Cli.dll`.

## Building

You need Visual Studio 2022 or its Build Tools, the .NET Framework 4.8 targeting pack and the .NET SDK. Run in PowerShell:

```powershell
.\src\build\build.ps1
```

This builds the solution, runs the tests and creates `dist\DkimSigner-Exchange-<version>.zip`. The zip contains the `DkimSigner` PowerShell module. `ExchangeDkimSigner.dll` and `DkimSigner.Cli.dll` are inside that module. The documentation is one HTML file in the module folder, named `DkimSigner-Exchange-<version>.html`. The same folder contains the CycloneDX SBOM `DkimSigner-Exchange-<version>.cdx.json`. Packaging also writes `src\assets\DkimSigner-Exchange.cdx.json` without a version in the file name. Install with `Import-Module .\DkimSigner\DkimSigner.psd1` and `Install-DkimSigner` (install folder remains the same).

GitHub Actions runs the same script. The package is attached to each workflow run. [GitHub CI/CD](docs/GitHub-CI-CD.md) describes the CI and release workflows.
