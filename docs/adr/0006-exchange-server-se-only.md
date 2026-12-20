# ADR 0006: Support Exchange Server SE only in 3.5.x

* Status: Accepted
* Date: 2026-12-18

## Drivers

* The original project last released 3.4.0 in April 2022 and still documented Exchange 2013, 2016, and 2019.
* This fork targets current Exchange Server Subscription Edition.
* Exchange SE requires .NET Framework 4.8 and a supported Windows Server version.
* Keeping older Exchange reference assemblies would multiply build and test matrices for servers this line does not support.

## Context

3.5.0 raised the minimum supported version to Exchange Server SE RTM (15.2.2562.17). Users of Exchange 2019, 2016 CU13 and later, or 2013 CU23 and later are pointed at 3.4.0 from the original repository.

## Decision

3.5.x supports Exchange Server SE RTM and later only.

Install checks that requirement. Documentation for earlier Exchange versions stays with the older releases.

## Alternatives considered

* Keep building against Exchange 2013/2016/2019 as the original project did.
* Support Exchange 2019 and SE together. That would keep a second runtime target after Microsoft moved current support to SE.

## Consequences

* The agent is compiled against Exchange 15 reference assemblies for SE.
* Requirements and supported-versions pages describe SE, Windows Server 2019/2022/2025, and .NET Framework 4.8.
* Upgrade notes for 3.4.0 and earlier still point at the original wiki.
