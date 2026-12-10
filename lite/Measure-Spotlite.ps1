# Local measurement only; no telemetry, account access, or process modifications.
[CmdletBinding()]
param(
    [ValidateRange(5,120)][int]$Seconds=20,
    [ValidateSet('Baseline','Lite')][string]$Profile='Lite',
    [ValidateSet('Idle','Playback')][string]$Scenario='Idle',
    [string]$OutputPath
)
$ErrorActionPreference='Stop'
function Read-Spotify {
    $result=@{}
    foreach($p in @(Get-Process -Name Spotify -ErrorAction SilentlyContinue)){
        try {
            $p.Refresh()
            if($p.HasExited){continue}
            $key="{0}:{1}" -f $p.Id,$p.StartTime.ToUniversalTime().Ticks
            $result[$key]=[pscustomobject]@{
                Cpu=[double]$p.TotalProcessorTime.TotalSeconds
                Working=[double]$p.WorkingSet64
                Private=[double]$p.PrivateMemorySize64
            }
        } catch { continue }
        finally { $p.Dispose() }
    }
    return $result
}
$previous=Read-Spotify
if($previous.Count -eq 0){throw 'Open Spotify before measuring.'}
$cores=[Environment]::ProcessorCount
$timer=[Diagnostics.Stopwatch]::StartNew()
$last=$timer.Elapsed.TotalSeconds
$rows=@()
for($i=0;$i -lt $Seconds;$i++){
    Start-Sleep -Seconds 1
    $current=Read-Spotify
    $now=$timer.Elapsed.TotalSeconds
    if($current.Count -eq 0){throw 'Spotify closed during measurement.'}
    $stable=$current.Count -eq $previous.Count
    $delta=0.0
    foreach($key in $current.Keys){
        if(!$previous.ContainsKey($key)){ $stable=$false; continue }
        $d=$current[$key].Cpu-$previous[$key].Cpu
        if($d -lt 0){$stable=$false}else{$delta+=$d}
    }
    $cpu=$null
    if($stable -and $now -gt $last){$cpu=[math]::Round(100*$delta/($now-$last)/$cores,4)}
    $rows+=[pscustomobject]@{
        ElapsedSeconds=[math]::Round($now,3)
        SpotifyProcesses=$current.Count
        WorkingSetSumMiB=[math]::Round((($current.Values|Measure-Object -Property Working -Sum).Sum)/1MB,2)
        PrivateCommitSumMiB=[math]::Round((($current.Values|Measure-Object -Property Private -Sum).Sum)/1MB,2)
        CpuPercentAllLogicalProcessors=$cpu
    }
    $previous=$current;$last=$now
}
$valid=@($rows|Where-Object {$null -ne $_.CpuPercentAllLogicalProcessors})
$average=$null
if($valid.Count -gt 0){$average=[math]::Round(($valid|Measure-Object -Property CpuPercentAllLogicalProcessors -Average).Average,4)}
$report=[pscustomobject]@{
    Profile=$Profile;Scenario=$Scenario;LogicalProcessors=$cores
    Samples=$rows.Count;ValidCpuSamples=$valid.Count
    MeanWorkingSetSumMiB=[math]::Round(($rows|Measure-Object -Property WorkingSetSumMiB -Average).Average,2)
    PeakWorkingSetSumMiB=($rows|Measure-Object -Property WorkingSetSumMiB -Maximum).Maximum
    MeanPrivateCommitSumMiB=[math]::Round(($rows|Measure-Object -Property PrivateCommitSumMiB -Average).Average,2)
    MeanCpuPercentAllLogicalProcessors=$average
    Notes='Working-set sums may count shared pages multiple times. Private commit is not resident RAM. CPU samples with process churn are omitted. Scenario and profile labels are user supplied; audio is not verified.'
    Detail=$rows
}
$json=$report|ConvertTo-Json -Depth 5
if($OutputPath){$json|Set-Content -LiteralPath $OutputPath -Encoding UTF8}
$json
