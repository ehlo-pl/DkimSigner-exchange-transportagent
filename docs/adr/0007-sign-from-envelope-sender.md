# ADR 0007: Choose the signing domain from the envelope sender

* Status: Accepted
* Date: 2026-12-18

## Drivers

* The transport agent signs as the server that is sending the message.
* Exchange exposes the SMTP envelope sender as `MailItem.FromAddress`.
* NDRs and some system messages can have an empty envelope sender. `Message.Sender` is the fallback.
* Domain matching is exact and case-insensitive. A key for `example.com` does not sign `sub.example.com`.

## Context

Finding H3 in the 18 December 2026 review noted that DKIM and DMARC alignment depend on the RFC 5322 `From` header. The review suggested resolving the signing domain from `From` and using the envelope only as a fallback.

The existing agent already chose the envelope domain. That behavior was kept and documented.

## Decision

Choose the signing domain from `MailItem.FromAddress`, then from `Message.Sender` if the envelope sender is empty.

Still include the `From` header in the signature. When the envelope domain and the `From` domain differ, `d=` is the envelope domain. Operators who rely on DMARC alignment must keep those domains the same.

## Alternatives considered

* Sign with the `From` header domain, as the review suggested.
* Sign with the organizational parent domain, so `example.com` would also sign `sub.example.com`.

## Consequences

* Relayed mail is signed with the domain Exchange is routing, not necessarily the visible From domain.
* The Edge lab test S-07 records `d=` of the envelope sender when From is different.
* Configuration docs describe the rule and the DMARC consequence.
