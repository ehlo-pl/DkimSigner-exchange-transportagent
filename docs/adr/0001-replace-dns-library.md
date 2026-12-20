# ADR 0001: Replace the DNS library used for the DKIM TXT check

* Status: Accepted
* Date: 2026-12-18

## Drivers

* The configuration tool checked DNS with Heijden.Dns 2.0.0. That library is old and unmaintained.
* The check compared only the first TXT record. A name with several TXT values could report a mismatch even when the DKIM record was present.
* A long DKIM public key is often split across several character-strings in one TXT record. Those parts have to be joined before the `p=` value can be compared.
* Exchange servers often resolve through the transport service DNS lists, not only through the Windows adapter resolvers.

## Context

Operators publish `selector._domainkey.domain` and then need to know whether the published `p=` value matches the local key. The original GUI did that lookup in `MainWindow.btDomainCheckDNS_Click`. Finding L10 in the 18 December 2026 review recorded both the first-record bug and the stale library.

The review suggested scanning every TXT record and considering the system DNS APIs.

## Decision

Use DnsClient 1.8.0 for the DKIM TXT lookup.

* Read every TXT answer.
* Join the character-strings of each record.
* Select the value that looks like a DKIM record.
* Compare its `p=` value with the suggested record.
* Query Windows DNS by default.
* With `-ExchangeDns`, prefer Exchange `ExternalDNSServers`, then `InternalDNSServers`, then Windows DNS.

The same check now lives in `DkimDnsCheck` and is called by `Test-DkimSignerDns`.

## Alternatives considered

* Keep Heijden.Dns and only fix the first-record bug. That would leave an unmaintained resolver in the package.
* Use only the Windows DNS APIs. That would not query the Exchange transport DNS lists when those lists differ from the adapter resolvers.
* Shell out to `Resolve-DnsName`. That would tie the check to a PowerShell cmdlet and make the library harder to test.

## Consequences

* The release package ships `DnsClient.dll`.
* A domain with extra TXT records can still pass the DKIM check.
* Long keys can be compared after the TXT parts are joined.
* The check can follow Exchange DNS settings when the operator asks for that.
* DNS failures stay errors. A missing record is reported as a missing record.
