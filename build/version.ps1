# Applies a git branch version such as b3.5.0.2 to the assemblies and the PowerShell module.

function Read-DkimSignerTextFile {
    param([Parameter(Mandatory = $true)][string]$Path)

    $bytes = [IO.File]::ReadAllBytes($Path)
    $bom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
    $offset = if ($bom) { 3 } else { 0 }
    [pscustomobject]@{
        Text = [Text.Encoding]::UTF8.GetString($bytes, $offset, $bytes.Length - $offset)
        Bom = $bom
    }
}

function Write-DkimSignerTextFile {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Text,
        [bool]$Bom
    )

    $encoding = New-Object System.Text.UTF8Encoding $Bom
    [IO.File]::WriteAllText($Path, $Text, $encoding)
}

function Get-DkimSignerVersionBranch {
    param(
        [Parameter(Mandatory = $true)][string]$Root,
        [string]$Branch
    )

    $candidates = @()
    if ($Branch) {
        $candidates += $Branch
    }
    else {
        try {
            $name = & git -C $Root rev-parse --abbrev-ref HEAD 2>$null
            if ($LASTEXITCODE -eq 0 -and $name) { $candidates += "$name".Trim() }
        }
        catch { }
        if ($env:GITHUB_HEAD_REF) { $candidates += $env:GITHUB_HEAD_REF }
        if ($env:GITHUB_REF_NAME) { $candidates += $env:GITHUB_REF_NAME }
    }

    foreach ($candidate in $candidates) {
        if ($candidate -match '^b\d+\.\d+\.\d+\.\d+$') { return $candidate }
    }
}

function Get-DkimSignerSourceVersion {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Pattern
    )

    $text = (Read-DkimSignerTextFile $Path).Text
    $match = [regex]::Match($text, $Pattern)
    if (-not $match.Success) { throw "No version was found in $Path" }
    return $match.Groups[1].Value
}

function Set-DkimSignerSourceVersion {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Pattern,
        [Parameter(Mandatory = $true)][string]$Version
    )

    $file = Read-DkimSignerTextFile $Path
    $updated = [regex]::Replace($file.Text, $Pattern, {
            param($found)
            $found.Groups[0].Value.Replace($found.Groups[1].Value, $Version)
        })
    if ($updated -eq $file.Text -and $file.Text -notmatch [regex]::Escape($Version)) {
        throw "Could not write version $Version to $Path"
    }
    if ($updated -ne $file.Text) {
        Write-DkimSignerTextFile -Path $Path -Text $updated -Bom $file.Bom
    }
}

function Update-DkimSignerVersionFromBranch {
    param(
        [Parameter(Mandatory = $true)][string]$Root,
        [string]$Branch
    )

    $branchName = Get-DkimSignerVersionBranch -Root $Root -Branch $Branch
    if (-not $branchName) { return }

    $branchVersionText = $branchName.Substring(1)
    $branchVersion = [version]$branchVersionText
    $files = @(
        @{
            Path = Join-Path $Root 'src\Exchange.DkimSigner\Properties\AssemblyInfo.cs'
            Pattern = '(?m)^\[assembly:\s*AssemblyVersion\("([^"]+)"\)\]'
        },
        @{
            Path = Join-Path $Root 'src\Configuration.DkimSigner.Cli\Properties\AssemblyInfo.cs'
            Pattern = '(?m)^\[assembly:\s*AssemblyVersion\("([^"]+)"\)\]'
        },
        @{
            Path = Join-Path $Root 'src\powershell\DkimSigner.psd1'
            Pattern = 'ModuleVersion\s*=\s*''([^'']+)'''
        }
    )

    $current = foreach ($file in $files) {
        $text = Get-DkimSignerSourceVersion -Path $file.Path -Pattern $file.Pattern
        [pscustomobject]@{ Path = $file.Path; Text = $text; Version = [version]$text }
    }
    $previous = ($current | Sort-Object Version -Descending | Select-Object -First 1).Version
    $differs = @($current | Where-Object { $_.Text -ne $branchVersionText }).Count -gt 0
    if (-not $differs) { return }
    if ($branchVersion -le $previous) { return }

    foreach ($file in $files) {
        Set-DkimSignerSourceVersion -Path $file.Path -Pattern $file.Pattern -Version $branchVersionText
    }
    Write-Host "Applied branch version $branchVersionText from $branchName"
}
