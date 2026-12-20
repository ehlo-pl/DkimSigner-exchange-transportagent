# ADR 0008: Leave RequireInternalSender off by default

* Status: Accepted
* Date: 2026-12-18

## Drivers

* Many Exchange servers sign mail from printers, scanners, and applications that arrive through an anonymous relay connector.
* Exchange marks those senders `Anonymous`, not `Internal`.
* A default of `RequireInternalSender = true` would silently stop signing that mail after an upgrade.
* The same default means spoofed mail that arrives from the internet with a configured sender domain can also be signed.

## Context

Finding H1 recommended turning the check on for new installs. The follow-up kept the default off so existing relay mail stays signed, and documented when to turn the check on.

## Decision

`RequireInternalSender` defaults to false.

When every legitimate sender is marked Internal, the operator can set it to true. Relays that must stay signed should be Externally Secured and limited to the device addresses.

The agent logs a throttled warning when it signs mail that Exchange did not mark Internal.

## Alternatives considered

* Default the check to true for new `settings.xml` files and keep false only for older files.
* Refuse to sign Anonymous senders always, with no setting.

## Consequences

* Fresh installs keep signing printer and application mail.
* Operators who need a stricter trust check must turn the setting on after they inspect relays.
* Configuration and Edge lab docs describe both modes.
