$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
$caption = 'Spotlite Setup'
$dir = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Programs\Spotlite'
$exe = Join-Path $dir 'Spotlite.exe'
$start = Join-Path ([Environment]::GetFolderPath('Programs')) 'Spotlite.lnk'
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Spotlite'
if ([System.Windows.Forms.MessageBox]::Show("Install Spotlite v0.11.0 for your Windows account?`n`n$dir`n`nRequires the official Spotify desktop app. No developer ID or Premium subscription is required for Free mode.", $caption, 'OKCancel', 'Information') -ne 'OK') { exit 0 }
try {
    if (-not [IO.File]::Exists($env:SPOTLITE_SETUP_PAYLOAD)) { throw 'Installer payload missing.' }
    if ([string]::IsNullOrWhiteSpace($env:SPOTLITE_UNINSTALL_COMMAND)) { throw 'Uninstall information missing.' }
    [void][IO.Directory]::CreateDirectory($dir)
    # Stage on the same volume; replacement fails safely if Spotlite is running.
    $stage = Join-Path $dir ([IO.Path]::GetRandomFileName())
    try {
        [IO.File]::Copy($env:SPOTLITE_SETUP_PAYLOAD,$stage,$false)
        if ([IO.File]::Exists($exe)) { [IO.File]::Replace($stage,$exe,[NullString]::Value) }
        else { [IO.File]::Move($stage,$exe) }
    } finally { if ([IO.File]::Exists($stage)) { [IO.File]::Delete($stage) } }
    $shell = New-Object -ComObject WScript.Shell
    $link = $shell.CreateShortcut($start)
    $link.TargetPath = $exe; $link.WorkingDirectory = $dir; $link.Description = 'Spotlite Spotify companion'; $link.Save()
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $uninstall = '"' + $ps + '" -NoLogo -NoProfile -NonInteractive -STA -EncodedCommand ' + $env:SPOTLITE_UNINSTALL_COMMAND
    [void](New-Item -Path $key -Force)
    $values = @{ DisplayName='Spotlite'; DisplayVersion='0.11.0'; Publisher='Spotlite project'; InstallLocation=$dir; DisplayIcon=$exe; UninstallString=$uninstall }
    foreach ($name in $values.Keys) { [void](New-ItemProperty -Path $key -Name $name -Value $values[$name] -PropertyType String -Force) }
    foreach ($name in @('NoModify','NoRepair')) { [void](New-ItemProperty -Path $key -Name $name -Value 1 -PropertyType DWord -Force) }
    if ([System.Windows.Forms.MessageBox]::Show('Spotlite is installed. Launch it now?', $caption, 'YesNo', 'Information') -eq 'Yes') { Start-Process -FilePath $exe -WorkingDirectory $dir }
} catch {
    [void][System.Windows.Forms.MessageBox]::Show(('Setup could not finish. Close Spotlite if it is running, then retry. '+ $_.Exception.Message),$caption,'OK','Error')
    exit 1
}
