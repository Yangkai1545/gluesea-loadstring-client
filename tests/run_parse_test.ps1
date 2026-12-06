# parse test — every .lua in the repo through luau-compile --only-parse

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$tool = Join-Path $env:TEMP "luau-tool\luau-compile.exe"
if (-not (Test-Path $tool)) { throw "luau-compile not found (expected %TEMP%\luau-tool\luau-compile.exe)" }

$failed = 0
Get-ChildItem $root -Filter *.lua -File | Sort-Object Name | ForEach-Object {
    $out = & $tool --only-parse $_.FullName 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host ("OK   " + $_.Name)
    } else {
        $failed += 1
        Write-Host ("FAIL " + $_.Name)
        $out | Select-Object -First 5 | ForEach-Object { Write-Host ("     " + $_) }
    }
}

if ($failed -gt 0) { throw "$failed file(s) failed to parse" }
Write-Host "PARSE OK"
