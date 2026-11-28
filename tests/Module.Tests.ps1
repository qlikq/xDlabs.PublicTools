#Requires -Version 7.0

BeforeAll {
    $ProjectRoot = Split-Path -Path $PSScriptRoot -Parent
    $Manifest = Get-ChildItem -Path (Join-Path $ProjectRoot 'Output') -Filter '*.psd1' -Recurse | Select-Object -First 1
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
        $mockExtMgr | Add-Member -MemberType ScriptMethod -Name 'RegisterExtension' -Value { param($e) $script:capturedExt = $e }

        Mock -ModuleName 'xDlabs.PublicTools' Get-View { return $mockExtMgr }

        $res = Register-xDVIRemotePlugin -Key 'com.xdlabs.aaapermission' -Version '0.1.0' -Label 'AAAPermission' -ManifestUrl 'https://aaaperm.greg.labs:8443/vsphere-plugin/plugin.json'
        $res.status | Should -Be 'Registered'
        $res.key | Should -Be 'com.xdlabs.aaapermission'
    }
}
