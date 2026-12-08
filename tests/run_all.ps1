param(
    [string]$Lua = "lua",
    [string]$Luac = ""
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Push-Location $root
try {
    if ($Luac) {
        $tracked = & git ls-files -- "*.lua"
        if ($LASTEXITCODE -ne 0) { throw "git ls-files failed" }
        foreach ($file in $tracked) {
            & $Luac -p $file
            if ($LASTEXITCODE -ne 0) { throw "Syntax check failed: $file" }
        }
        Write-Host "Parsed $($tracked.Count) tracked Lua files."
    }
    $tests = @(Get-ChildItem -LiteralPath "tests" -Filter "*_test.lua" -File | Sort-Object Name)
    if ($tests.Count -eq 0) { throw "No test scripts found" }
    foreach ($test in $tests) {
        Write-Host "Running $($test.Name)"
        & $Lua $test.FullName
        if ($LASTEXITCODE -ne 0) { throw "Test failed: $($test.Name)" }
    }
    Write-Host "PASS: $($tests.Count) isolated test scripts"
} finally {
    Pop-Location
}
