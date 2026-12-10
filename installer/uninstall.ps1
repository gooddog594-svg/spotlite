$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
$caption = 'Spotlite Uninstall'
if ([System.Windows.Forms.MessageBox]::Show('Remove Spotlite? Spotify and your plugin preferences will be kept.',$caption,'OKCancel','Question') -ne 'OK') { exit 0 }
try {
    $dir = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Programs\Spotlite'
    $exe = Join-Path $dir 'Spotlite.exe'
    $start = Join-Path ([Environment]::GetFolderPath('Programs')) 'Spotlite.lnk'
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Spotlite'
    if ([IO.File]::Exists($exe)) { [IO.File]::Delete($exe) }
    if ([IO.File]::Exists($start)) { [IO.File]::Delete($start) }
    if ([IO.Directory]::Exists($dir) -and [IO.Directory]::GetFileSystemEntries($dir).Length -eq 0) { [IO.Directory]::Delete($dir,$false) }
    if (Test-Path -LiteralPath $key) { Remove-Item -LiteralPath $key -Force }
    [void][System.Windows.Forms.MessageBox]::Show('Spotlite was removed.',$caption,'OK','Information')
} catch {
    [void][System.Windows.Forms.MessageBox]::Show(('Close Spotlite and retry. '+ $_.Exception.Message),$caption,'OK','Error'); exit 1
}
