# ADR 0012: Keep Exchange mail moving when signing fails

* Status: Accepted
* Date: 2026-12-18

## Drivers

* The agent runs inside `MSExchangeTransport`. An unhandled error can stall or crash mail flow.
* DKIM is authentication for mail that is already accepted. A missing signature is better than a lost message.
* Settings reload, logging, and signing all run on transport threads.

## Context

The 3.5.2 work made transport safer: settings and event-log failures no longer stop transport, and the agent completes the Exchange async context. Later notes in `docs/internal/dkimsiginer-tranport-agent-internals.md` describe the remaining rewrite risk.

## Decision

The agent never deletes, defers, or rejects a message because signing failed.

* Catch signing and settings errors.
* Log them to the Application log, source `Exchange DKIM`.
* Resume and complete the async context in `finally`.
* Do not throw from settings watcher callbacks or event-log paths.
* If signing fails, send the message without a signature.

## Alternatives considered

* Defer or reject mail that cannot be signed. That would make DKIM a delivery gate and raise the cost of a bad key or a TNEF message.
* Sign on a later hop only. This product is the Exchange transport signer.

## Consequences

* Operators must monitor the event log. Unsigned mail can still be delivered.
* A failed rewrite can still damage content even though the message is not dropped. That risk is documented.
* Transport availability stays ahead of signature completeness.
