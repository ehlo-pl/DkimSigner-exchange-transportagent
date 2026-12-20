# Exchange Transport Agent – Documentation and Resources Overview

As of 2026-12-20. Every link in the tables was opened (WebFetch) and responded; the descriptions come from the content I saw there.

## 1. Basics and architecture (official)

| Source | Type | What it covers | Notes |
|---|---|---|---|
| [Transport agents in Exchange Server](https://learn.microsoft.com/en-us/exchange/mail-flow/transport-agents/transport-agents) | official | Overview: the SDK (Microsoft Exchange Server Transport Agents SDK), the `SmtpReceiveAgent`, `RoutingAgent` and `DeliveryAgent` classes, SMTP events, the `agents.config` file (`%ExchangeInstallPath%TransportRoles\Shared`). Applies to 2016, 2019 and Subscription Edition. | Key limits: the Transport service (Mailbox/Edge) supports all classes; Front End Transport supports only `SmtpReceiveAgent`, and third-party agents cannot handle the `OnEndOfData` event; the Mailbox Transport service does not support third-party agents at all. Not a coding tutorial. |
| [About: Exchange Transport Agents (MS blog, webdav_101)](https://learn.microsoft.com/en-us/archive/blogs/webdav_101/about-exchange-transport-agents) | official (archived blog) | Short intro: agents run in-process, in .NET, on-premises only (not Exchange Online), Exchange 2007+. | Practical advice: match the .NET version to the Exchange version, learn to attach a debugger, test on a separate server (e.g. Edge), don't write to the Application Log for every message (performance impact), keep the code fast and stable. |
| [How to write an Exchange 2013 transport agent (MS blog, omers)](https://learn.microsoft.com/en-us/archive/blogs/omers/how-to-write-an-exchange-2013-transport-agent) | official (archived blog) | How to write an agent for Exchange 2013: what an agent is (a .NET assembly loaded by the Transport service) and what the pipeline looks like. | Covers 2013, so the architecture (e.g. the Client Access role) is historical; the principles of writing agents still help. I read only the beginning of the page. |
| [Create a RoutingAgent transport agent for Exchange 2013](https://learn.microsoft.com/en-us/exchange/client-developer/transport-agents/how-to-create-a-routingagent-transport-agent-for-exchange-2013) | official | `RoutingAgentFactory`/`RoutingAgent` and their events: `OnSubmittedMessage`, `OnResolvedMessage`, `OnRoutedMessage`, `OnCategorizedMessage`. | Marked "Applies to: Exchange Server 2013". Neither the page nor I can confirm it works identically in SE, so verify against your own code. |

## 2. Registration, deployment, management (official)

| Source | Type | What it covers | Notes |
|---|---|---|---|
| [Install-TransportAgent](https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/install-transportagent?view=exchange-ps) | official | Syntax: `Install-TransportAgent -Name <n> -AssemblyPath <path> -TransportAgentFactory <class> [-TransportService ...]`. | Registers only the DLL; you must install any other files, registry keys, etc. yourself. Warning: an agent has full access to all messages and Exchange imposes no restrictions. |
| [Manage transport agents in Exchange Server](https://learn.microsoft.com/en-us/exchange/mail-flow/transport-agents/manage-transport-agents) | official | `Get-TransportAgent`, `Enable-TransportAgent`, setting priority (closest to 0 = processed first), configuration and verification. | Applies to 2016/2019/SE. Everything only through the Exchange Management Shell (not the EAC). |

## 3. Platform requirements: Exchange SE, .NET

| Source | Type | What it covers | Notes |
|---|---|---|---|
| [Exchange Server 2019 and SE system requirements](https://learn.microsoft.com/en-us/exchange/plan-and-deploy/system-requirements?view=exchserver-subscription-edition) | official | Requirements for 2019 and SE. | Refers to a separate "supportability matrix" for .NET versions (the matrix was not opened here). |
| [Exchange Server SE: System Requirements (Wiresoft)](https://wiresoft.com/en-US/wissen/exchange-server-se-systemanforderungen) | community / vendor | Summary of SE requirements. | States that on Windows Server 2025 and 2022 the MS matrix lists .NET Framework 4.8.1 (recommended) or 4.8. Secondary source. |
| [Exchange Server Subscription Edition (SE) Explained (ctrlaltnod)](https://www.ctrlaltnod.com/explanations/what-is-exchange-server-subscription-edition/) | community | SE overview. | Also gives .NET 4.8.1 (recommended) or 4.8 on WS 2022/2025 and notes there is no separate row in the matrix for WS 2019. Secondary source; verify in the MS matrix. |
| [Exchange 2019 setup prerequisite check fails for .NET 4.8 (CU4)](https://support.microsoft.com/en-gb/servicing/exchange/server/troubleshooting/exchange-2019-setup-prerequisite-check-fails-for-net-4-8-framework-in-cu4-on-windows-builds-1909-and) | official | A 2019 CU4 installation problem with .NET 4.8 on certain Windows builds. | Only tangential to writing agents. |

## 4. Code samples

| Source | Type | What it covers | Notes |
|---|---|---|---|
| [HOWTO: Sample Transport Agent – Add Headers, Categories, MAPI Props…](https://learn.microsoft.com/en-us/archive/blogs/mstehle/howto-sample-transport-agent-add-headers-categories-mapi-props-even-uses-a-fork) | official (MS blog) | Sample: forking a message in `OnSubmittedMessage` (per recipient), adding a header, a Keywords/Category header, a custom MAPI property. | The author stresses it demonstrates techniques, not best practice. Older page (archived blog). |
| [kavejo/TransportAgents](https://github.com/kavejo/TransportAgents) | code | Repository of samples of various agents for Exchange 2019 (per the repo description). | The downloaded GitHub page contained only the description and links. |
| [kavejo/TransportAgents – wiki: InspectingAgent](https://github.com/kavejo/TransportAgents/wiki/InspectingAgent) | code / community | A sample `RoutingAgent` that writes P1/P2 data and headers of every message to the Event Log (mail flow diagnostics). | Includes a complete procedure: `New-EventLog`, copying the DLL, `Install-TransportAgent` with `-TransportAgentFactory` and `-AssemblyPath`, then enabling. A good deployment pattern. |
| [Pro/dkim-exchange](https://github.com/Pro/dkim-exchange) | code | A DKIM-signing agent for Exchange (a real, production project). | The repo page downloaded only as a short description. |
| [Pro/dkim-exchange – Releases](https://github.com/Pro/dkim-exchange/releases) | code / community | Release history, version requirements. | From v3.4.0: minimum supported versions are Exchange 2019 (RTM and later), 2016 (CU13+) and 2013 (CU23+). Release note: target framework changed to 4.8 for Exchange versions that require it. Officially installed through the GUI Configuration Tool. |
| [daco-tech/dkim-exchange](https://github.com/daco-tech/dkim-exchange) | code | Another fork of the same DKIM agent. | The download returned only the description. |
| [Shadow0ps/SpamassassinAgent](https://github.com/Shadow0ps/SpamassassinAgent) | code | A SpamAssassin agent for Exchange. | The download returned only the description; I did not check the code or Exchange versions. |

## 5. Debugging and diagnostics

| Source | Type | What it covers | Notes |
|---|---|---|---|
| [Common Support Issues with Transport Agents (Exchange Master)](https://exchangemaster.wordpress.com/tag/transport-agent/) | community | Diagnosing mail flow slowed down by a third-party agent. | Example: after "disabling" an antivirus in its GUI, `Get-TransportAgent` still showed the agent as Enabled, so disable the agent with `Disable-TransportAgent` and check its state. A paraphrase of the fragment I saw. |
| [Signature 365 transport agent debug log file (Symprex)](https://support.symprex.com/signature-365/server-side/troubleshooting/signature-365-transport-agent-debug-log-file) | community / vendor | How a commercial agent enables verbose logging (registry values, log folder). | Shows a pattern; it is not documentation for developers. |
| [About: Exchange Transport Agents](https://learn.microsoft.com/en-us/archive/blogs/webdav_101/about-exchange-transport-agents) (as above) | official (blog) | Recommendation to attach a debugger and test on a separate server; warning about the Application Log. | Does not describe concrete steps for attaching to the process. |
| [InspectingAgent](https://github.com/kavejo/TransportAgents/wiki/InspectingAgent) (as above) | code | Logging to the Event Log as a diagnostic technique. | Requires permissions on the Event Log source. |

## Where to start

Start with the official overview "Transport agents in Exchange Server", which explains the `SmtpReceiveAgent`, `RoutingAgent` and `DeliveryAgent` classes, the events, and the limits of each transport service. Then read the short blog "About: Exchange Transport Agents" for practical rules (.NET version, debugger, logging, performance). Practice writing code on the samples: the InspectingAgent page (the whole cycle from DLL to `Install-TransportAgent`) and the mstehle blog sample (forking a message, headers, MAPI). For the `RoutingAgent` class, the only official event description I found covers 2013, so treat it as a pattern and verify in SE. As a production agent example (installation, version requirements, target framework 4.8), use the code and releases of Pro/dkim-exchange. Deployment and management are covered by "Manage transport agents" and the `Install-TransportAgent` cmdlet page. Check the .NET requirements for SE in Microsoft's supportability matrix, because secondary sources say 4.8/4.8.1.

## Documentation gaps (from what I found)

- I found no official, current "write an agent from scratch" tutorial for 2016/2019/SE; the official coding pages I opened cover 2013 or are archived blogs.
- None of these sources say where to get the SDK/DLL (`Microsoft.Exchange.Data.Transport`) or list the namespaces for SE; references are usually taken from the server, but the pages I opened did not confirm it.
- No concrete description of debugging (attaching to the transport process); the blog only recommends a debugger.
- No official summary of SE vs 2019 differences for the agent API; I found only platform requirements (.NET 4.8/4.8.1 per secondary sources).
- No material on unit testing or mocking transport events.
