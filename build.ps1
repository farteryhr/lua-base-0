# build.ps1 -- build lua.exe / luac.exe / lua55.lib with the locally installed VS2017 toolchain
#
# Usage:
#   .\build.ps1                       # build this repo (base-0 flavour) into .\build
#   .\build.ps1 -Src <dir> -Out <dir> # build another Lua source tree (e.g. vanilla 5.3.4)
#
# The build is driven through a generated batch file, because vcvars*.bat
# cannot be sourced from PowerShell.  Note that PowerShell's default execution
# policy may block this script; run it as
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1

param(
    [string]$Src = $PSScriptRoot,
    [string]$Out = (Join-Path $PSScriptRoot 'build'),
    [string]$Config = 'Release'
)

$ErrorActionPreference = 'Stop'

$vcvars = 'C:\Program Files (x86)\Microsoft Visual Studio\2017\BuildTools\VC\Auxiliary\Build\vcvars64.bat'
if (-not (Test-Path $vcvars)) {
    $vcvars = 'C:\Program Files (x86)\Microsoft Visual Studio\2017\Community\VC\Auxiliary\Build\vcvars64.bat'
}
if (-not (Test-Path $vcvars)) { throw "vcvars64.bat not found (VS2017 build tools missing?)" }

$Src = (Resolve-Path $Src).Path
$Out = [System.IO.Path]::GetFullPath($Out)
New-Item -ItemType Directory -Force -Path $Out | Out-Null
Remove-Item (Join-Path $Out 'lib') -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item (Join-Path $Out 'lua55.lib') -Force -ErrorAction SilentlyContinue

$optFlags = if ($Config -eq 'Debug') { '/Od /Zi' } else { '/O2' }
$cflags = "/nologo $optFlags /W3 /MD /I`"$Src`""

# everything but the two standalone programs makes up the library
$core = Get-ChildItem $Src -Filter *.c |
        Where-Object { $_.Name -ne 'lua.c' -and $_.Name -ne 'luac.c' } |
        ForEach-Object { $_.Name }

$lines = @()
$lines += '@echo off'
$lines += "call `"$vcvars`" >nul"
$lines += "pushd `"$Out`""
$lines += "del /q *.obj >nul 2>nul"
$lines += "cl $cflags /c `"$Src\*.c`""
$lines += "if errorlevel 1 goto :fail"
$lines += "del /q lua.obj luac.obj >nul 2>nul"
$lines += "lib /nologo /OUT:lua55.lib *.obj"
$lines += "if errorlevel 1 goto :fail"
$lines += "copy /y `"$Src\lua.c`" lua_main.c >nul"
$lines += "copy /y `"$Src\luac.c`" luac_main.c >nul"
$lines += "cl $cflags /c lua_main.c luac_main.c"
$lines += "if errorlevel 1 goto :fail"
$lines += "link /nologo /OUT:lua.exe lua_main.obj lua55.lib"
$lines += "if errorlevel 1 goto :fail"
$lines += "link /nologo /OUT:luac.exe luac_main.obj lua55.lib"
$lines += "if errorlevel 1 goto :fail"
$lines += "popd"
$lines += "exit /b 0"
$lines += ':fail'
$lines += "popd"
$lines += "exit /b 1"

$bat = Join-Path $Out 'build.bat'
Set-Content -Path $bat -Value ($lines -join "`r`n") -Encoding ASCII
& cmd.exe /c "`"$bat`""
if ($LASTEXITCODE -ne 0) { throw "build failed (see $bat)" }

Get-ChildItem $Out -Filter '*.exe' | Select-Object Name, Length

