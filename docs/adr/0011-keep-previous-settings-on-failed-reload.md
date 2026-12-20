# ADR 0011: Keep the previous settings when a reload cannot load any domain key

* Status: Accepted
* Date: 2026-12-18

## Drivers

* The agent watches `settings.xml` and reloads without restarting transport.
* A bad edit, a missing key folder, or a permissions mistake must not turn a working signer into an agent that signs nothing.
* A missing key for only one of several domains can skip that domain. A total key-load failure is different.

## Context

Finding H2: if every domain key failed to load, `UpdateSettings` still replaced the live map with an empty dictionary. Signing then stopped until a later successful reload.

## Decision

If `settings.xml` lists one or more domains and none of their keys can be loaded, treat the reload as failed.

Keep the previous settings and log an error. An empty domain list is still allowed and clears signing. Invalid XML already kept the previous settings.

## Alternatives considered

* Apply the empty map and sign nothing until the keys are fixed.
* Refuse to start the agent when any key is missing. That would be stricter than the current per-domain skip.

## Consequences

* A broken key rollout does not disable signing for domains that were already working.
* Operators must read the Application log after a reload.
* Tests cover the agent and the factory for the all-keys-missing case.
