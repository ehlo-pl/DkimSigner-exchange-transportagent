# ADR 0010: Export and import settings and keys as a zip

* Status: Accepted
* Date: 2026-12-19

## Drivers

* Several Exchange servers often need the same domains, selectors, and private keys.
* Copying `settings.xml` and `keys` by hand is easy to get wrong and easy to leak.
* Upgrade should keep settings, but a new server still needs a controlled way to receive them.

## Context

The request was to export configuration from one machine and deploy it to the others, including keys. The zip is a secret because it contains private keys.

## Decision

`Export-DkimSignerConfig` writes `settings.xml` and the private keys to a zip.

Called without `-Path`, the file name is `dkim-config-{yyyyMMdd-HHmmss}Z-{hostname}-{samaccountname}.zip`. The timestamp is UTC.

`Import-DkimSignerConfig` installs that zip on another server after the agent is installed. `-LogLevel` can override the exported log level.

## Alternatives considered

* Document manual copy of `settings.xml` and `keys`.
* Store configuration in Active Directory or a share. That would add a new runtime dependency the agent does not have.

## Consequences

* Multi-server rollout has one documented path.
* Export files must be handled as secrets.
* `.gitignore` ignores `dkim-config-*.zip`.
