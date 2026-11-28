function Show-xDlabsCerts {
    <#
    .SYNOPSIS
        Displays or saves the public xDlabs Code Signing certificate chain in PEM format.

    .DESCRIPTION
        When you import an xDlabs OVA image into VMware vCenter, vCenter checks who signed it.
        This function gives you the exact 3-certificate PEM chain (leaf, intermediate CA, and root CA)
        so you can import it into your vCenter Certificate Store and avoid signature warnings.
        If you omit -OutFile, the PEM text is printed directly to the screen.

    .PARAMETER OutFile
        Optional file path where the PEM certificate chain will be saved (e.g. '.\xdlabs-chain.pem').

    .EXAMPLE
        Show-xDlabsCerts

        Prints the full xDlabs Code Signing PEM certificate chain to the console.

    .EXAMPLE
        Show-xDlabsCerts -OutFile '.\xdlabs-chain.pem'

        Saves the full xDlabs Code Signing PEM certificate chain to '.\xdlabs-chain.pem'.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '')]
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter()]
        [string]$OutFile
    )

    $localPem = Join-Path -Path $PSScriptRoot -ChildPath '..\..\certs\xdlabs-codesign-chain.pem'
    $pem = if (Test-Path -Path $localPem) {
        Get-Content -Path $localPem -Raw
    } else {
        Invoke-RestMethod -Uri 'https://raw.githubusercontent.com/qlikq/xDlabs.PublicTools/main/certs/xdlabs-codesign-chain.pem' -ErrorAction Stop
    }

    if ($OutFile) {
        $pem | Set-Content -Path $OutFile -Encoding ascii -NoNewline
        return (Resolve-Path -Path $OutFile).Path
    }

    return $pem
}
