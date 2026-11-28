function Register-xDVIRemotePlugin {
    <#
    .SYNOPSIS
        Registers a vSphere Client Remote Plugin in vCenter via ExtensionManager.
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
        [string]$Server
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
    $clientInfo.Type = 'vsphere-client-remote'
    $clientInfo.Url = $ManifestUrl
    $clientInfo.Description = $desc

    $serverInfo = [VMware.Vim.ExtensionServerInfo]::new()
    $serverInfo.Type = 'HTTPS'
    $serverInfo.Url = $ManifestUrl
    $serverInfo.Description = $desc

    $ext = [VMware.Vim.Extension]::new()
    $ext.Key = $Key
    $ext.Version = $Version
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
