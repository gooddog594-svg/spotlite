# Exercise the setup script against a fake CLI, never a real Spotify installation.
$ErrorActionPreference='Stop'
$root=Join-Path ([IO.Path]::GetTempPath()) ("spotlite-test-"+[guid]::NewGuid())
New-Item -ItemType Directory -Path $root | Out-Null
$oldPath=$env:PATH
$oldConfig=$env:SPOTLITE_TEST_CONFIG
$oldFail=$env:SPOTLITE_TEST_FAIL
try {
    $env:SPOTLITE_TEST_CONFIG=Join-Path $root 'config-xpui.ini'
    $env:SPOTLITE_TEST_FAIL='0'
    $env:PATH="$root;$oldPath"
    @'
@echo off
if "%~1"=="-c" (
 echo %SPOTLITE_TEST_CONFIG%
 exit /b 0
)
if "%~1"=="config" (
 if not "%~2"=="extensions" exit /b 2
 if "%~3"=="spotlite-lite.js" (
  >"%SPOTLITE_TEST_CONFIG%" echo [AdditionalOptions]
  >>"%SPOTLITE_TEST_CONFIG%" echo extensions=other.js^|spotlite-lite.js
  exit /b 0
 )
 if "%~3"=="spotlite-lite.js-" (
  >"%SPOTLITE_TEST_CONFIG%" echo [AdditionalOptions]
  >>"%SPOTLITE_TEST_CONFIG%" echo extensions=other.js
  exit /b 0
 )
 exit /b 2
)
if "%~1"=="apply" (
 if exist "%SPOTLITE_TEST_CONFIG%.fail" exit /b 9
 exit /b 0
)
if "%~1"=="backup" (
 if exist "%SPOTLITE_TEST_CONFIG%.fail" exit /b 9
 exit /b 0
)
exit /b 2
'@ | Set-Content -LiteralPath (Join-Path $root 'spicetify.cmd') -Encoding ASCII
    Set-Content -LiteralPath $env:SPOTLITE_TEST_CONFIG -Value @('[AdditionalOptions]','extensions=other.js') -Encoding ASCII
    $resolved=(Get-Command spicetify -CommandType Application | Select-Object -First 1).Source
    if($resolved -ne (Join-Path $root 'spicetify.cmd')){throw 'Mock CLI is not first on PATH.'}
    $setup=Join-Path $PSScriptRoot 'Spotlite.ps1'
    function Check($condition,$message){if(!$condition){throw $message}}
    $s=& $setup -Action Status
    Check (!$s.ExtensionRegistered -and !$s.ExtensionFilePresent) 'Initial status incorrect'
    & $setup -Action Install
    & $setup -Action Install
    $s=& $setup -Action Status
    Check ($s.ExtensionRegistered -and $s.ExtensionMatchesPackage) 'Install or repeat install failed'
    & $setup -Action Repair
    & $setup -Action Remove
    & $setup -Action Remove
    $s=& $setup -Action Status
    Check (!$s.ExtensionRegistered -and !$s.ExtensionFilePresent) 'Removal failed'
    New-Item -ItemType File -Path ($env:SPOTLITE_TEST_CONFIG+'.fail') | Out-Null
    & $resolved apply --no-restart
    Check ($global:LASTEXITCODE -eq 9) 'Mock apply must exit with code 9'
    $failed=$false
    try { & $setup -Action Install } catch { $failed=$true }
    Check $failed 'Expected apply failure'
    $s=& $setup -Action Status
    Check (!$s.ExtensionRegistered -and !$s.ExtensionFilePresent) 'Rollback failed'
    Check ((Get-Content -LiteralPath $env:SPOTLITE_TEST_CONFIG -Raw) -match 'extensions=other\.js\s*$') 'Other extension not preserved'
    Write-Host 'Mock setup lifecycle and rollback tests passed.'
} finally {
    $env:PATH=$oldPath
    $env:SPOTLITE_TEST_CONFIG=$oldConfig
    $env:SPOTLITE_TEST_FAIL=$oldFail
    Remove-Item -LiteralPath $root -Recurse -Force
}
