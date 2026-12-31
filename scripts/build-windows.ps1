# Builds dist\converter.exe. Needs Blood, LLVM and the MSVC Build Tools.
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot
$env:PATH = "$env:USERPROFILE\.blood\bin;C:\Program Files\LLVM\bin;$env:PATH"
# The linker fails on very long paths, so build in a short folder and copy the result back.
$work = "$env:USERPROFILE\.blood-work\cv1"
New-Item -ItemType Directory -Force $work | Out-Null
Remove-Item "$work\*.blood" -ErrorAction SilentlyContinue
Copy-Item "$root\src\*.blood", "$root\platform\windows\*.blood" $work
Push-Location $work
try {
    cmd /c "blood pkg lock 2>&1"
    cmd /c "blood build -o converter.exe 2>&1"
    if ($LASTEXITCODE -ne 0) { throw "build failed" }
    # Mark the exe as a windowed app so double-clicking it opens no console
    # (PE optional header, Subsystem field: 3 = console, 2 = windows).
    $exe = [IO.File]::ReadAllBytes("$work\converter.exe")
    $at = [BitConverter]::ToInt32($exe, 0x3C) + 24 + 68
    if ($exe[$at] -ne 3) { throw "unexpected PE subsystem $($exe[$at])" }
    $exe[$at] = 2
    [IO.File]::WriteAllBytes("$work\converter.exe", $exe)
    # Give the program its icon and its name in Explorer's Properties.
    & "$root\packaging\windows\brand.ps1" -Exe "$work\converter.exe"
    New-Item -ItemType Directory -Force "$root\dist" | Out-Null
    Copy-Item converter.exe "$root\dist"
    Get-ChildItem *.dll -ErrorAction SilentlyContinue | Copy-Item -Destination "$root\dist"
} finally { Pop-Location }
