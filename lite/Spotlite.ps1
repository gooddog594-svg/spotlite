# Spotlite modifies only an optional Spicetify extension; no separate player.
[CmdletBinding()]
param([ValidateSet('Install','Remove','Launch')][string]$Action='Install')
$ErrorActionPreference='Stop'
$spotify=Join-Path $env:APPDATA 'Spotify\Spotify.exe'
if ($Action -eq 'Launch') {
    if (!(Test-Path -LiteralPath $spotify -PathType Leaf)) { throw 'Install the official Spotify desktop client first.' }
    Start-Process -FilePath $spotify
    return
}
$cli=(Get-Command spicetify -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
function Invoke-Spice {
    & $cli @args
    if ($LASTEXITCODE -ne 0) { throw "Spicetify failed ($LASTEXITCODE). Review its output; no Spotify files were deleted by Spotlite." }
}
if (Get-Process -Name Spotify -ErrorAction SilentlyContinue) { throw 'Quit Spotify completely (including the tray icon) before applying changes.' }
$cfg = & $cli -c
if ($LASTEXITCODE -ne 0) { throw 'Cannot locate Spicetify configuration.' }
$config = @($cfg | ForEach-Object { "$_".Trim() } | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) })
if ($config.Count -ne 1) { throw 'Cannot identify the Spicetify config file. Complete its official setup first.' }
$dir=Join-Path (Split-Path -Parent $config[0]) 'Extensions'
$name='spotlite-lite.js'
$dest=Join-Path $dir $name
$source=Join-Path $PSScriptRoot $name
if ($Action -eq 'Install') {
    if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw 'Missing bundled extension.' }
    if (Test-Path -LiteralPath $dest) {
        if ((Get-FileHash -LiteralPath $dest).Hash -ne (Get-FileHash -LiteralPath $source).Hash) { throw 'Existing extension has different contents. Remove it manually before replacing.' }
    } else {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        Copy-Item -LiteralPath $source -Destination $dest
    }
    Invoke-Spice config extensions $name
    Invoke-Spice backup apply
    Write-Host 'Spotlite profile applied. Open your usual Spotify shortcut.'
} else {
    Invoke-Spice config extensions "$name-"
    Invoke-Spice apply
    if ((Test-Path -LiteralPath $dest -PathType Leaf) -and (Test-Path -LiteralPath $source -PathType Leaf)) {
        if ((Get-FileHash -LiteralPath $dest).Hash -eq (Get-FileHash -LiteralPath $source).Hash) {
            Remove-Item -LiteralPath $dest
        }
    }
    Write-Host 'Spotlite profile removed. Other Spicetify plugins are unchanged.'
}
