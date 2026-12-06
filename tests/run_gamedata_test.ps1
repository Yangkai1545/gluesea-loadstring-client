# gamedata offline test (luau CLI, no Roblox)
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_gamedata_test.ps1
#
# Concatenates mock -> module (wrapped) -> asserts into one bundle in %TEMP%.

$ErrorActionPreference = "Stop"

$clientRoot = Split-Path -Parent $PSScriptRoot
$mockPath = Join-Path $PSScriptRoot "gamedata_mock.luau"
$assertPath = Join-Path $PSScriptRoot "gamedata_assert.luau"
$dataPath = Join-Path $clientRoot "gamedata.lua"
$target = Join-Path $env:TEMP "gluesea_gamedata_test.luau"

$luau = Join-Path $env:TEMP "luau-tool\luau.exe"
if (-not (Test-Path $luau)) { $luau = (Get-Command luau -ErrorAction SilentlyContinue).Source }
if (-not $luau) { throw "luau CLI not found (expected %TEMP%\luau-tool\luau.exe)" }

foreach ($path in @($mockPath, $assertPath, $dataPath)) {
    if (-not (Test-Path $path)) { throw "missing: $path" }
}

$mock = Get-Content $mockPath -Raw -Encoding UTF8
$assert = Get-Content $assertPath -Raw -Encoding UTF8
$data = Get-Content $dataPath -Raw -Encoding UTF8

$combined = $mock + "`n" +
    "local function __loadGameData()`n" + $data + "`nend`n" +
    $assert

[System.IO.File]::WriteAllText($target, $combined, (New-Object System.Text.UTF8Encoding($false)))

& $luau $target
exit $LASTEXITCODE
