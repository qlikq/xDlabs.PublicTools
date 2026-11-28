#Requires -Version 7.0

BeforeAll {
    $ProjectRoot = Split-Path -Path $PSScriptRoot -Parent
    $Manifest = Get-ChildItem -Path (Join-Path $ProjectRoot 'Output') -Filter '*.psd1' -Recurse | Sort-Object FullName -Descending | Select-Object -First 1
    if ($Manifest) {
        Import-Module $Manifest.FullName -Force
    }
}

Describe 'xDlabs.PublicTools' {
    It 'Exports Register-xDVIRemotePlugin' {
        Get-Command -Name 'Register-xDVIRemotePlugin' -Module 'xDlabs.PublicTools' | Should -Not -BeNullOrEmpty
    }

    It 'Rejects non-HTTPS ManifestUrl' {
        { Register-xDVIRemotePlugin -Key 'com.test.app' -Version '0.1.0' -Label 'Test' -ManifestUrl 'http://insecure/plugin.json' } |
            Should -Throw
    }

    It 'Registers remote plugin via mocked ExtensionManager' {
        $mockExtMgr = [PSCustomObject]@{}
        $mockExtMgr | Add-Member -MemberType ScriptMethod -Name 'FindExtension' -Value { param($k) $null }
        $mockExtMgr | Add-Member -MemberType ScriptMethod -Name 'RegisterExtension' -Value { param($e) $script:capturedExt = $e }

        Mock -ModuleName 'xDlabs.PublicTools' Get-View { return $mockExtMgr }

        $res = Register-xDVIRemotePlugin -Key 'com.xdlabs.aaapermission' -Version '0.1.0' -Label 'AAAPermission' -ManifestUrl 'https://aaaperm.greg.labs:8443/vsphere-plugin/plugin.json'
        $res.status | Should -Be 'Registered'
        $res.key | Should -Be 'com.xdlabs.aaapermission'
    }

    It 'Show-xDlabsCerts outputs PEM to screen and writes to -OutFile' {
        $pem = Show-xDlabsCerts
        $pem | Should -Match '-----BEGIN CERTIFICATE-----'

        $outPath = Join-Path -Path $TestDrive -ChildPath 'chain.pem'
        $saved = Show-xDlabsCerts -OutFile $outPath
        Test-Path -Path $saved | Should -BeTrue
    }
}

Describe 'Documentation Coverage (ELI5)' {
    It 'Every exported function has Synopsis, Description, Examples, and Parameter descriptions' {
        $commands = Get-Command -Module 'xDlabs.PublicTools' -CommandType Function
        $commands.Count | Should -BeGreaterThan 0

        foreach ($cmd in $commands) {
            $help = Get-Help -Name $cmd.Name -Full
            $help.Synopsis | Should -Not -BeNullOrEmpty -Because "$($cmd.Name) must have Synopsis"
            ($help.Description | Out-String).Trim() | Should -Not -BeNullOrEmpty -Because "$($cmd.Name) must have Description"
            @($help.Examples.Example).Count | Should -BeGreaterThan 0 -Because "$($cmd.Name) must have at least one Example"

            $commonParams = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
            foreach ($p in $cmd.Parameters.Keys | Where-Object { $_ -notin $commonParams }) {
                $paramHelp = $help.Parameters.Parameter | Where-Object { $_.Name -eq $p }
                ($paramHelp.Description | Out-String).Trim() | Should -Not -BeNullOrEmpty -Because "$($cmd.Name) parameter -$p must have Description"
            }
        }
    }
}
