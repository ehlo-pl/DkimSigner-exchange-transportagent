# Draft: note to the Pro/dkim-exchange team

Status: draft. Not sent.

Suggested channel: a GitHub issue on [Pro/dkim-exchange](https://github.com/Pro/dkim-exchange/issues), or a direct note to [@Pro](https://github.com/Pro), the repository owner named in the 15 May 2023 notice.

Suggested subject or issue title:

Thank you for Exchange DKIM Signer, and a note about a separate 3.5 continuation

---

Hello @Pro and the Exchange DKIM Signer team, Dear @Pro, @DJBenson and other kind contributors, 

Thank you for inventing and developing this software for years. Exchange DKIM Signer was a great project. It gave on-premises Exchange a practical DKIM signer while verndor who should provide us it out of the box didn't do it, and collected careful work from many contributors. I am grateful for that.

I depend on it in some environment (limited, but still importnant) so I have decided to continue the work in a separate repository, [ehlo-pl/DkimSigner-exchange-transportagent](https://github.com/ehlo-pl/DkimSigner-exchange-transportagent), and not to contribute those changes back to Pro/dkim-exchange. The changes are too big for a normal pull request: the 3.5 line targets Exchange Server SE, replaces the Windows Forms configuration tool with the `DkimSigner` PowerShell module, and adds tests, packaging, and other maintenance work. I am also a control geek. I want to keep this line under my own care for now, and to learn how it propagates.

Please confirm whether you want to introduce this contribution into your repository, and whether you want to adopt me onto the team, or not. I will respect your decision, whichever way it goes.

If you prefer that the original repository stay as it is, I will keep the continuation separate, keep pointing users of 3.4.0 and earlier to your releases and wiki, and leave your project credited as the origin of this work.

Thank you again for the years of work.

Best regards,  

Ziemek Borowski
