$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, System.Runtime.WindowsRuntime
$null = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager,Windows.Media.Control,ContentType=WindowsRuntime]
$null = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties,Windows.Media.Control,ContentType=WindowsRuntime]
$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.IsGenericMethodDefinition -and $_.GetGenericArguments().Count -eq 1 -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
} | Select-Object -First 1
if (-not $asTask) { throw 'Windows async API unavailable' }
function Await-Result($operation, [Type]$type) {
    $task = $asTask.MakeGenericMethod($type).Invoke($null, @($operation))
    if (-not $task.Wait(1600)) { throw 'Windows media session timed out' }
    return $task.GetAwaiter().GetResult()
}
[System.Windows.Forms.Application]::EnableVisualStyles()
$form = New-Object System.Windows.Forms.Form
$form.Text = 'Spotlite | Spotify Free companion'
$form.ClientSize = New-Object System.Drawing.Size(560, 360)
$form.MinimumSize = New-Object System.Drawing.Size(576, 369)
$form.BackColor = [System.Drawing.Color]::FromArgb(18,18,18)
$form.ForeColor = [System.Drawing.Color]::WhiteSmoke
$form.Font = New-Object System.Drawing.Font('Segoe UI', 10)
function Add-Label($y, $height, $value) {
    $l = New-Object System.Windows.Forms.Label
    $l.SetBounds(18,$y,524,$height); $l.AutoEllipsis=$true
    $l.Anchor='Top, Left, Right'; $l.Text=$value; $form.Controls.Add($l); return $l
}
$heading = Add-Label 12 28 'SPOTLITE / SPOTIFY FREE'
$heading.ForeColor = [System.Drawing.Color]::FromArgb(30,215,96)
$status = Add-Label 45 25 'Connecting to Spotify...'
$track = Add-Label 75 44 'No track information'
$position = Add-Label 122 23 'Position unavailable'
$proof = Add-Label 148 34 'Playback has not been verified.'
$notice = Add-Label 280 46 'Requires the official Spotify desktop app. Spotify controls ads, playback and account limits.'
$script:session = $null; $script:manager = $null; $script:lastTrack=''; $script:lastPosition=-1L; $script:lastPlaying=$false
$buttons = @{}
function Add-Button($key,$x,$label,$handler) {
    $b=New-Object System.Windows.Forms.Button; $b.SetBounds($x,192,100,36)
    $b.Text=$label; $b.FlatStyle='Flat'; $b.BackColor=[System.Drawing.Color]::FromArgb(44,44,44)
    $b.Add_Click($handler); $form.Controls.Add($b); $buttons[$key]=$b
}
function Clear-Session($reason) {
    $script:session=$null; $script:lastTrack=''; $script:lastPosition=-1L; $script:lastPlaying=$false
    $status.Text=$reason; $track.Text='No track information'; $position.Text='Position unavailable'; $proof.Text='Playback has not been verified.'
    foreach($k in @('previous','play','pause','next')) { $buttons[$k].Enabled=$false }
}
function Refresh-Session {
    try {
        if ($null -eq $script:manager) { $script:manager = Await-Result ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager]::RequestAsync()) ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager]) }
        $matches = @($script:manager.GetSessions() | Where-Object { $_.SourceAppUserModelId -match '(^SpotifyAB\.SpotifyMusic_|^Spotify\.exe$|^Spotify$|[\\/]Spotify\.exe$)' })
        if ($matches.Count -ne 1) { Clear-Session 'Open Spotify desktop and start a track (one session required).'; return }
        $script:session=$matches[0]
        $info=$script:session.GetPlaybackInfo(); $controls=$info.Controls
        $meta=Await-Result ($script:session.TryGetMediaPropertiesAsync()) ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties])
        $timeline=$script:session.GetTimelineProperties(); $p=[long]$timeline.Position.TotalMilliseconds
        $state=$info.PlaybackStatus.ToString(); $status.Text="Spotify reports: $state"
        $track.Text=($meta.Title + "`n" + $meta.Artist)
        $position.Text=('Reported position: {0:hh\:mm\:ss}' -f $timeline.Position)
        $key=$meta.Title+"`n"+$meta.Artist+"`n"+$meta.AlbumTitle
        if($state -eq 'Playing' -and $script:lastPlaying -and $key -ne "`n`n" -and $key -eq $script:lastTrack -and $script:lastPosition -ge 0 -and $p -gt $script:lastPosition) { $proof.Text='Spotify reports Playing and its media position advanced. Audio not measured.' }
        else { $proof.Text='Waiting for an advancing reported position; audio not measured.' }
        $script:lastTrack=$key; $script:lastPosition=$p; $script:lastPlaying=($state -eq 'Playing')
        $buttons.previous.Enabled=$controls.IsPreviousEnabled; $buttons.play.Enabled=$controls.IsPlayEnabled
        $buttons.pause.Enabled=$controls.IsPauseEnabled; $buttons.next.Enabled=$controls.IsNextEnabled
    } catch { $script:manager=$null; Clear-Session 'Spotify media session unavailable. Retrying...' }
}
function Send-Action($action) {
    if($null -eq $script:session){ return }
    try {
        $c=$script:session.GetPlaybackInfo().Controls
        switch($action){
            'previous' { if(!$c.IsPreviousEnabled){return}; $op=$script:session.TrySkipPreviousAsync() }
            'play' { if(!$c.IsPlayEnabled){return}; $op=$script:session.TryPlayAsync() }
            'pause' { if(!$c.IsPauseEnabled){return}; $op=$script:session.TryPauseAsync() }
            'next' { if(!$c.IsNextEnabled){return}; $op=$script:session.TrySkipNextAsync() }
            default { return }
        }
        if (Await-Result $op ([bool])) { Refresh-Session } else { $status.Text='Spotify declined the command.' }
    } catch { Clear-Session 'Command unavailable. Retrying...' }
}
Add-Button 'previous' 18 'Previous' {Send-Action 'previous'}
Add-Button 'play' 124 'Play' {Send-Action 'play'}
Add-Button 'pause' 230 'Pause' {Send-Action 'pause'}
Add-Button 'next' 336 'Next' {Send-Action 'next'}
Add-Button 'open' 442 'Spotify' { try { Start-Process 'spotify:' } catch { $status.Text='Install and open the official Spotify app.' } }
$hint=Add-Label 325 22 'Tip: use Plugins to customise the interface.'
$pluginButton=New-Object System.Windows.Forms.Button;$pluginButton.Text='Plugins';$pluginButton.SetBounds(18,236,110,36);$pluginButton.Add_Click({Show-Plugins});$form.Controls.Add($pluginButton)
Apply-GlobalTheme
Clear-Session 'Open Spotify desktop and start a track.'
$timer=New-Object System.Windows.Forms.Timer; $timer.Interval=4000; $timer.Add_Tick({Refresh-Session; Apply-GlobalTheme})
$form.Add_Shown({Refresh-Session; $timer.Start()})
$form.Add_FormClosed({$timer.Stop(); $timer.Dispose()})
[void]$form.ShowDialog()
$form.Dispose()
