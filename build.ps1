#Requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateSet('Build', 'Test', 'Sign', 'Publish', 'GitHub', 'All')]
    [string[]]$Task = @('Build', 'Test'),

    [string]$ModuleName,

    [string]$Repository = 'xDlabs-Private',

    [string]$ApiKey = ($env:PSGALLERY_API_KEY ?? $env:AZD)
)

$ErrorActionPreference = 'Stop'

$ProjectRoot = $PSScriptRoot
$SrcPath     = Join-Path -Path $ProjectRoot -ChildPath 'src'
$TestsPath   = Join-Path -Path $ProjectRoot -ChildPath 'tests'

if (-not $ModuleName) {
    $psd1 = Get-ChildItem -Path $SrcPath -Filter '*.psd1' | Select-Object -First 1
    if (-not $psd1) {
        throw "Nie znaleziono pliku manifestu .psd1 w '$SrcPath'. Podaj -ModuleName."
    }
    $ModuleName = $psd1.BaseName
}

$ManifestSrc = Join-Path -Path $SrcPath -ChildPath "$ModuleName.psd1"
$ManifestData = Import-PowerShellDataFile -Path $ManifestSrc
$Version = $ManifestData.ModuleVersion
$OutputModulePath = Join-Path -Path $ProjectRoot -ChildPath "Output\$ModuleName\$Version"

$runAll = $Task -contains 'All'

if ($runAll -or $Task -contains 'Build') {
    Write-Host "=== [Build] $ModuleName v$Version ===" -ForegroundColor Cyan
    if (Test-Path -Path $OutputModulePath) {
        Remove-Item -Path $OutputModulePath -Recurse -Force
    }
    New-Item -Path $OutputModulePath -ItemType Directory -Force | Out-Null

    # Kompilacja Classes, Private, Public do jednego .psm1
    $psm1Out = Join-Path -Path $OutputModulePath -ChildPath "$ModuleName.psm1"
    $sb = [System.Text.StringBuilder]::new()
    foreach ($folder in @('Classes', 'Private', 'Public')) {
        $folderPath = Join-Path -Path $SrcPath -ChildPath $folder
        if (Test-Path -Path $folderPath) {
            Get-ChildItem -Path $folderPath -Filter '*.ps1' -Recurse | Sort-Object Name | ForEach-Object {
                [void]$sb.AppendLine("#region $($_.Name)")
                [void]$sb.AppendLine((Get-Content -Path $_.FullName -Raw))
                [void]$sb.AppendLine("#endregion $($_.Name)`n")
            }
        }
    }
    Set-Content -Path $psm1Out -Value $sb.ToString() -Encoding utf8

    # Kopiowanie i aktualizacja manifestu .psd1
    $psd1Out = Join-Path -Path $OutputModulePath -ChildPath "$ModuleName.psd1"
    Copy-Item -Path $ManifestSrc -Destination $psd1Out -Force

    $publicPath = Join-Path -Path $SrcPath -ChildPath 'Public'
    $publicFunctions = if (Test-Path -Path $publicPath) {
        @(Get-ChildItem -Path $publicPath -Filter '*.ps1' | ForEach-Object { $_.BaseName })
    } else {
        @()
    }
    Update-ModuleManifest -Path $psd1Out -FunctionsToExport $publicFunctions
}

if ($runAll -or $Task -contains 'Test') {
    Write-Host "=== [Test] PSScriptAnalyzer + Pester v6 ===" -ForegroundColor Cyan
    $lintResults = Invoke-ScriptAnalyzer -Path $OutputModulePath -Recurse -Severity Error, Warning
    if ($lintResults) {
        $lintResults | Format-Table -AutoSize
        throw "PSScriptAnalyzer wykrył błędy lub ostrzeżenia."
    }

    $pesterConfig = New-PesterConfiguration
    $pesterConfig.Run.Path = $TestsPath
    $pesterConfig.Run.PassThru = $true
    $pesterResult = Invoke-Pester -Configuration $pesterConfig
    if ($pesterResult.FailedCount -gt 0) {
        throw "Testy Pester nie przeszły ($($pesterResult.FailedCount) błędów)."
    }
}

if ($runAll -or $Task -contains 'Sign') {
    Write-Host "=== [Sign] Podpisywanie cyfrowe ===" -ForegroundColor Cyan
    $cert = Get-ChildItem -Path 'Cert:\CurrentUser\My' -CodeSigningCert | Select-Object -First 1
    if (-not $cert) {
        throw "Brak certyfikatu Code Signing w Cert:\CurrentUser\My."
    }
    $filesToSign = Get-ChildItem -Path $OutputModulePath -Include '*.ps1', '*.psm1', '*.psd1' -Recurse
    $sigs = $filesToSign | Set-AuthenticodeSignature -Certificate $cert -TimestampServer 'http://timestamp.digicert.com' -HashAlgorithm SHA256
    $invalid = $sigs | Where-Object { $_.Status -ne 'Valid' }
    if ($invalid) {
        throw "Niektóre pliki nie mają poprawnego podpisu: $($invalid.Path -join ', ')"
    }
}

if ($runAll -or $Task -contains 'Publish') {
    Write-Host "=== [Publish] Publikacja do $Repository ===" -ForegroundColor Cyan
    if ([string]::IsNullOrWhiteSpace($ApiKey)) {
        throw "Brak klucza API (-ApiKey, `$env:PSGALLERY_API_KEY lub `$env:AZD)."
    }
    Publish-PSResource -Path $OutputModulePath -Repository $Repository -ApiKey $ApiKey
}

if ($runAll -or $Task -contains 'GitHub') {
    Write-Host "=== [GitHub] Tag & Release v$Version ===" -ForegroundColor Cyan
    if (-not (Get-Command -Name 'gh' -ErrorAction SilentlyContinue)) {
        throw "Brak GitHub CLI ('gh'). Zainstaluj 'gh' i zaloguj się (gh auth login)."
    }
    $zipPath = Join-Path -Path $ProjectRoot -ChildPath "Output\$ModuleName-v$Version.zip"
    Compress-Archive -Path "$OutputModulePath\*" -DestinationPath $zipPath -Force

    $tag = "v$Version"
    git tag $tag
    git push origin $tag
    gh release create $tag $zipPath --generate-notes
}
