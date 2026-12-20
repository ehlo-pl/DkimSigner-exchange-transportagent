# ADR 0009: Verify release packages before an elevated install

* Status: Accepted
* Date: 2026-12-18

## Drivers

* Install runs elevated and copies files into Program Files, then registers a transport agent.
* A downloaded zip can be replaced, truncated, or crafted with paths outside the extract folder.
* Operators also install from a local zip, not only from a GitHub download.

## Context

3.5.2 added SHA-256 checks for GitHub downloads. Later work kept local zip install, required a matching hash when `SHA256SUMS.txt` sits next to the zip, and rejected archive paths outside the extract root.

## Decision

Before an elevated install from a zip:

* Check `SHA256SUMS.txt` when that file is present.
* Extract only inside the extract root.
* Accept the current module layout and the older flat 3.5.x layouts.

`SHA256SUMS.txt` lists `{hash}  {filename}` with two spaces.

## Alternatives considered

* Trust any zip the operator selects.
* Require a GitHub download URL and refuse local zips. Offline and lab installs still need a local package.

## Consequences

* A wrong or missing hash next to the zip fails the install.
* Zip-slip paths are rejected.
* Installation docs tell operators to download both the zip and the sums file.
