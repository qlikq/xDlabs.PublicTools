function Register-xDVIRemotePlugin {
    <#
    .SYNOPSIS
        Rejestruje wtyczke (Remote Plugin) w vCenter, zeby pojawila sie w menu vSphere Client.

    .DESCRIPTION
        Wyobraz sobie, ze masz wlasna aplikacje webowa (np. AAAPermission) i chcesz, zeby
        vCenter wiedzial o niej i pokazywal ja w swoim menu. Ta funkcja wysyla do vCenter
        wizytowke aplikacji (nazwe, wersje i adres HTTPS do pliku plugin.json) przez
        ExtensionManager.

    .PARAMETER Key
        Unikalny identyfikator wtyczki (np. 'com.xdlabs.aaapermission').

    .PARAMETER Version
        Wersja wtyczki (np. '0.1.0').

    .PARAMETER Label
        Krotka nazwa wyswietlana uzytkownikowi w vSphere Client (np. 'AAAPermission').

    .PARAMETER Summary
        Krotki opis, co robi wtyczka. Domyslnie taki sam jak Label.

    .PARAMETER ManifestUrl
        Pelny adres HTTPS do pliku plugin.json (np. 'https://aaaperm.greg.labs:8443/vsphere-plugin/plugin.json').

    .PARAMETER Server
        Opcjonalny adres vCenter (np. 'vc005.greg.labs'). Jesli podany, funkcja najpierw polaczy sie przez Connect-VIServer.

    .PARAMETER Company
        Nazwa firmy / vendora wymagana przez vCenter ExtensionServerInfo (domyslnie 'xDlabs Grzegorz Kulikowski').

    .PARAMETER AdminEmail
        Adres e-mail administratora wymagany przez vCenter ExtensionServerInfo (domyslnie 'admin@xdlabs.io').

    .EXAMPLE
        Register-xDVIRemotePlugin -Key 'com.xdlabs.aaapermission' -Version '0.1.0' -Label 'AAAPermission' -ManifestUrl 'https://aaaperm.greg.labs:8443/vsphere-plugin/plugin.json'

        Rejestruje wtyczke AAAPermission na aktualnie polaczonym serwerze vCenter.

    .EXAMPLE
        Register-xDVIRemotePlugin -Server 'vc005.greg.labs' -Key 'com.xdlabs.aaapermission' -Version '0.1.0' -Label 'AAAPermission' -ManifestUrl 'https://aaaperm.greg.labs:8443/vsphere-plugin/plugin.json'

        Laczy sie z vc005.greg.labs i rejestruje wtyczke AAAPermission.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [string]$Key,

        [Parameter(Mandatory)]
        [string]$Version,

        [Parameter(Mandatory)]
        [string]$Label,

        [Parameter()]
        [string]$Summary = $Label,

        [Parameter(Mandatory)]
        [ValidatePattern('^https://')]
        [string]$ManifestUrl,

        [Parameter()]
        [string]$Server,

        [Parameter()]
        [string]$Company = 'xDlabs Grzegorz Kulikowski',

        [Parameter()]
        [string]$AdminEmail = 'admin@xdlabs.io'
    )

    if ($Server) {
        Connect-VIServer -Server $Server -ErrorAction Stop | Out-Null
    }

    if (-not $PSCmdlet.ShouldProcess($Key, "Register vSphere Client Remote Plugin ($ManifestUrl)")) {
        return
    }

    $extMgr = Get-View -Id 'ExtensionManager' -ErrorAction Stop

    $desc = [VMware.Vim.Description]::new()
    $desc.Label = $Label
    $desc.Summary = $Summary

    $clientInfo = [VMware.Vim.ExtensionClientInfo]::new()
    $clientInfo.Version = $Version
    $clientInfo.Company = $Company
    $clientInfo.Type = 'vsphere-client-remote'
    $clientInfo.Url = $ManifestUrl
    $clientInfo.Description = $desc

    $serverInfo = [VMware.Vim.ExtensionServerInfo]::new()
    $serverInfo.Company = $Company
    $serverInfo.AdminEmail = @($AdminEmail)
    $serverInfo.Type = 'HTTPS'
    $serverInfo.Url = $ManifestUrl
    $serverInfo.Description = $desc

    $ext = [VMware.Vim.Extension]::new()
    $ext.Key = $Key
    $ext.Version = $Version
    $ext.Company = $Company
    $ext.LastHeartbeatTime = (Get-Date).ToUniversalTime()
    $ext.Description = $desc
    $ext.Client = @($clientInfo)
    $ext.Server = @($serverInfo)

    $extMgr.RegisterExtension($ext)

    return [ordered]@{
        key         = $Key
        version     = $Version
        manifestUrl = $ManifestUrl
        status      = 'Registered'
    }
}
