param(
    [string]$GodotExe = $env:GODOT_EXE
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot

if (-not $GodotExe) {
    $Command = Get-Command "godot.exe" -ErrorAction SilentlyContinue
    if ($Command) {
        $GodotExe = $Command.Source
    } else {
        throw "Godot not found. Pass -GodotExe 'C:\path\Godot_v4.7.2-stable_win64.exe' or set GODOT_EXE."
    }
}
if (-not (Test-Path $GodotExe)) {
    throw "Godot executable not found: $GodotExe"
}

& $GodotExe --headless --editor --path $ProjectRoot --quit
if ($LASTEXITCODE -ne 0) {
    throw "Godot editor scan failed (exit $LASTEXITCODE)."
}

$TestScripts = @(
    "res://tests/direction8_test.gd",
    "res://tests/player_scene_test.gd",
    "res://tests/gameplay_smoke_test.gd",
    "res://tests/training_runtime_smoke.gd",
    "res://tests/central_square_smoke_test.gd"
)
foreach ($TestScript in $TestScripts) {
    & $GodotExe --headless --path $ProjectRoot --script $TestScript
    if ($LASTEXITCODE -ne 0) {
        throw "Godot test failed (exit $LASTEXITCODE): $TestScript"
    }
}

Write-Host "PASS: all KIANDA headless checks completed."
