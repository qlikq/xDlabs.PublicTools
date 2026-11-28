# xDlabs.PublicTools

A simple, public PowerShell 7 toolkit for day-to-day infrastructure and VMware vSphere automation.

## Installation from `xDlabs-Public` feed

```powershell
Install-PSResource -Name 'xDlabs.PublicTools' -Repository 'xDlabs-Public'
```

## Available Functions

### `Register-xDVIRemotePlugin`
Registers an external web application (vSphere Client Remote Plugin) in vCenter so it appears in the vSphere Client UI.

**Example:**
```powershell
Register-xDVIRemotePlugin `
    -Server 'vc005.greg.labs' `
    -Key 'com.xdlabs.aaapermission' `
    -Version '0.1.0' `
    -Label 'AAAPermission' `
    -ManifestUrl 'https://aaaperm.greg.labs:8443/vsphere-plugin/plugin.json'
```
