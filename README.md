```text
             .oo.
           .o$$$$$o.       o$             .o$
           $$$'   `$$$o.   $$             $$$
 o$    $o  $$$      `$$$   $$  .o$$$o.    $$$$$o.  .o$$o.
   `$..$'.  $$$      $$$.  $$      `$$    $$' `$$  $$'
     .$$.`:. $$$    o$$':  $$  .o$$$$$    $$   $$  `$$$$o.
   .$$'`$$.:: $$$oo$$$'.:  $$  $$' `$$    $$$  $$      `$$
   $'    `$'   `$$$$$"'.:' $$  `$$$$$$$   `$$$$$' `$$$$$'      \>xDlabs.iNfO
```

# xDlabs.PublicTools

A simple, public PowerShell 7 toolkit for day-to-day infrastructure and VMware vSphere automation.

## Installation from `xDlabs-Public` feed

```powershell
Register-PSResourceRepository -Name 'xDlabs-Public' -Uri 'https://pkgs.dev.azure.com/xDlabs/xDlabs.Public/_packaging/xDlabs-Public/nuget/v3/index.json' -Trusted
Install-PSResource -Name 'xDlabs.PublicTools' -Repository 'xDlabs-Public'
```

## Code Signing
All `xDlabs` modules are digitally signed with a public Code Signing certificate:
- **Subject:** `CN=xDlabs Grzegorz Kulikowski, O=xDlabs Grzegorz Kulikowski, L=Gdańsk, S=pomorskie, C=PL`
- **Issuer:** `CN=Certum Code Signing 2021 CA, O=Asseco Data Systems S.A., C=PL`
- **Thumbprint:** `36B7A51BCAE481C66ACECF4F7CF7BADAEA7D8D81`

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
