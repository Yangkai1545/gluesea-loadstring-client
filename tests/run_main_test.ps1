# gluesea main smoke test (offline, luau CLI)
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_main_test.ps1
#
# Bundle: mock -> gamedata (wrapped) -> main (wrapped) -> asserts

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$mockPath = Join-Path $PSScriptRoot "main_mock.luau"
$assertPath = Join-Path $PSScriptRoot "main_assert.luau"
$dataPath = Join-Path $root "gamedata.lua"
$mainPath = Join-Path $root "main.lua"
$target = Join-Path $env:TEMP "gluesea_main_test.luau"

$luau = Join-Path $env:TEMP "luau-tool\luau.exe"
if (-not (Test-Path $luau)) { $luau = (Get-Command luau -ErrorAction SilentlyContinue).Source }
if (-not $luau) { throw "luau CLI not found (expected %TEMP%\luau-tool\luau.exe)" }

foreach ($path in @($mockPath, $assertPath, $dataPath, $mainPath)) {
    if (-not (Test-Path $path)) { throw "missing: $path" }
}

$mock = Get-Content $mockPath -Raw -Encoding UTF8
$assert = Get-Content $assertPath -Raw -Encoding UTF8
$data = Get-Content $dataPath -Raw -Encoding UTF8
$main = Get-Content $mainPath -Raw -Encoding UTF8

$glue = @'
genvTable.GlueSeaUiLib = Library
genvTable.GlueSeaFeed = {
    rows = function() return { { Left = "solara-dumper done", Right = "2026-12-06" } } end,
    onChanged = function() return { Disconnect = function() end } end,
    rescan = function() return 0 end,
}
'@

$combined = $mock + "`n" + $glue +
    "`nlocal function __loadGameData()`n" + $data + "`nend`n" +
    "genvTable.GlueSeaData = __loadGameData()`n" +
    "local function __runMain()`n" + $main + "`nend`n" +
    "local __client = __runMain()`n" +
    $assert

[System.IO.File]::WriteAllText($target, $combined, (New-Object System.Text.UTF8Encoding($false)))

& $luau $target
exit $LASTEXITCODE
