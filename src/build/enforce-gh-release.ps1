<#
.SYNOPSIS
    Builds locally, then makes sure the GitHub release for a version has the zip and SHA256SUMS.txt.

.DESCRIPTION
    Version is required, for example 3.5.0.11 or v3.5.0.11.
    The script first checks that the repository is on a local branch, then runs src\build\build.ps1.
    After a successful local package, it uses GitHub CLI to push the matching v* tag when needed,
    waits for the Release workflow, and fails unless the release contains
    DkimSigner-Exchange-<version>.zip and SHA256SUMS.txt.

    Publishing the draft stays a separate step unless -Publish is set.
    At each stop the script prints the exact gh commands for the next step.

.EXAMPLE
    .\src\build\enforce-gh-release.ps1 3.5.0.11
    .\src\build\enforce-gh-release.ps1 -Version 3.5.0.11 -Publish
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Version,
    [switch]$Publish
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$Version = $Version.Trim() -replace '^v', ''
if ($Version -notmatch '^\d+\.\d+\.\d+(\.\d+)?$') {
    throw "Version must look like 3.5.0.11, got '$Version'."
}
$tag = "v$Version"
$zipName = "DkimSigner-Exchange-$Version.zip"
$branchName = "b$Version"

function Invoke-DkimSignerGit {
    param([Parameter(Mandatory = $true)][string[]]$GitArgs)

    $output = & git -C $root @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "git $($GitArgs -join ' ') failed (exit code $LASTEXITCODE)."
    }
    return $output
}

function Invoke-DkimSignerGh {
    param([Parameter(Mandatory = $true)][string[]]$GhArgs)

    $output = & gh @GhArgs
    if ($LASTEXITCODE -ne 0) {
        throw "gh $($GhArgs -join ' ') failed (exit code $LASTEXITCODE)."
    }
    return $output
}

function ConvertFrom-DkimSignerGhJson {
    param([Parameter(Mandatory = $true)]$GhOutput)

    $text = ($GhOutput | Out-String).Trim()
    if (-not $text) { return $null }
    return $text | ConvertFrom-Json
}

function Get-DkimSignerSourceVersion {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Pattern
    )

    $text = [IO.File]::ReadAllText($Path)
    $match = [regex]::Match($text, $Pattern)
    if (-not $match.Success) { throw "No version was found in $Path" }
    return $match.Groups[1].Value
}

function Write-DkimSignerReleaseReminder {
    param(
        [Parameter(Mandatory = $true)][string]$Title,
        [Parameter(Mandatory = $true)][string[]]$Lines
    )

    Write-Host ''
    Write-Host $Title
    foreach ($line in $Lines) {
        Write-Host "  $line"
    }
}

function Get-DkimSignerReleaseRun {
    param(
        [Parameter(Mandatory = $true)][string]$Repo,
        [Parameter(Mandatory = $true)][string]$Tag
    )

    $runs = @(ConvertFrom-DkimSignerGhJson (Invoke-DkimSignerGh @(
                'run', 'list',
                '--repo', $Repo,
                '--workflow', 'Release',
                '--limit', '10',
                '--json', 'databaseId,status,conclusion,headBranch,displayTitle,event'
            )))
    return $runs | Where-Object { $_.headBranch -eq $Tag -or $_.displayTitle -like "*$Tag*" } | Select-Object -First 1
}

# Assure a local branch before any build.
$branch = "$(Invoke-DkimSignerGit @('rev-parse', '--abbrev-ref', 'HEAD'))".Trim()
if (-not $branch -or $branch -eq 'HEAD') {
    throw 'Check out a local branch before building a release. Detached HEAD is not allowed.'
}
$localBranch = Invoke-DkimSignerGit @('branch', '--list', $branch)
if (-not $localBranch) {
    throw "Local branch '$branch' was not found."
}
$versionBranch = Invoke-DkimSignerGit @('branch', '--list', $branchName)
if ($versionBranch -and $branch -ne $branchName -and $branch -ne 'main') {
    throw "Release $Version must run from local branch '$branchName' or 'main'. Current branch is '$branch'."
}
Write-Host "Local branch: $branch"

$dirty = Invoke-DkimSignerGit @('status', '--porcelain')
if ($dirty) {
    throw 'Working tree is not clean. Commit or stash changes before enforcing a release.'
}

$sourceVersions = @(
    Get-DkimSignerSourceVersion -Path (Join-Path $root 'src\Exchange.DkimSigner\Properties\AssemblyInfo.cs') -Pattern '(?m)^\[assembly:\s*AssemblyVersion\("([^"]+)"\)\]'
    Get-DkimSignerSourceVersion -Path (Join-Path $root 'src\Configuration.DkimSigner.Cli\Properties\AssemblyInfo.cs') -Pattern '(?m)^\[assembly:\s*AssemblyVersion\("([^"]+)"\)\]'
    Get-DkimSignerSourceVersion -Path (Join-Path $root 'src\powershell\DkimSigner.psd1') -Pattern 'ModuleVersion\s*=\s*''([^'']+)'''
)
if ($branch -ne $branchName) {
    $mismatch = @($sourceVersions | Where-Object { $_ -ne $Version })
    if ($mismatch) {
        throw "Source version is $($sourceVersions -join ', '), expected $Version."
    }
}

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw 'GitHub CLI (gh) was not found. Install it and run gh auth login.'
}
& gh auth status | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw 'GitHub CLI is not logged in. Run gh auth login.'
}
$repo = "$(Invoke-DkimSignerGh @('repo', 'view', '--json', 'nameWithOwner', '--jq', '.nameWithOwner'))".Trim()
if (-not $repo) { throw 'Could not read the GitHub repository name.' }
Write-Host "GitHub repository: $repo"
Write-DkimSignerReleaseReminder -Title 'This run will:' -Lines @(
    "1. Build and test locally with src\build\build.ps1",
    "2. Push tag $tag if it is not on GitHub yet",
    "3. Wait until the Release workflow attaches $zipName and SHA256SUMS.txt",
    "4. Stop at the draft, unless -Publish is set"
)

Write-Host "Building Release package for $Version"
& (Join-Path $PSScriptRoot 'build.ps1') -Configuration Release -OutputPath (Join-Path $root 'dist')
if ($LASTEXITCODE -ne 0) { throw "build.ps1 failed (exit code $LASTEXITCODE)." }

$zipPath = Join-Path $root "dist\$zipName"
$sumsPath = Join-Path $root 'dist\SHA256SUMS.txt'
if (-not (Test-Path -LiteralPath $zipPath)) {
    $built = @(Get-ChildItem (Join-Path $root 'dist') -Filter 'DkimSigner-Exchange-*.zip' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
    throw "Local package $zipName was not built. Found: $($built -join ', ')"
}
if (-not (Test-Path -LiteralPath $sumsPath)) {
    throw 'dist\SHA256SUMS.txt was not built.'
}

$head = "$(Invoke-DkimSignerGit @('rev-parse', 'HEAD'))".Trim()
$remoteTag = & git -C $root ls-remote --tags origin "refs/tags/$tag"
if ($LASTEXITCODE -ne 0) { throw "Could not read remote tag $tag." }

$startedByTagPush = $false
if (-not $remoteTag) {
    $localTag = Invoke-DkimSignerGit @('tag', '--list', $tag)
    if (-not $localTag) {
        Write-Host "Creating annotated tag $tag at $head"
        Invoke-DkimSignerGit @('tag', '-a', $tag, '-m', "Release $Version") | Out-Null
    }
    else {
        $tagged = "$(Invoke-DkimSignerGit @('rev-list', '-n', '1', $tag))".Trim()
        if ($tagged -ne $head) {
            throw "Local tag $tag points at $tagged, not at current commit $head."
        }
    }
    Write-Host "Pushing tag $tag"
    Invoke-DkimSignerGit @('push', 'origin', $tag) | Out-Null
    $startedByTagPush = $true
}
else {
    Write-Host "Remote tag $tag already exists"
}

$run = $null
for ($attempt = 1; $attempt -le 12; $attempt++) {
    $run = Get-DkimSignerReleaseRun -Repo $repo -Tag $tag
    if ($run -and ($run.status -ne 'completed' -or $run.conclusion -eq 'success' -or $startedByTagPush)) {
        break
    }
    if ($attempt -eq 12) { break }
    Start-Sleep -Seconds 5
}

if (-not $run -or ($run.status -eq 'completed' -and $run.conclusion -ne 'success')) {
    Write-Host "Starting Release workflow for $tag"
    Invoke-DkimSignerGh @('workflow', 'run', 'Release', '--repo', $repo, '--ref', $branch, '-f', "tag=$tag") | Out-Null
    $run = $null
    for ($attempt = 1; $attempt -le 12; $attempt++) {
        Start-Sleep -Seconds 5
        $run = Get-DkimSignerReleaseRun -Repo $repo -Tag $tag
        if ($run -and $run.status -ne 'completed') { break }
        if ($run -and $run.conclusion -eq 'success') { break }
    }
}
if (-not $run) {
    throw "Release workflow for $tag was not found."
}

Write-DkimSignerReleaseReminder -Title 'Watch the Release workflow with:' -Lines @(
    "gh run watch $($run.databaseId) --repo $repo --exit-status",
    "gh run view $($run.databaseId) --repo $repo"
)
Write-Host "Watching Release run $($run.databaseId)"
Invoke-DkimSignerGh @('run', 'watch', "$($run.databaseId)", '--repo', $repo, '--exit-status') | Out-Null

$release = ConvertFrom-DkimSignerGhJson (& gh release view $tag --repo $repo --json isDraft,isPrerelease,assets)
if ($LASTEXITCODE -ne 0 -or -not $release) {
    throw "GitHub release $tag was not found after the Release workflow."
}
$assetNames = @($release.assets | ForEach-Object { $_.name })
if ($assetNames -notcontains $zipName -or $assetNames -notcontains 'SHA256SUMS.txt') {
    throw "Release $tag is missing binaries. Assets: $($assetNames -join ', ')"
}

Write-Host "Release $tag has $zipName and SHA256SUMS.txt"

$viewCommand = "gh release view $tag --repo $repo"
$publishCommand = "gh release edit $tag --repo $repo --draft=false --prerelease"
$stableCommand = "gh release edit $tag --repo $repo --prerelease=false"

if ($Publish) {
    if ($release.isDraft) {
        Write-Host "Publishing $tag as a pre-release"
        Invoke-DkimSignerGh @('release', 'edit', $tag, '--repo', $repo, '--draft=false', '--prerelease') | Out-Null
        Write-DkimSignerReleaseReminder -Title "Published $tag as a pre-release. Next commands:" -Lines @(
            "Check the public release:",
            $viewCommand,
            "After the Edge Transport test, mark it as a normal release:",
            $stableCommand
        )
    }
    else {
        Write-Host "Release $tag is already published"
        Write-DkimSignerReleaseReminder -Title 'Next commands:' -Lines @(
            $viewCommand,
            "After the Edge Transport test, if it is still a pre-release:",
            $stableCommand
        )
    }
}
elseif ($release.isDraft) {
    Write-DkimSignerReleaseReminder -Title "Release $tag is still a draft. Nobody can download it yet." -Lines @(
        "1. Check the draft and confirm both files are there:",
        $viewCommand,
        "2. Publish it as a pre-release with this exact command:",
        $publishCommand,
        "3. Check again; draft should be false:",
        $viewCommand,
        "4. After the Edge Transport test, mark it as a normal release:",
        $stableCommand
    )
}
else {
    Write-DkimSignerReleaseReminder -Title "Release $tag is already published. Next commands:" -Lines @(
        $viewCommand,
        "After the Edge Transport test, if it is still a pre-release:",
        $stableCommand
    )
}
