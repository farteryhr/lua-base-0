# run_tests.ps1 -- run test_base0 against this repository's build and, when a
# stock Lua 5.5.1 is available, against it too.
#
# Two suites are run:
#   * the Lua-level suite (test_base0/runner.lua over t_*.lua)
#   * the C API test (test_base0/capi_test.c, compiled against each build)
#
# The point of the stock run is *negative*: every case in test_base0 must
# differ between the two flavours, otherwise it does not actually test the
# base-0 change. The stock run is therefore expected to fail a good number of
# cases; a stock run with no failures at all means the suite is worthless.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\run_tests.ps1
#   powershell ... -File .\run_tests.ps1 -Vanilla <dir-with-lua.exe>
#   powershell ... -File .\run_tests.ps1 -Base0 <dir-with-lua.exe> -NoVanilla
#   powershell ... -File .\run_tests.ps1 -NoApiTest

param(
    [string]$Base0,
    [string]$Vanilla,
    [switch]$NoVanilla,
    [switch]$NoApiTest,
    [string]$Config = 'Release'
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot

function Find-Lua([string]$dir) {
    if (-not $dir) { return $null }
    $exe = Join-Path $dir 'lua.exe'
    if (Test-Path $exe) { return (Resolve-Path $exe).Path }
    return $null
}

function Find-VcVars {
    foreach ($p in @(
        'C:\Program Files (x86)\Microsoft Visual Studio\2017\BuildTools\VC\Auxiliary\Build\vcvars64.bat',
        'C:\Program Files (x86)\Microsoft Visual Studio\2017\Community\VC\Auxiliary\Build\vcvars64.bat')) {
        if (Test-Path $p) { return $p }
    }
    return $null
}

# Compile test_base0/capi_test.c against <buildDir>\lua55.lib and run it.
# Returns the program's exit code, or $null when it could not be built.
function Invoke-ApiTest([string]$buildDir, [string]$tag) {
    $lib = Join-Path $buildDir 'lua55.lib'
    if (-not (Test-Path $lib)) {
        Write-Host "   (no lua55.lib in $buildDir, skipping the $tag API test)"
        return $null
    }
    $vcvars = Find-VcVars
    if (-not $vcvars) {
        Write-Host '   (no VS2017 vcvars64.bat found, skipping the API test)'
        return $null
    }
    $src = Join-Path $root 'test_base0'
    $out = Join-Path $buildDir 'capi_test.exe'
    $bat = Join-Path $buildDir 'build_capi_test.bat'
    $lines = @(
        '@echo off',
        "call `"$vcvars`" >nul",
        "cl /nologo /O2 /W3 /MD /I`"$root`" `"$src\capi_test.c`" /Fe`"$out`" /Fo`"$buildDir\\`" `"$lib`"",
        'exit /b %errorlevel%'
    )
    Set-Content -Path $bat -Value ($lines -join "`r`n") -Encoding ASCII
    & cmd.exe /c "`"$bat`"" | Out-Null
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $out)) {
        Write-Host "   (could not build the $tag API test)"
        return $null
    }
    $lines = & $out 2>&1
    $code = $LASTEXITCODE
    $lines | ForEach-Object { Write-Host "   $_" }
    return $code
}

# ---------------------------------------------------------------------------
# 1. build this tree
# ---------------------------------------------------------------------------
if (-not $Base0) {
    $buildDir = Join-Path $root 'build'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'build.ps1') -Out $buildDir -Config $Config
    if ($LASTEXITCODE -ne 0) { throw 'build failed' }
    $Base0 = $buildDir
}
$base0Exe = Find-Lua $Base0
if (-not $base0Exe) { throw "no lua.exe in $Base0" }

# ---------------------------------------------------------------------------
# 2. locate a stock Lua 5.5.1 for the cross-check
# ---------------------------------------------------------------------------
$vanillaExe = Find-Lua $Vanilla
$vanillaDir = if ($vanillaExe) { Split-Path $vanillaExe -Parent } else { $null }
if (-not $vanillaExe -and -not $NoVanilla) {
    foreach ($candidate in @(
        (Join-Path $root '..\build_vanilla'),
        (Join-Path $root '..\lua-5.5.1\src'),
        'C:\lua55',
        (Join-Path $root 'vanilla'))) {
        $found = Find-Lua $candidate
        if ($found) { $vanillaExe = $found; $vanillaDir = $candidate; break }
    }
}

# ---------------------------------------------------------------------------
# 3. Lua-level suite
# ---------------------------------------------------------------------------
$runner = Join-Path $root 'test_base0\runner.lua'

Write-Host ''
Write-Host "== base-0 Lua suite ($base0Exe)"
& $base0Exe $runner
$base0Status = $LASTEXITCODE

$vanillaStatus = $null
if ($vanillaExe) {
    Write-Host ''
    Write-Host "== stock Lua suite ($vanillaExe) -- failures here are expected"
    $out = & $vanillaExe $runner 2>&1
    $out | Select-Object -Last 1
    $vanillaStatus = $LASTEXITCODE
} elseif (-not $NoVanilla) {
    Write-Host ''
    Write-Host '== no stock Lua 5.5.1 found; cross-check skipped'
    Write-Host '   pass -Vanilla <dir> or -NoVanilla to control this'
}

# ---------------------------------------------------------------------------
# 4. C API test
# ---------------------------------------------------------------------------
$base0ApiStatus = $null
$vanillaApiStatus = $null
if (-not $NoApiTest) {
    Write-Host ''
    Write-Host '== base-0 C API test'
    $base0ApiStatus = Invoke-ApiTest $Base0 'base-0'
    if ($null -ne $base0ApiStatus) {
        Write-Host "   (exit code $base0ApiStatus)"
    }
    if ($vanillaDir) {
        Write-Host ''
        Write-Host '== stock Lua C API test -- failures here are expected'
        $vanillaApiStatus = Invoke-ApiTest $vanillaDir 'stock Lua'
        if ($null -ne $vanillaApiStatus) {
            Write-Host "   (exit code $vanillaApiStatus)"
        }
    }
}

# ---------------------------------------------------------------------------
# 5. verdict
# ---------------------------------------------------------------------------
Write-Host ''
$bad = $false
if ($base0Status -ne 0) {
    Write-Host 'FAIL: the base-0 Lua suite does not pass'
    $bad = $true
}
if ($null -ne $base0ApiStatus -and $base0ApiStatus -ne 0) {
    Write-Host 'FAIL: the base-0 C API test does not pass'
    $bad = $true
}
if ($bad) {
    Write-Host 'RESULT: FAIL'
    exit 1
}
if ($null -ne $vanillaStatus -and $vanillaStatus -eq 0) {
    Write-Host 'WARNING: the stock Lua suite passed too, so it does not discriminate'
}
if ($null -ne $vanillaApiStatus -and $vanillaApiStatus -eq 0) {
    Write-Host 'WARNING: the stock C API test passed too, so it does not discriminate'
}
Write-Host 'RESULT: OK -- base-0 is green'
if ($null -ne $vanillaStatus -and $vanillaStatus -ne 0) {
    Write-Host '        and the stock Lua runs differ as expected'
}
exit 0

