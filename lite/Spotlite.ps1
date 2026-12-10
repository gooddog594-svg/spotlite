# Spotlite is a reversible visual profile for the original Spotify client.
[CmdletBinding()]
param([ValidateSet('Install','Remove','Launch','Status','Repair')][string]$Action='Install')
$ErrorActionPreference='Stop'
$spotify=Join-Path $env:APPDATA 'Spotify\Spotify.exe'
if ($Action -eq 'Launch') {
    if (!(Test-Path -LiteralPath $spotify -PathType Leaf)) { throw 'Official desktop Spotify was not found in its usual location. Use your existing Spotify shortcut instead.' }
    Start-Process -FilePath $spotify
    return
}
$command=Get-Command spicetify -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (!$command) { throw 'Spicetify is not installed or not on PATH. Complete its official setup first.' }
$cli=$command.Source
function Invoke-Spice {
    & $cli @args
    $exitCode=$global:LASTEXITCODE
    if ($null -eq $exitCode -or $exitCode -ne 0) { throw "Spicetify failed ($exitCode). Review its output." }
}
$cfg=& $cli -c
if ($LASTEXITCODE -ne 0) { throw 'Cannot locate Spicetify configuration.' }
$config=@($cfg | ForEach-Object { "$_".Trim() } | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) })
if ($config.Count -ne 1) { throw 'Cannot identify the Spicetify config file. Complete its official setup first.' }
$dir=Join-Path (Split-Path -Parent $config[0]) 'Extensions'
$name='spotlite-lite.js'
$dest=Join-Path $dir $name
$source=Join-Path $PSScriptRoot $name
if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw 'Missing bundled extension. Extract the entire Spotlite package.' }
function Test-Registered {
    $section=''
    foreach($line in Get-Content -LiteralPath $config[0]) {
        if ($line -match '^\s*\[([^\]]+)\]\s*$') { $section=$Matches[1];continue }
        if ($section -eq 'AdditionalOptions' -and $line -match '^\s*extensions\s*=\s*(.*)$') {
            return @($Matches[1] -split '\|' | ForEach-Object {$_.Trim()}) -contains $name
        }
    }
    return $false
}
$registered=Test-Registered
$exists=Test-Path -LiteralPath $dest -PathType Leaf
$owned=$exists -and ((Get-FileHash -LiteralPath $dest).Hash -eq (Get-FileHash -LiteralPath $source).Hash)
if ($Action -eq 'Status') {
    [pscustomobject]@{
        SpotifyRunning=[bool](Get-Process -Name Spotify -ErrorAction SilentlyContinue)
        ExtensionRegistered=$registered
        ExtensionFilePresent=$exists
        ExtensionMatchesPackage=$owned
        Note='Registration is not proof of successful playback or injection.'
    }
    return
}
if (Get-Process -Name Spotify -ErrorAction SilentlyContinue) { throw 'Quit Spotify completely (including its tray icon) before applying changes.' }
if ($exists -and !$owned) { throw 'A different extension uses the Spotlite filename. No changes made.' }
if ($Action -eq 'Install' -or $Action -eq 'Repair') {
    $addedFile=$false
    $addedRegistration=$false
    try {
        if (!$exists) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
            Copy-Item -LiteralPath $source -Destination $dest -ErrorAction Stop
            $addedFile=$true
        }
        if (!$registered) {
            $addedRegistration=$true
            Invoke-Spice config extensions $name
            if (!(Test-Registered)) { throw "Spicetify did not register the extension." }
        }
        if ($Action -eq 'Repair') { Invoke-Spice backup apply --no-restart }
        else { Invoke-Spice apply --no-restart }
    } catch {
        $failure=$_
        $rollbackOk=$true
        if ($addedRegistration) {
            try { if (Test-Registered) { Invoke-Spice config extensions "$name-" } }
            catch { $rollbackOk=$false; Write-Warning 'Could not undo the new registration. Review Spicetify configuration.' }
        }
        if ($addedFile -and $rollbackOk) {
            try { if (!(Test-Registered) -and (Test-Path -LiteralPath $dest -PathType Leaf) -and ((Get-FileHash -LiteralPath $dest).Hash -eq (Get-FileHash -LiteralPath $source).Hash)) { Remove-Item -LiteralPath $dest } }
            catch { Write-Warning 'Could not remove the newly copied extension.' }
        }
        Write-Warning 'Apply did not complete. Spotify application files may need repair through the official Spicetify instructions. Existing plugins were not intentionally changed.'
        throw $failure
    }
    Write-Host 'Spotlite profile applied. Open your usual Spotify shortcut.'
} else {
    if (!$registered -and !$exists) { Write-Host 'Spotlite is already removed.'; return }
    if ($registered) {
        Invoke-Spice config extensions "$name-"
        if (Test-Registered) { throw "Spicetify did not remove the registration." }
        try { Invoke-Spice apply --no-restart }
        catch {
            $failure=$_
            try { Invoke-Spice config extensions $name } catch { Write-Warning 'Could not restore registration.' }
            throw $failure
        }
    } else {
        # Reapply before deleting a leftover file; it may still be in the patched client.
        Invoke-Spice apply --no-restart
    }
    if ($owned) { Remove-Item -LiteralPath $dest }
    Write-Host 'Spotlite profile removed. Other Spicetify extensions remain registered.'
}
