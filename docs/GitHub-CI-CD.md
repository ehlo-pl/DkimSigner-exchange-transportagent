# GitHub CI/CD

GitHub Actions builds, tests, and packages this repository. The workflow files are in [`.github/workflows/`](../.github/workflows/). Dependabot updates are in [`.github/dependabot.yml`](../.github/dependabot.yml). Local builds and the human release steps are in [Contributing](Contributing.md).

## CI

[`.github/workflows/ci.yml`](../.github/workflows/ci.yml) runs when:

* a commit is pushed to `main`
* a pull request is opened or updated
* someone starts **CI** from the Actions tab

Each run uses `windows-latest` and builds Debug and Release in parallel. For each configuration it checks out the commit, sets up MSBuild, restores NuGet packages, and runs `src/build/build.ps1`. NuGet packages are cached from the project files. MSTest and Pester results are uploaded even when a test fails. A Release build also uploads `DkimSigner-Exchange-<version>.zip` as a workflow artifact, using that zip file name.

A newer CI run for the same branch or pull request cancels the previous one. CI can read the repository. A GitHub release is created by the Release workflow.

Use the CI zip to test a branch or pull request. The public install package is the zip attached to a published GitHub release.

GitHub also runs CodeQL code scanning on pushes to `main` and on pull requests.

## Release

[`.github/workflows/release.yml`](../.github/workflows/release.yml) starts when:

* a `v*` tag is pushed
* a maintainer starts **Release** from the Actions tab, on a branch or commit

The build job uses `windows-latest` and restores packages during the build. It runs `src/build/build.ps1` in Release, then checks that the release tag matches the built package. On a tag push, the tag is the tag name. On a manual run, the tag is the optional input, or `v` plus the built version when that input is empty. The tag must look like `v3.5.0.11`, and the package must be `DkimSigner-Exchange-3.5.0.11.zip`. The job then uploads the zip and `SHA256SUMS.txt`.

The draft job runs on Ubuntu after the build succeeds. It downloads those files, checks `SHA256SUMS.txt`, and attests where the zip was built. Anyone can later check that attestation with:

`gh attestation verify DkimSigner-Exchange-<version>.zip --repo ehlo-pl/DkimSigner-exchange-transportagent`

Only the draft job can write to the repository, and it uses GitHub CLI and the downloaded artifacts. It creates a **draft** pre-release titled with the tag, with generated notes, the zip, and `SHA256SUMS.txt`. The draft stays unpublished until a person checks it and publishes it.

A tag push requires the tag to exist already. A manual run creates the tag at the commit that was built when the tag is missing. If a draft for that tag already exists, the workflow replaces the zip and sums file. If that release is already published, the workflow stops.

From a local branch, `.\src\build\enforce-gh-release.ps1 <version>` checks the branch, runs `src\build\build.ps1`, and uses GitHub CLI to make sure that release has the zip and `SHA256SUMS.txt`. When the release is still a draft, the script prints the check and publish commands.

Release runs do not cancel each other. One release finishes before the next one starts.

## After the draft

Publishing stays manual. Check the draft, write the release notes, and publish it as a pre-release. Test that package on an Exchange server, for example with the [standalone Edge Transport scenario](internal/Integration-Test-Edge.md). After that test, remove the pre-release flag.

## Dependabot

Once a month Dependabot opens pull requests for GitHub Actions versions and for NuGet packages in the agent, the configuration library, and the tests. Those pull requests go through CI like any other change.
