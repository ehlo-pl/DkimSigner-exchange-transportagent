# Pester 5 tests for applying a b<major>.<minor>.<build>.<revision> branch version.

BeforeAll {
    $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
    . (Join-Path $repoRoot 'src\build\version.ps1')

    function script:New-DkimSignerVersionFixture {
        param([string]$Version)

        $root = Join-Path $env:TEMP ('dkim-version-' + [guid]::NewGuid().ToString('N'))
        $agent = Join-Path $root 'src\Exchange.DkimSigner\Properties'
        $cli = Join-Path $root 'src\Configuration.DkimSigner.Cli\Properties'
        $module = Join-Path $root 'src\powershell'
        New-Item -ItemType Directory -Force -Path $agent, $cli, $module | Out-Null
        $assemblyInfo = "// [assembly: AssemblyVersion(`"1.0.*`")]`r`n[assembly: AssemblyVersion(`"$Version`")]`r`n"
        Set-Content -LiteralPath (Join-Path $agent 'AssemblyInfo.cs') -Value $assemblyInfo -Encoding ASCII
        Set-Content -LiteralPath (Join-Path $cli 'AssemblyInfo.cs') -Value $assemblyInfo -Encoding ASCII
        Set-Content -LiteralPath (Join-Path $module 'DkimSigner.psd1') -Value "@{ ModuleVersion = '$Version' }" -Encoding ASCII
        return $root
    }

    function script:Get-DkimSignerFixtureVersion {
        param([string]$Root)

        $agent = Get-DkimSignerSourceVersion -Path (Join-Path $Root 'src\Exchange.DkimSigner\Properties\AssemblyInfo.cs') -Pattern '(?m)^\[assembly:\s*AssemblyVersion\("([^"]+)"\)\]'
        $cli = Get-DkimSignerSourceVersion -Path (Join-Path $Root 'src\Configuration.DkimSigner.Cli\Properties\AssemblyInfo.cs') -Pattern '(?m)^\[assembly:\s*AssemblyVersion\("([^"]+)"\)\]'
        $module = Get-DkimSignerSourceVersion -Path (Join-Path $Root 'src\powershell\DkimSigner.psd1') -Pattern 'ModuleVersion\s*=\s*''([^'']+)'''
        [pscustomobject]@{ Agent = $agent; Cli = $cli; Module = $module }
    }
}

Describe 'Branch version apply' {
    BeforeEach {
        $script:Root = New-DkimSignerVersionFixture -Version '3.5.0.2'
    }

    AfterEach {
        if ($script:Root -and (Test-Path -LiteralPath $script:Root)) {
            Remove-Item -LiteralPath $script:Root -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    It 'writes a newer branch version without the b prefix' {
        Update-DkimSignerVersionFromBranch -Root $script:Root -Branch 'b3.5.0.3'
        $version = Get-DkimSignerFixtureVersion $script:Root
        $version.Agent | Should -Be '3.5.0.3'
        $version.Cli | Should -Be '3.5.0.3'
        $version.Module | Should -Be '3.5.0.3'
    }

    It 'leaves versions unchanged when the branch version is not newer' {
        Update-DkimSignerVersionFromBranch -Root $script:Root -Branch 'b3.5.0.1'
        $version = Get-DkimSignerFixtureVersion $script:Root
        $version.Agent | Should -Be '3.5.0.2'
        $version.Cli | Should -Be '3.5.0.2'
        $version.Module | Should -Be '3.5.0.2'
    }

    It 'leaves versions unchanged when the branch name does not match the schema' {
        Update-DkimSignerVersionFromBranch -Root $script:Root -Branch 'main'
        $version = Get-DkimSignerFixtureVersion $script:Root
        $version.Agent | Should -Be '3.5.0.2'
        $version.Module | Should -Be '3.5.0.2'
    }

    It 'leaves versions unchanged when they already match the branch' {
        Update-DkimSignerVersionFromBranch -Root $script:Root -Branch 'b3.5.0.2'
        $version = Get-DkimSignerFixtureVersion $script:Root
        $version.Agent | Should -Be '3.5.0.2'
        $version.Cli | Should -Be '3.5.0.2'
        $version.Module | Should -Be '3.5.0.2'
    }
}
