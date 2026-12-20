extern alias dkimcli;
using System;
using System.IO;
using System.Security.AccessControl;
using System.Security.Principal;
using System.Text.RegularExpressions;
using dkimcli::Configuration.DkimSigner.Cli;
using Microsoft.VisualStudio.TestTools.UnitTesting;

namespace DkimSigner.Tests
{
	[TestClass]
	public class CliTests
	{
		private string root;

		[TestInitialize]
		public void CreateRoot()
		{
			root = Path.Combine(Path.GetTempPath(), "dkim-cli-" + Guid.NewGuid().ToString("N"));
			Directory.CreateDirectory(root);
		}

		[TestCleanup]
		public void DeleteRoot()
		{
			if (root != null && Directory.Exists(root))
			{
				Directory.Delete(root, true);
			}
		}

		[TestMethod]
		public void ConfigSet_WritesSettingsThatShowReadsBack()
		{
			StringWriter output = new StringWriter();
			StringWriter error = new StringWriter();

			int code = CliApp.Run(new[]
			{
				"config", "set", "--root", root,
				"--log-level", "2",
				"--algorithm", "RsaSha256",
				"--header-canonicalization", "Relaxed",
				"--body-canonicalization", "Relaxed",
				"--require-internal-sender", "true",
				"--headers", "From,Subject"
			}, output, error);

			Assert.AreEqual(0, code, error.ToString());

			output = new StringWriter();
			code = CliApp.Run(new[] { "config", "show", "--root", root }, output, error);
			Assert.AreEqual(0, code, error.ToString());
			StringAssert.Contains(output.ToString(), "Loglevel=2");
			StringAssert.Contains(output.ToString(), "RequireInternalSender=True");
			StringAssert.Contains(output.ToString(), "HeadersToSign=From,Subject");
		}

		[TestMethod]
		public void DomainSet_InvalidSelector_ReturnsError()
		{
			string key = Path.Combine(root, "keys", "example.pem");
			Directory.CreateDirectory(Path.GetDirectoryName(key));
			File.Copy(Path.Combine("TestData", "private.pem"), key);

			StringWriter error = new StringWriter();
			int code = CliApp.Run(new[]
			{
				"domain", "set", "--root", root,
				"--domain", "example.com",
				"--selector", "-bad",
				"--key", "example.pem"
			}, new StringWriter(), error);

			Assert.AreEqual(1, code);
			StringAssert.Contains(error.ToString(), "Selector");
		}

		[TestMethod]
		public void ConfigExportImport_RoundtripKeepsSettingsAndKey()
		{
			string key = Path.Combine(root, "keys", "example.com.pem");
			Directory.CreateDirectory(Path.GetDirectoryName(key));
			File.Copy(Path.Combine("TestData", "private.pem"), key);

			StringWriter error = new StringWriter();
			int code = CliApp.Run(new[]
			{
				"config", "set", "--root", root, "--log-level", "2", "--algorithm", "RsaSha256"
			}, new StringWriter(), error);
			Assert.AreEqual(0, code, error.ToString());

			code = CliApp.Run(new[]
			{
				"domain", "set", "--root", root,
				"--domain", "example.com",
				"--selector", "selector1",
				"--key", "example.com.pem"
			}, new StringWriter(), error);
			Assert.AreEqual(0, code, error.ToString());

			string zip = Path.Combine(root, "export.zip");
			StringWriter output = new StringWriter();
			code = CliApp.Run(new[] { "config", "export", "--root", root, "--out", zip }, output, error);
			Assert.AreEqual(0, code, error.ToString());
			Assert.IsTrue(File.Exists(zip));

			string imported = Path.Combine(root, "imported");
			string importedKeys = Path.Combine(imported, "keys");
			Directory.CreateDirectory(importedKeys);
			// Protect keeps explicit permissions. Without this, a non-elevated test cannot read or delete the imported keys.
			DirectorySecurity security = Directory.GetAccessControl(importedKeys);
			security.AddAccessRule(new FileSystemAccessRule(WindowsIdentity.GetCurrent().User, FileSystemRights.FullControl,
				InheritanceFlags.ContainerInherit | InheritanceFlags.ObjectInherit, PropagationFlags.None, AccessControlType.Allow));
			Directory.SetAccessControl(importedKeys, security);
			output = new StringWriter();
			code = CliApp.Run(new[]
			{
				"config", "import", "--root", imported, "--zip", zip, "--log-level", "4"
			}, output, error);
			Assert.AreEqual(0, code, error.ToString());
			StringAssert.Contains(output.ToString(), "Loglevel=4");
			Assert.IsTrue(File.Exists(Path.Combine(imported, "settings.xml")));
			Assert.IsTrue(File.Exists(Path.Combine(imported, "keys", "example.com.pem")));

			output = new StringWriter();
			code = CliApp.Run(new[] { "domain", "list", "--root", imported }, output, error);
			Assert.AreEqual(0, code, error.ToString());
			StringAssert.Contains(output.ToString(), "example.com");
			StringAssert.Contains(output.ToString(), "selector1");
		}

		[TestMethod]
		[DoNotParallelize]
		public void ConfigExport_WithoutOut_UsesDefaultFileName()
		{
			StringWriter error = new StringWriter();
			int code = CliApp.Run(new[] { "config", "set", "--root", root, "--log-level", "3" }, new StringWriter(), error);
			Assert.AreEqual(0, code, error.ToString());

			string previous = Environment.CurrentDirectory;
			string work = Path.Combine(root, "cwd");
			Directory.CreateDirectory(work);
			try
			{
				Environment.CurrentDirectory = work;
				StringWriter output = new StringWriter();
				code = CliApp.Run(new[] { "config", "export", "--root", root }, output, error);
				Assert.AreEqual(0, code, error.ToString());

				string zip = output.ToString().Trim();
				string name = Path.GetFileName(zip);
				string sam = CallerSamAccountName();
				StringAssert.StartsWith(name, "dkim-config-");
				StringAssert.EndsWith(name, "-" + Environment.MachineName + "-" + sam + ".zip");
				Assert.IsTrue(Regex.IsMatch(name, @"^dkim-config-\d{8}-\d{6}Z-" + Regex.Escape(Environment.MachineName) + "-" + Regex.Escape(sam) + @"\.zip$"), name);
				Assert.IsTrue(File.Exists(zip));
				Assert.AreEqual(work, Path.GetDirectoryName(zip));
			}
			finally
			{
				Environment.CurrentDirectory = previous;
			}
		}

		[TestMethod]
		public void PackageCleanup_WithoutZip_RemovesObsoleteLibrary()
		{
			string program = Path.Combine(root, "program");
			string package = Path.Combine(root, "package");
			Directory.CreateDirectory(program);
			Directory.CreateDirectory(package);
			File.WriteAllText(Path.Combine(program, "MimeKit.Core.dll"), "current");
			File.WriteAllText(Path.Combine(program, "OldLibrary.dll"), "obsolete");
			File.WriteAllText(Path.Combine(program, "settings.xml"), "keep");
			File.WriteAllText(Path.Combine(package, "MimeKit.Core.dll"), "current");

			StringWriter error = new StringWriter();
			int code = CliApp.Run(new[]
			{
				"package", "cleanup", "--program", program, "--package", package
			}, new StringWriter(), error);

			Assert.AreEqual(0, code, error.ToString());
			Assert.IsTrue(File.Exists(Path.Combine(program, "MimeKit.Core.dll")));
			Assert.IsFalse(File.Exists(Path.Combine(program, "OldLibrary.dll")));
			Assert.IsTrue(File.Exists(Path.Combine(program, "settings.xml")));
		}

		[TestMethod]
		public void PackageDiscard_WithoutZip_RemovesExtractedFolder()
		{
			string extracted = Path.Combine(Path.GetTempPath(), "dkim-cli-extract-" + Guid.NewGuid().ToString("N"));
			Directory.CreateDirectory(extracted);
			File.WriteAllText(Path.Combine(extracted, "DkimSigner.psd1"), "module");

			try
			{
				StringWriter error = new StringWriter();
				int code = CliApp.Run(new[] { "package", "discard", "--path", extracted }, new StringWriter(), error);

				Assert.AreEqual(0, code, error.ToString());
				Assert.IsFalse(Directory.Exists(extracted));
			}
			finally
			{
				if (Directory.Exists(extracted))
				{
					Directory.Delete(extracted, true);
				}
			}
		}

		[TestMethod]
		public void PackageVerify_WithoutZip_ReturnsUsageError()
		{
			StringWriter error = new StringWriter();
			int code = CliApp.Run(new[] { "package", "verify" }, new StringWriter(), error);

			Assert.AreEqual(2, code);
			StringAssert.Contains(error.ToString(), "Missing --zip.");
		}

		[TestMethod]
		public void KeyCheck_MissingFile_ReturnsError()
		{
			StringWriter error = new StringWriter();
			int code = CliApp.Run(new[] { "key", "check", "--root", root, "--key", "missing.pem" }, new StringWriter(), error);

			Assert.AreEqual(1, code);
			StringAssert.Contains(error.ToString(), "private key file does not exist");
		}

		[TestMethod]
		public void KeyCheck_PemPrivateKey_Succeeds()
		{
			string key = Path.Combine(root, "keys", "example.pem");
			Directory.CreateDirectory(Path.GetDirectoryName(key));
			File.Copy(Path.Combine("TestData", "private.pem"), key);

			StringWriter output = new StringWriter();
			StringWriter error = new StringWriter();
			int code = CliApp.Run(new[] { "key", "check", "--root", root, "--key", "example.pem" }, output, error);

			Assert.AreEqual(0, code, error.ToString());
			StringAssert.Contains(output.ToString(), "example.pem");
		}

		[TestMethod]
		public void KeyGenerate_WritesPemAndSuggestedRecord()
		{
			StringWriter output = new StringWriter();
			StringWriter error = new StringWriter();
			int code = CliApp.Run(new[]
			{
				"key", "generate", "--root", root, "--out", "example.com.pem", "--bits", "1024"
			}, output, error);

			Assert.AreEqual(0, code, error.ToString());
			Assert.IsTrue(File.Exists(Path.Combine(root, "keys", "example.com.pem")));
			StringAssert.Contains(output.ToString(), "v=DKIM1; k=rsa; p=");
		}

		private static string CallerSamAccountName()
		{
			string name = WindowsIdentity.GetCurrent().Name;
			int slash = name.LastIndexOf('\\');
			if (slash >= 0 && slash < name.Length - 1)
			{
				return name.Substring(slash + 1);
			}

			return name;
		}
	}
}
