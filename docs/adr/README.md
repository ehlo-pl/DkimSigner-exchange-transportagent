# Architecture decision records

These notes record why the current product looks the way it does. Operator instructions stay in the other `docs/` pages. Each decision has its own file.

| ID | Decision |
| --- | --- |
| [0001](0001-replace-dns-library.md) | Replace the DNS library used for the DKIM TXT check |
| [0002](0002-add-configuration-cli.md) | Add a configuration CLI library |
| [0003](0003-remove-windows-forms-gui.md) | Remove the Windows Forms configuration tool |
| [0004](0004-distribute-powershell-module.md) | Distribute the release as the `DkimSigner` PowerShell module |
| [0005](0005-cli-as-dll.md) | Ship the configuration library as `DkimSigner.Cli.dll`, not an executable |
| [0006](0006-exchange-server-se-only.md) | Support Exchange Server SE only in 3.5.x |
| [0007](0007-sign-from-envelope-sender.md) | Choose the signing domain from the envelope sender |
| [0008](0008-require-internal-sender-default-off.md) | Leave `RequireInternalSender` off by default |
| [0009](0009-verify-release-packages.md) | Verify release packages before an elevated install |
| [0010](0010-export-import-configuration.md) | Export and import settings and keys as a zip |
| [0011](0011-keep-previous-settings-on-failed-reload.md) | Keep the previous settings when a reload cannot load any domain key |
| [0012](0012-keep-mail-moving.md) | Keep Exchange mail moving when signing fails |

0001 through 0003 are the decisions named first. 0004 through 0012 are later or earlier product decisions with the same kind of lasting effect.

Please add a new record when a change alters application behavior, including signing, settings reload, keys, sender trust, install, package verification, and other rules an operator or administrator can observe. Use the next number, follow the same headings as the existing records, and add the new file to the table above. The [Code of Conduct](../../.github/CODE_OF_CONDUCT.md) asks for that justification.
