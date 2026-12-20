# Domain lifecycle runbook

Internal operating notes for DKIM Signing Transport Agent for Exchange Server SE. The public procedure is [Domain lifecycle](../Domain-Lifecycle.md). This page is for the people who run the requests. It is not included in the release HTML.

## Separation of duty

Three roles stay separate even when one person could technically do all three.

| Role | Access | Forbidden |
| --- | --- | --- |
| Domain Owner | Approves DKIM for a named domain. Confirms TXT versus CNAME. Approves rotation and retirement. | Creating keys. Editing `settings.xml`. Publishing DNS. |
| Exchange Admin | Elevated Exchange Management Shell, `C:\Program Files\Exchange DkimSigner`, `keys`, Application log `Exchange DKIM`. | Publishing DNS. Sending private keys, PEM files, or `Export-DkimSignerConfig` zips to DNS or ticket queues. |
| DNS Admin | Authoritative DNS for the zones named in the request. | Approving a domain. Holding private keys. Changing Exchange. Inventing a selector or `p=` value that was not in the approved request. |

A ticket that contains a private key is a key-compromise incident. Stop, rotate the selector, and do not publish that key.

## Product facts the runbook depends on

* The agent signs after `Set-DkimSignerDomain`. DNS publication is not a product gate. The runbook makes it a process gate.
* One `DomainElement` holds one domain, one selector, and one private key path. Rotation replaces the selector.
* `New-DkimSignerKey` returns `Path` and `DnsRecord`. `DnsRecord` is `v=DKIM1; k=rsa; p=...`.
* `Set-DkimSignerDomain` refuses a missing file or a file that is not a private key, and leaves `settings.xml` unchanged.
* `Test-DkimSignerDns` queries TXT at `selector._domainkey.domain`, joins TXT character-strings, picks the value that looks like DKIM, and compares `p=` with the local key. Exit success is `KeyMatches`.
* The check uses DnsClient `QueryType.TXT`. A recursive resolver follows a CNAME and returns the target TXT. The command does not print the CNAME itself.
* Default DNS is the Windows resolver. `-ExchangeDns` uses Exchange `ExternalDNSServers`, then `InternalDNSServers`. `-Server` sets explicit resolvers.
* Relative key paths resolve under `keys\`. Absolute paths are used as written.
* `Remove-DkimSignerDomain` does not delete the key file and does not change DNS.
* Domain matching is exact and case-insensitive. Envelope sender chooses the signing domain. See [Configuration](../Configuration.md#which-mail-is-signed).

## States

| State | Exchange | DNS | Who moves it forward |
| --- | --- | --- | --- |
| Requested | No key required yet | Unchanged | Domain Owner approval |
| Key created | PEM on the server, domain not in `settings.xml` | Unchanged | Exchange Admin DNS request |
| DNS pending | Key exists, signing off | Unchanged | Domain Owner approval of the DNS request |
| DNS published | Key exists, signing off | TXT or CNAME live | Exchange Admin `Test-DkimSignerDns` |
| Verified | Check matches | Record matches `p=` | Exchange Admin `Set-DkimSignerDomain` |
| Signing | Domain in `settings.xml` | Record remains | Operate, rotate, or retire |
| Rotating | New key created, old selector still signing | Old and new selector records both published | Switch selector after the new check matches |
| Retired | Domain removed | Record deleted after approval | Close the ticket |

Do not leave a domain in Signing while DNS is missing or mismatched.

## Onboarding runbook

### Domain Owner

1. Name the domain, for example `example.com`.
2. Confirm this Exchange organization is allowed to sign mail for that domain.
3. Choose publication:
   * TXT on `selector._domainkey.example.com`, or
   * CNAME from that name to a TXT in a zone the DNS Admin names.
4. Record the approval id.

### Exchange Admin

1. Confirm the agent is installed: `Get-DkimSignerConfig`, `Get-TransportAgent`.
2. Create the key:

```powershell
Import-Module DkimSigner
$key = New-DkimSignerKey -Path example.com.pem -Bits 2048
$key | Format-List Path, DnsRecord
```

3. Confirm the file contains a private key. `Set-DkimSignerDomain` will check this again later.
4. Open the DNS request from the template below. Attach `DnsRecord`. Do not attach the PEM.
5. Wait. Do not run `Set-DkimSignerDomain` yet.
6. After DNS Admin confirmation, wait at least one TTL, then:

```powershell
Test-DkimSignerDns -Domain example.com -Selector selector1 -PrivateKeyFile example.com.pem
Test-DkimSignerDns -Domain example.com -Selector selector1 -PrivateKeyFile example.com.pem -ExchangeDns
```

7. If both checks match, enable signing:

```powershell
Set-DkimSignerDomain -Domain example.com -Selector selector1 -PrivateKeyFile example.com.pem
Get-DkimSignerDomain -Domain example.com
```

8. Send a test message from `user@example.com` to an external recipient. Record the DKIM result and any `Exchange DKIM` errors.
9. Return the check result to the Domain Owner.

If `Test-DkimSignerDns` fails, leave signing off and send the status text back to the DNS Admin.

### DNS Admin

1. Accept only a request that has Domain Owner approval and no private key material.
2. Run the pre-checks in the next section.
3. Publish exactly the approved type and value.
4. Query the authoritative servers, then a public recursive resolver.
5. Return name, type, value, TTL, and the time of publication.

## DNS pre-checks

Query the selector name before writing anything:

```powershell
Resolve-DnsName -Name selector1._domainkey.example.com -Type ANY -Server <authoritative>
Resolve-DnsName -Name selector1._domainkey.example.com -Type CNAME -Server <authoritative>
Resolve-DnsName -Name selector1._domainkey.example.com -Type TXT -Server <authoritative>
```

`Resolve-DnsName -Type ANY` is not supported by every server. When it fails, query CNAME and TXT separately, and ask the zone owner for any other types at that name.

| Intended publication | Selector name today | Action |
| --- | --- | --- |
| TXT | Empty | Create the TXT. |
| TXT | TXT with the same `p=` | Leave it. Report that it already matches. |
| TXT | TXT with a different `p=` | Stop. This is a replace. Need a rotation or an approved overwrite. |
| TXT | CNAME | Stop. A TXT cannot be added beside a CNAME. Remove the CNAME only with an approved change, then create the TXT. |
| CNAME | Empty | Confirm the target TXT, then create the CNAME. |
| CNAME | CNAME to the approved target | Leave it. Check the target TXT. |
| CNAME | CNAME to a different target | Stop. Need an approved replace. |
| CNAME | TXT, A, AAAA, MX, NS, or any other type | Stop. A CNAME cannot share that name. |

Then check the CNAME target:

| Target name today | Action |
| --- | --- |
| TXT with the approved `p=` | Ready for the CNAME. |
| Empty | Create the TXT first, then the CNAME. |
| CNAME | Stop. Publish the TXT on a name that is not a CNAME. |
| TXT with a different `p=` | Stop. Do not point a new selector at someone else's key. |

CNAME exclusivity is the usual failure when a domain already has a TXT DKIM record and someone later adds a CNAME for a hosted key, or the reverse. The zone then serves inconsistent answers, and `Test-DkimSignerDns` may see the old key, the new key, or no usable TXT.

## Request template

```
DKIM DNS request
Approval id:
Action: create | replace | delete
Signing domain: example.com
Selector: selector1
Query name: selector1._domainkey.example.com
Publication: TXT | CNAME
TTL:

If TXT:
  TXT value: v=DKIM1; k=rsa; p=...

If CNAME:
  CNAME target: selector1.dkim.example.net
  Target TXT name: selector1.dkim.example.net
  Target TXT value: v=DKIM1; k=rsa; p=...

Private key attached: no
Requested by: Exchange Admin
Approved by: Domain Owner
```

Reject the request when the query name is not `selector._domainkey.domain`, when the TXT value has no `p=`, or when a CNAME request does not name the target TXT.

## Verification notes

`Test-DkimSignerDns` success means the `p=` value matches. It does not prove:

* the CNAME target name is the one the Domain Owner approved
* no second conflicting record exists on another authoritative server
* DMARC alignment, which also needs SPF or DKIM alignment with the `From` header domain
* that the envelope domain and the `From` header domain are the same

When the publication is a CNAME, also record:

```powershell
Resolve-DnsName -Name selector1._domainkey.example.com -Type CNAME
Resolve-DnsName -Name selector1.dkim.example.net -Type TXT
```

Split DNS: internal resolvers and public resolvers can disagree. Run `Test-DkimSignerDns` with the Windows resolver and with `-ExchangeDns`. Receivers on the internet use public DNS. Publish the record where those receivers look.

A long key split across TXT strings is normal. The product joins those strings. A truncated paste in the ticket is not normal. Compare the published `p=` with `DnsRecord` before closing.

## Rotation runbook

Use a new selector. Keep the old DNS record until old signatures have expired. A practical wait is 48 hours after the selector switch, or longer if the Domain Owner requires it.

1. Domain Owner approves rotation for `example.com`.
2. Exchange Admin creates `example.com-selector2.pem`.
3. DNS request for `selector2._domainkey.example.com`, same publication type unless the Domain Owner changes it.
4. If the old record is a TXT and the new record is a CNAME, they are different names. That is allowed. Do not put the CNAME on `selector1._domainkey.example.com` while the old TXT is still required there.
5. DNS Admin publishes the new name. Old name stays.
6. Exchange Admin verifies `selector2`.
7. Exchange Admin runs `Set-DkimSignerDomain` with `selector2` and the new key file.
8. Confirm new mail verifies with `selector2`.
9. After the wait, Domain Owner approves deletion of the old selector name.
10. DNS Admin deletes the old record. If the old record was a CNAME, delete the CNAME first. Delete a target TXT only when no remaining CNAME uses it.
11. Exchange Admin deletes `example.com.pem` only after `Get-DkimSignerDomain -Domain example.com` shows the new key file.

Emergency rotation after a suspected key leak skips the wait for the old selector only when the Domain Owner accepts that in-flight mail may fail DKIM. Publish the new selector, switch signing, then delete the leaked public record.

## Retirement runbook

1. Domain Owner approves retirement.
2. Exchange Admin removes the domain from signing:

```powershell
Remove-DkimSignerDomain -Domain example.com
Get-DkimSignerDomain -Domain example.com
```

3. Mail from `example.com` is now unsigned. Confirm that is the intended result.
4. DNS request, action `delete`, with Domain Owner approval.
5. DNS Admin deletes the selector record after the same pre-checks. For CNAME, delete the CNAME. Leave a shared target TXT if another domain still points to it.
6. Exchange Admin deletes the unused PEM.
7. `Test-DkimSignerDns` is expected to fail after deletion. Record that result on the ticket.

## Failure handling

| Symptom | Likely cause | Action |
| --- | --- | --- |
| `No record found for selector1._domainkey.example.com` | Not published, wrong name, CNAME target missing, TTL not elapsed, split DNS | DNS Admin checks authoritative and public answers. Signing stays off. |
| `DNS record public key does not match` | Wrong `p=`, old key still published, CNAME points at another key | Do not enable signing. Compare ticket, DNS, and `DnsRecord`. |
| `Could not extract public key from DNS record` | TXT is not a DKIM record, or CNAME landed on an unrelated TXT | Fix the published value. |
| Check matches, receivers fail DKIM | Signing not enabled, TNEF, later hop rewrites a `Simple` signature, `From` domain differs from `d=` | See [Configuration](../Configuration.md) and [Troubleshooting](../Troubleshooting.md). |
| Domain enabled before DNS | Process gate skipped | Remove the domain or accept failing signatures until DNS matches. Prefer removing the domain until the check matches. |
| CNAME and TXT both requested at the selector name | Request error | Reject. Choose one publication type. |

## Key custody

* Private keys live in `C:\Program Files\Exchange DkimSigner\keys` unless an absolute path was configured.
* `Install-DkimSigner` limits that folder to Administrators, SYSTEM, and Network Service, unless an administrator already set an explicit ACL.
* `Export-DkimSignerConfig` zips contain private keys. Treat the zip as a secret. It is not a DNS request attachment.
* Lab keys from `docs/Integration-Test-Edge.md` stay in the lab. Do not publish them for `example.com` or any real domain.

## Ticket close criteria

* Domain Owner approval ids are on the ticket.
* DNS Admin published or deleted the exact approved record.
* For onboarding or rotation, `Test-DkimSignerDns` matched before signing was enabled or switched.
* For onboarding, a signed test message was recorded.
* For retirement, `Get-DkimSignerDomain` no longer lists the domain, and the selector name no longer returns the DKIM key.
* No private key material is stored on the ticket.
