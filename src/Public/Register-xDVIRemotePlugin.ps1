function Register-xDVIRemotePlugin {
    <#
    .SYNOPSIS
        Registers a vSphere Client Remote Plugin in vCenter so it appears in the vSphere Client UI.

    .DESCRIPTION
        Imagine you built a custom web app (like AAAPermission) and want vCenter to know about it
        and show it inside the vSphere Client menu. This function sends your app's business card
        (key, version, and HTTPS URL to plugin.json) to vCenter's ExtensionManager.

    .PARAMETER Key
        Unique plugin identifier (e.g. 'com.xdlabs.aaapermission').

    .PARAMETER Version
        Plugin version (e.g. '0.1.0').

    .PARAMETER Label
        Short display name shown in the vSphere Client UI (e.g. 'AAAPermission').

    .PARAMETER Summary
        Short description of what the plugin does. Defaults to Label.

    .PARAMETER ManifestUrl
        Full HTTPS URL to the plugin.json manifest (e.g. 'https://192.168.1.36:8443/vsphere-plugin/plugin.json').

    .PARAMETER Server
        Optional vCenter server address (e.g. 'vc005.greg.labs'). If provided, connects via Connect-VIServer first.

    .PARAMETER Company
        Vendor/company name required by vCenter ExtensionServerInfo (defaults to 'xDlabs Grzegorz Kulikowski').

    .PARAMETER AdminEmail
        Administrator email required by vCenter ExtensionServerInfo (defaults to 'admin@xdlabs.io').

    .PARAMETER ServerThumbprint
        Optional SHA-256 TLS certificate thumbprint (colon-separated). If omitted, it is fetched automatically from ManifestUrl.

    .EXAMPLE
        Register-xDVIRemotePlugin -Key 'com.xdlabs.aaapermission' -Version '0.1.0' -Label 'AAAPermission' -ManifestUrl 'https://192.168.1.36:8443/vsphere-plugin/plugin.json'

        Registers the AAAPermission plugin on the currently connected vCenter server.

    .EXAMPLE
        Register-xDVIRemotePlugin -Server 'vc005.greg.labs' -Key 'com.xdlabs.aaapermission' -Version '0.1.0' -Label 'AAAPermission' -ManifestUrl 'https://192.168.1.36:8443/vsphere-plugin/plugin.json'

        Connects to vc005.greg.labs and registers the AAAPermission plugin.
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
        [string]$AdminEmail = 'admin@xdlabs.io',

        [Parameter()]
        [string]$ServerThumbprint
    )

    if ($Server) {
        Connect-VIServer -Server $Server -ErrorAction Stop | Out-Null
    }

    if (-not $PSCmdlet.ShouldProcess($Key, "Register vSphere Client Remote Plugin ($ManifestUrl)")) {
        return
    }

    if (-not $ServerThumbprint) {
        try {
            $uri = [uri]$ManifestUrl
            $tcp = [System.Net.Sockets.TcpClient]::new($uri.Host, $uri.Port)
            $ssl = [System.Net.Security.SslStream]::new($tcp.GetStream(), $false, { $true })
            $ssl.AuthenticateAsClient($uri.Host)
            $cert2 = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($ssl.RemoteCertificate)
            $sha256 = $cert2.GetCertHashString([System.Security.Cryptography.HashAlgorithmName]::SHA256)
            $ServerThumbprint = ($sha256 -replace '(.{2})(?!$)', '$1:').ToUpperInvariant()
            $ssl.Dispose(); $tcp.Dispose()
        } catch {
            Write-Verbose "Could not auto-fetch TLS thumbprint from ${ManifestUrl}: $_"
        }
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
    if ($ServerThumbprint -and $clientInfo.PSObject.Properties['ServerThumbprint']) { $clientInfo.ServerThumbprint = $ServerThumbprint }

    $serverInfo = [VMware.Vim.ExtensionServerInfo]::new()
    $serverInfo.Company = $Company
    $serverInfo.AdminEmail = @($AdminEmail)
    $serverInfo.Type = 'HTTPS'
    $serverInfo.Url = $ManifestUrl
    $serverInfo.Description = $desc
    if ($ServerThumbprint -and $serverInfo.PSObject.Properties['ServerThumbprint']) { $serverInfo.ServerThumbprint = $ServerThumbprint }

    $ext = [VMware.Vim.Extension]::new()
    $ext.Key = $Key
    $ext.Version = $Version
    $ext.Company = $Company
    $ext.LastHeartbeatTime = (Get-Date).ToUniversalTime()
    $ext.Description = $desc
    $ext.Client = @($clientInfo)
    $ext.Server = @($serverInfo)

    $existing = $extMgr.FindExtension($Key)
    if ($existing) {
        $extMgr.UpdateExtension($ext)
        $status = 'Updated'
    } else {
        $extMgr.RegisterExtension($ext)
        $status = 'Registered'
    }

    return [ordered]@{
        key         = $Key
        version     = $Version
        manifestUrl = $ManifestUrl
        status      = $status
    }
}
