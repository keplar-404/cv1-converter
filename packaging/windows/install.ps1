# Installs Converter for the current user. No administrator rights needed.
#   install.ps1             install, or update an existing install
#   install.ps1 -Uninstall  remove the program and its shortcuts
param([switch]$Uninstall)
$ErrorActionPreference = "Stop"

$home_ = Join-Path $env:USERPROFILE "FileConverter"
$links = @(
    (Join-Path ([Environment]::GetFolderPath("Desktop")) "Converter.lnk"),
    (Join-Path ([Environment]::GetFolderPath("Programs")) "Converter.lnk"),
    (Join-Path ([Environment]::GetFolderPath("SendTo")) "Converter.lnk")
)

if ($Uninstall) {
    $links | Where-Object { Test-Path -LiteralPath $_ } | Remove-Item
    foreach ($f in "converter.exe", "converter.ico") {
        $path = Join-Path $home_ $f
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
    }
    if ((Test-Path $home_) -and -not (Get-ChildItem $home_)) { Remove-Item $home_ }
    "Converter removed."
    return
}

New-Item -ItemType Directory -Force $home_ | Out-Null
Copy-Item (Join-Path $PSScriptRoot "converter.exe"), (Join-Path $PSScriptRoot "converter.ico") $home_

$shell = New-Object -ComObject WScript.Shell
foreach ($path in $links) {
    $link = $shell.CreateShortcut($path)
    $link.TargetPath = Join-Path $home_ "converter.exe"
    $link.WorkingDirectory = $home_
    $link.IconLocation = Join-Path $home_ "converter.ico"
    $link.Description = "Convert files into other formats"
    # One global key, on the Start menu entry: Ctrl+Alt+C opens Converter from anywhere.
    if ($path -like "*\Programs\*") { $link.Hotkey = "Ctrl+Alt+C" }
    $link.Save()
}
"Installed in $home_"
$links
