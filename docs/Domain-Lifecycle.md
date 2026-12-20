# Domain lifecycle

A signing domain in this product has two halves. The Exchange server holds the private key and signs mail. DNS publishes the matching public key so receivers can verify the signature. Those halves are owned by different people.

This page is the public operator procedure. It assumes separation of duty:

| Role | Owns | Does not do |
| --- | --- | --- |
| Domain Owner | The business domain, for example `example.com`. Approves DKIM publication, rotation, and retirement for that domain. | Generate keys, edit Exchange, or change DNS without an approved request. |
| Exchange Admin | The Exchange server, the `DkimSigner` module, private keys, `settings.xml`, and signing tests. | Publish DNS records. Send a private key to anyone. |
| DNS Admin | Authoritative DNS for the zone. Implements approved technical requests. | Approve a domain for DKIM. Receive or store private keys. Change Exchange settings. |

The Domain Owner approves. The Exchange Admin prepares the public record and the request. The DNS Admin publishes exactly what the approved request names.

Install the agent first. See [Installation](Installation.md). Command details are in [Configuration](Configuration.md).

## What the product stores

For each signing domain the agent needs:

* the domain name, for example `example.com`
* one selector, for example `selector1`
* a PEM private key file

```powershell
Import-Module DkimSigner
New-DkimSignerKey -Path example.com.pem -Bits 2048
```

`New-DkimSignerKey` writes the private key under `C:\Program Files\Exchange DkimSigner\keys` and returns the suggested public record:

```
v=DKIM1; k=rsa; p=<base64 public key>
```

That public record is the only key material that leaves the Exchange server. The private key stays on the server.

The DNS name receivers query is:

```
selector1._domainkey.example.com
```

Domain matching is exact. A key for `example.com` does not sign `sub.example.com`. Each domain that must be signed needs its own lifecycle.

The agent starts signing a domain as soon as `Set-DkimSignerDomain` writes it to `settings.xml`. Publish and verify DNS before that step. Otherwise the server signs mail that receivers cannot verify.

## Two ways to publish the public key

Receivers always need a TXT record that contains `v=DKIM1` and `p=`. That TXT can sit on the selector name, or on another name that the selector name points to with a CNAME.

### TXT on the selector name

Use this when the Domain Owner's zone will hold the DKIM key itself.

```
selector1._domainkey.example.com.  IN TXT  "v=DKIM1; k=rsa; p=<base64 public key>"
```

A long RSA key may be split into several character-strings in that one TXT record. DNS tools usually do that. Receivers join the strings.

### CNAME from the selector name to a TXT elsewhere

Use this when the public key is hosted in another zone, for example a DNS zone the DNS Admin already operates, or a shared key host.

```
selector1._domainkey.example.com.  IN CNAME  selector1.dkim.example.net.
selector1.dkim.example.net.        IN TXT    "v=DKIM1; k=rsa; p=<base64 public key>"
```

The CNAME target must resolve to the DKIM TXT. The target name is chosen by the DNS Admin and written in the request. `example.net` above is only the zone that holds the TXT. Mail is still signed as `example.com`.

### CNAME exclusivity

A CNAME cannot share its name with any other record type. RFC 1034 forbids other data at a CNAME node, apart from DNSSEC records that belong with the CNAME.

At `selector1._domainkey.example.com` you may publish either:

* one CNAME, or
* TXT, and any other non-CNAME types the zone already needs

You may not publish both a CNAME and a TXT at that name. You may not add a CNAME next to an existing TXT, A, AAAA, MX, or NS at that name. You may not add a TXT next to an existing CNAME.

The CNAME target is a different name. That target holds the TXT. The target must not itself be a CNAME if you can publish the TXT there directly.

Before any change, the DNS Admin looks up the selector name and the target name and records what already exists.

## Lifecycle

```
request → approve → create key → DNS request → publish → verify DNS → enable signing → operate → rotate or retire
```

### 1. Request and approval

The Domain Owner asks for DKIM on `example.com`, or approves a request from mail operations. The approval names the domain, the environment, and whether the public key will be a TXT on `example.com` or a CNAME to another zone.

No key is created and no DNS is changed before that approval.

### 2. Exchange Admin creates the key

On the Exchange server, in an elevated Exchange Management Shell:

```powershell
Import-Module DkimSigner
$key = New-DkimSignerKey -Path example.com.pem -Bits 2048
$key.Path
$key.DnsRecord
```

Use 2048 bits or more. Keep the `.pem` file on the server. Do not paste it into a ticket, mail, or chat.

Choose a selector that is a DNS label: letters, digits, and hyphens, 1 to 63 characters. `selector1` is enough for the first key. A later rotation uses a new selector, for example `selector2`.

### 3. Exchange Admin opens the DNS request

The request to the DNS Admin contains only public data:

* Domain Owner approval reference
* action: create, replace, or delete
* signing domain: `example.com`
* selector: `selector1`
* query name: `selector1._domainkey.example.com`
* record type: `TXT` or `CNAME`
* for TXT: the exact `DnsRecord` value from `New-DkimSignerKey`
* for CNAME: the target name, and the TXT name and value that must exist at that target
* TTL, if the zone has a required value
* requested date

The request never contains the private key, the `.pem` file, or `settings.xml`.

### 4. Domain Owner approves the DNS request

The Domain Owner checks that the domain, selector, and publication method match the approval. After that approval the DNS Admin may change the zone.

### 5. DNS Admin publishes the record

For a TXT publication, the DNS Admin creates the TXT at `selector1._domainkey.example.com`.

For a CNAME publication, the DNS Admin:

1. Confirms `selector1._domainkey.example.com` has no other records.
2. Creates or confirms the TXT at the target name.
3. Creates the CNAME at `selector1._domainkey.example.com`.

The DNS Admin then reports the published name, type, and value back to the Exchange Admin.

### 6. Exchange Admin verifies DNS

Wait for the zone TTL, then:

```powershell
Test-DkimSignerDns -Domain example.com -Selector selector1 -PrivateKeyFile example.com.pem
```

A match prints `DNS record public key is correct`. The check queries TXT at `selector1._domainkey.example.com`. A recursive resolver follows a CNAME and returns the TXT at the target. If the check reports no record, look up the CNAME and the target separately.

Pass `-ExchangeDns` to query the DNS servers configured on the Exchange transport service.

Do not enable signing until this check matches.

### 7. Exchange Admin enables signing

```powershell
Set-DkimSignerDomain -Domain example.com -Selector selector1 -PrivateKeyFile example.com.pem
Get-DkimSignerDomain -Domain example.com
```

The agent reloads `settings.xml` without a transport restart. Send a message from `user@example.com` to an external mailbox and confirm the DKIM result. Also check the Application log for source `Exchange DKIM`. See [Troubleshooting](Troubleshooting.md).

### 8. Operate

Keep the private key on the Exchange server. `Get-DkimSignerDomain` lists the domain, selector, and key file. `Test-DkimSignerDns` can be repeated after any DNS change.

`RequireInternalSender` stays a separate decision. See [Which mail is signed](Configuration.md#which-mail-is-signed).

### 9. Rotate the key

Rotation uses a new selector so the old public key stays in DNS while messages signed with the old key are still in transit.

1. Domain Owner approves rotation of `example.com`.
2. Exchange Admin creates `example.com-selector2.pem` and a request for `selector2._domainkey.example.com`.
3. Domain Owner approves the DNS request.
4. DNS Admin publishes the new TXT, or the new CNAME and its target TXT. The old selector record stays in place.
5. Exchange Admin runs `Test-DkimSignerDns -Domain example.com -Selector selector2`.
6. Exchange Admin runs `Set-DkimSignerDomain -Domain example.com -Selector selector2 -PrivateKeyFile example.com-selector2.pem`.
7. After the old signatures have expired, Domain Owner approves removal of `selector1._domainkey.example.com`. DNS Admin deletes that record. If it was a CNAME, delete the CNAME first. Delete the target TXT only when no other name still points to it.
8. Exchange Admin removes the unused private key file only after the domain no longer references it.

The product stores one selector per domain. `Set-DkimSignerDomain` replaces the selector. It does not keep both selectors active on the server.

### 10. Retire the domain

1. Domain Owner approves retirement of DKIM for `example.com`.
2. Exchange Admin runs `Remove-DkimSignerDomain -Domain example.com`. Mail from that domain then goes out unsigned. Other domains stay signed. The key file is not deleted.
3. Domain Owner approves deletion of the DNS record.
4. DNS Admin deletes `selector1._domainkey.example.com`. For a CNAME publication, delete the CNAME. Delete the target TXT only when nothing else uses it.
5. Exchange Admin deletes the unused private key file after confirming `Get-DkimSignerDomain -Domain example.com` returns nothing.

To stop signing for every domain, uninstall the agent as described in [Uninstalling](Uninstalling.md), then retire each domain's DNS record with the same approvals.

## Second domain

`example.org` follows the same lifecycle with its own key, selector, approval, and DNS name, for example `selector1._domainkey.example.org`. Publishing `example.com` does not sign `example.org`.

## What each role hands over

| From | To | Hands over |
| --- | --- | --- |
| Domain Owner | Exchange Admin | Approval to create or rotate a key for the domain |
| Exchange Admin | DNS Admin | Public DNS request: name, type, value or CNAME target |
| Domain Owner | DNS Admin | Approval of that DNS request |
| DNS Admin | Exchange Admin | Confirmation of the published record |
| Exchange Admin | Domain Owner | `Test-DkimSignerDns` result and a signed-mail test result |

Internal runbooks, request templates, and DNS pre-checks are in the repository under `docs/internal/`. They are not part of the release HTML.
