First of all, thank you for contributing!

This document contains guidelines and helpful information for contributing to the dkim-exchange project.

AI tools may be used. A person still has to review the change and show that it was tested. See the [Code of Conduct](../.github/CODE_OF_CONDUCT.md).

The 18 December 2026 prior version whole-application review is in [docs/code-review](code-review/README.md). Internal operating notes, including the domain lifecycle runbook, are in [docs/internal](internal/Domain-Lifecycle.md). I will ask both LLM with some harnesses and my folks for other review after some stabilize. 

#### Table Of Contents

  * [Notes for developers](#nodes-for-developers)
  * [How to include support for newer Exchange Versions](#how-to-include-support-for-newer-exchange-versions)
  * [Compiling](#compiling)
  * [GitHub CI/CD](GitHub-CI-CD.md)
  * [Creating Releases](#creating-releases)
  * [Debugging](#debugging)


## Notes for developers

### How to include support for newer Exchange Versions

If you want to help us supporting new Exchange Versions, please follow the steps below.

For each Exchange version we need the following files within the Lib directory:

>Microsoft.Exchange.Data.Common.dll  
>Microsoft.Exchange.Data.Common.xml  
>Microsoft.Exchange.Data.Transport.dll  
>Microsoft.Exchange.Data.Transport.xml  

These can be found at C:\Program Files\Microsoft\Exchange Server\VXX\Public (where XX is the version number on your system). Alternatively, if you have the Exchange ISO, these files can be found in the \Setup\ServerRoles\Common directory of the image.

>If using the ISO method, be sure to match the filenames correctly as there are many similarly named (_but incorrect_) files in the ISO which will break the build process.

1. Create a fork of our project from your GitHub account
2. Create a new branch for your changes (e.g. EX2019CU4)
3. Add the above mentioned files (.dll and .xml) to your fork. Create a new directory for the corresponding Exchange version in the [Lib](https://github.com/Pro/dkim-exchange/tree/master/Lib) directory.
4. If you are not familiar with Visual Studio or coding in C# please stop here and just create a new pull request. Otherwise continue with the following steps.
5. Now you need to change each of the following files to include the new .dll.
    1. DkimSigner.sln  
        1. Locate the `GlobalSection(SolutionConfigurationPlatforms)` section (around line 11)  

            Locate the previous version to the one you are creating e.g. for Exchange Server 2019 CU3:  

            >`Ex2019 CU3|Any CPU = Ex2019 CU3|Any CPU`. 

            Insert a new line below (copy/paste the previous line and update the version/CU accordingly) e.g. for Exchange Server 2019 CU4:  

            `Ex2019 CU4|Any CPU = Ex2019 CU4|Any CPU`  
        3. Locate the `GlobalSection(ProjectConfigurationPlatforms)` section (around line 71)

            Locate the previous version to the one you are creating in in GUID `{3AF0EAB4-6135-4908-A659-5E3C974E4718}` (there are two lines required) e.g. for Exchange 2019 CU3:

            >`{3AF0EAB4-6135-4908-A659-5E3C974E4718}.Ex2019 CU3|Any CPU.ActiveCfg = Ex2019 CU3|Any CPU`  
            >`{3AF0EAB4-6135-4908-A659-5E3C974E4718}.Ex2019 CU3|Any CPU.Build.0 = Ex2019 CU3|Any CPU`

            Insert two new lines below (copy/paste the previous lines and update the versions/CUs accordingly) e.g. for Exchange 2019 CU4:

            >`{3AF0EAB4-6135-4908-A659-5E3C974E4718}.Ex2019 CU4|Any CPU.ActiveCfg = Ex2019 CU4|Any CPU`  
            >`{3AF0EAB4-6135-4908-A659-5E3C974E4718}.Ex2019 CU4|Any CPU.Build.0 = Ex2019 CU4|Any CPU`

            Locate the previous version to the one you are creating in in GUID `{8AA10740-EC1C-43D9-9BB2-9DF3F82A214F}` (there is just one line this time) e.g. for Exchange 2019 CU3:

            >`{8AA10740-EC1C-43D9-9BB2-9DF3F82A214F}.Ex2019 CU3|Any CPU.ActiveCfg = Release|Any CPU`  

            Insert a new line below (copy/paste the previous line and update the versions/CUs accordingly) e.g. for Exchange 2019 CU4:

            >`{8AA10740-EC1C-43D9-9BB2-9DF3F82A214F}.Ex2019 CU4|Any CPU.ActiveCfg = Release|Any CPU` 

            Save and close `DkimSigner.sln`

    2. src/Configuration.DkimSigner.Cli/Constants.cs  
        1. Locate the latest CU prior to the version of Exchange you are adding e.g. if you are adding Exchange 2019 CU4 and Exchange 2019 CU3 is already supported, then locate:  

            >`{"15.2.464.5", "Exchange 2019 CU3"},`  
        2. Insert a new line below (copy/paste the previous line and update the versions/CUs accordingly) e.g. for Exchange 2019 CU4:

            >`{"15.2.529.5", "Exchange 2019 CU4"}`  

            >NOTE: Take care if the value you added is the last in the list, it should NOT have a comma (as per the CU4 example above). If your entry is before the last entry, it SHOULD have a comma (as per the CU3 example above).

        3. Save and close `src/Configuration.DkimSigner.Cli/Constants.cs`

    3. src/Exchange.DkimSigner/Exchange.DkimSigner.csproj  
        1. Locate the `TargetFrameworkVersion` section  

            Locate the latest CU prior to the version of Exchange you are adding e.g. if you are adding Exchange 2019 CU4 and Exchange 2019 CU3 is already supported, then locate:  

            >`<TargetFrameworkVersion Condition="'$(Configuration)|$(Platform)' == 'Ex2019 CU3|AnyCPU'">v4.7.2</TargetFrameworkVersion>`  

            Insert a new line below (copy/paste the previous line and update the versions/CUs accordingly) e.g. for Exchange 2019 CU4:

            >`<TargetFrameworkVersion Condition="'$(Configuration)|$(Platform)' == 'Ex2019 CU4|AnyCPU'">v4.7.2</TargetFrameworkVersion>` 

            >NOTE: Ensure the correct .NET framework version is set.  

        1. Locate the `PropertyGroup ` section  

            Locate the latest CU prior to the version of Exchange you are adding e.g. if you are adding Exchange 2019 CU4 and Exchange 2019 CU3 is already supported, then locate:  

            >`<PropertyGroup Condition="'$(Configuration)|$(Platform)' == 'Ex2019 CU3|AnyCPU'">
    <OutputPath>bin\Exchange 2019 CU3\</OutputPath>
    <DefineConstants>TRACE;EX_2019_CU3</DefineConstants>
    <Optimize>true</Optimize>
    <DebugType>pdbonly</DebugType>
    <PlatformTarget>AnyCPU</PlatformTarget>
    <ErrorReport>prompt</ErrorReport>
    <CodeAnalysisRuleSet>MinimumRecommendedRules.ruleset</CodeAnalysisRuleSet>
  </PropertyGroup>` 

            Insert a new line below (copy/paste the previous lines and update the versions/CUs accordingly) e.g. for Exchange 2019 CU4:

            >`<PropertyGroup Condition="'$(Configuration)|$(Platform)' == 'Ex2019 CU4|AnyCPU'">
    <OutputPath>bin\Exchange 2019 CU4\</OutputPath>
    <DefineConstants>TRACE;EX_2019_CU4</DefineConstants>
    <Optimize>true</Optimize>
    <DebugType>pdbonly</DebugType>
    <PlatformTarget>AnyCPU</PlatformTarget>
    <ErrorReport>prompt</ErrorReport>
    <CodeAnalysisRuleSet>MinimumRecommendedRules.ruleset</CodeAnalysisRuleSet>
  </PropertyGroup>` 

        1. Locate the `ItemGroup` section  

            Locate the latest CU prior to the version of Exchange you are adding e.g. if you are adding Exchange 2019 CU4 and Exchange 2019 CU3 is already supported, then locate:  

            >`<Reference Include="Microsoft.Exchange.Data.Common" Condition="'$(Configuration)'=='Ex2019 CU3'">
      <HintPath>..\..\Lib\Exchange 2019 CU3\Microsoft.Exchange.Data.Common.dll</HintPath>
    </Reference>`
    `<Reference Include="Microsoft.Exchange.Data.Transport" Condition="'$(Configuration)'=='Ex2019 CU3'">
      <HintPath>..\..\Lib\Exchange 2019 CU3\Microsoft.Exchange.Data.Transport.dll</HintPath>
    </Reference>`  

            Insert a new line below (copy/paste the previous lines and update the versions/CUs accordingly) e.g. for Exchange 2019 CU4:

            >`<Reference Include="Microsoft.Exchange.Data.Common" Condition="'$(Configuration)'=='Ex2019 CU4'">
      <HintPath>..\..\Lib\Exchange 2019 CU4\Microsoft.Exchange.Data.Common.dll</HintPath>
    </Reference>`
    `<Reference Include="Microsoft.Exchange.Data.Transport" Condition="'$(Configuration)'=='Ex2019 CU4'">
      <HintPath>..\..\Lib\Exchange 2019 CU4\Microsoft.Exchange.Data.Transport.dll</HintPath>
    </Reference>`   

        2. Save and close `src/Exchange.DkimSigner/Exchange.DkimSigner.csproj` 

    4. coverity.proj  

        1. Locate the previous version to the one you are creating e.g. for Exchange Server 2019 CU3:  

            `<MSBuild Projects="DkimSigner.sln" Properties="Configuration=Ex2019 CU3;Platform=Any CPU" />`  

        2. Insert a new line below (copy/paste the previous line and update the version/CU accordingly) e.g. for Exchange Server 2019 CU4:  

            `<MSBuild Projects="DkimSigner.sln" Properties="Configuration=Ex2019 CU4;Platform=Any CPU" />`  

        3. Save and close coverity.proj  

    5. install.ps1  

        1. Add the Exchange Server version/CU/build number to the changelog at the start of the file  e.g. for Exchange Server 2019 CU4: 

            `# Exchange 2019 CU4 (15.2.529.5)` 

        2. Locate the previous version to the one you are creating e.g. for Exchange Server 2019 CU3:  

            `} elseif (($exchserver.admindisplayversion).major -eq 15 -and ($exchserver.admindisplayversion).minor -eq 2 -and ($exchserver.admindisplayversion).build -eq 464) {
	$EXVER="Exchange 2019 CU3"`  

        3. Insert a new line below (copy/paste the previous line and update the version/CU and build numbers accordingly) e.g. for Exchange Server 2019 CU4:  

            `} elseif (($exchserver.admindisplayversion).major -eq 15 -and ($exchserver.admindisplayversion).minor -eq 2 -and ($exchserver.admindisplayversion).build -eq 529) {
	$EXVER="Exchange 2019 CU4"`

       >NOTE: Refer to [this](https://docs.microsoft.com/en-us/exchange/new-features/build-numbers-and-release-dates?view=exchserver-2019) Microsoft article for Exchange Server versions and build numbers. The "Major", "Minor" and "Build" attributes must be updated for each version of Exchange or the installer will fail.  
       >
       >**Example**:
       >
       >Exchange Server 2019 CU4 has build number 15.2.529.5 which would translate to the following in the installer script:  
       >  
       >Major version: 15  
       >Minor version: 2  
       >Build version: 529  
       >  
       >The final value (in this case "5") is not used.

        3. Save and close install.ps1      

>Refer to this commit for a working example: [f83924a](https://github.com/Pro/dkim-exchange/commit/f83924a3b9fef6c0dfd1b85526f6182207bac55b).   

6. Update the `Assembly Information` for each of the two projects (`Configuration.DkimSigner.Cli` and `Exchange.DkimSigner`)
    1. Right click on the `Configuration.DkimSigner.Cli` project in Solution Explorer
    2. Click on `Properties`
    3. Click on `Assembly Information...`
    4. Update the build numbers (`Assembly Version` and `File Version`) to match the build number you are creating (check the [Releases](https://github.com/Pro/dkim-exchange/releases) section to ensure you submit a release in line with the current version)
    5. (Optional) Update the copyright year
7. Make sure that everything [compiles](#compiling)
8. Commit/push the changes to your local repository
9. Create a pull request


### Compiling

There are two projects in the Visual Studio Solution:

To compile the `Configuration.DKIMSigner` executable just go to `Project` menu and then `Build Solution`.

To compile the .dll's for the Exchange Agent, go to `Project` menu and then select `Batch Build`. Make sure all the configurations are selected, then press `Build`. This will automatically link the agent DLLs with the correct version of the Exchange libraries.

The same build also runs from PowerShell with `.\src\build\build.ps1`. GitHub Actions uses that script as well. See [GitHub CI/CD](GitHub-CI-CD.md).

### Creating Releases

Releases are built by GitHub Actions (`.github/workflows/release.yml`), not on your own computer. [GitHub CI/CD](GitHub-CI-CD.md) describes what that workflow does.

To enforce a release from a local branch, run `.\src\build\enforce-gh-release.ps1 3.5.0.11`. The script checks that you are on a local branch, runs `.\src\build\build.ps1`, then uses GitHub CLI to make sure that release has `DkimSigner-Exchange-3.5.0.11.zip` and `SHA256SUMS.txt`. When it stops at a draft, it prints the exact `gh release view` and `gh release edit` commands for the next step.

1. Set the new version in both `AssemblyInfo.cs` files and in `DkimSigner.psd1`, then merge that into `main`.
2. Start the release in one of these ways:
   - Tag that commit and push the tag: `git tag -a v3.5.0.11 -m "Release 3.5.0.11"` and `git push origin v3.5.0.11`.
   - Or open **Actions → Release → Run workflow**, choose the branch or commit, and leave the tag empty to use `v` plus the built version. You can also type an existing or new `v*` tag that matches that version.
3. The workflow builds and tests the selected commit, checks that the tag matches the version, and creates a **draft** pre-release with the package and `SHA256SUMS.txt`. A manual run creates the tag at that commit when the tag does not exist yet.
4. Check the draft, write the release notes and publish it as a pre-release.
5. Test it on an Exchange server, for example with the [scenario for a standalone Edge Transport server](Integration-Test-Edge.md). After that, remove the pre-release flag. The configuration tool then offers it as an update.

A published release is left unchanged. Convert it back to a draft before running the workflow again for the same tag.

Install from a file named `DkimSigner-Exchange-<version>.zip`. Do not rename the release package.

Configuration tools up to version 3.5.1 install from the source code of the tag and need the compiled files in it. They can't update to releases made this way. Users of those versions have to download the new package once.

To check where a package was built, use the GitHub CLI: `gh attestation verify DkimSigner-Exchange-<version>.zip --repo ehlo-pl/DkimSigner-exchange-transportagent`

### Debugging
If you want to debug the .dll on your Exchange Server, you need to install [Visual Studio Remote Debugging](http://msdn.microsoft.com/en-us/library/vstudio/bt727f1t.aspx) on the Server.

1. After the Remote Debugging Tools are installed on the Server, open Visual Studio
2. Compile the .dll with Debug information
3. Copy the recompiled .dll to the server
4. In Visual Studio select Debug->Attach to Process
5. Under 'Qualifier' input the server IP or Host Name
6. Select "Show processes from all users"
7. Select the process `EdgeTransport.exe` and then press 'Attach'
8. When reached, the process should stop at the breakpoint
