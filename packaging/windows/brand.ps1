# Writes the icon and version details in converter.rc into a built exe.
param([Parameter(Mandatory)][string]$Exe)
$ErrorActionPreference = "Stop"
$rc = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\rc.exe" | Sort-Object FullName | Select-Object -Last 1
if (-not $rc) { throw "rc.exe from the Windows SDK was not found" }
$res = Join-Path (Split-Path $Exe) "converter.res"
Push-Location $PSScriptRoot
try { & $rc.FullName /nologo /fo $res converter.rc | Out-Null } finally { Pop-Location }
if ($LASTEXITCODE -ne 0) { throw "rc.exe failed" }

Add-Type @"
using System; using System.IO; using System.Runtime.InteropServices;
public static class Brand {
  [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] static extern IntPtr BeginUpdateResource(string file, bool deleteExisting);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool UpdateResource(IntPtr h, IntPtr type, IntPtr name, ushort language, byte[] data, uint size);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool EndUpdateResource(IntPtr h, bool discard);
  // A .res file is a list of (sizes, type, name, language, data) records on 4-byte boundaries.
  public static void Apply(string exe, string res) {
    byte[] b = File.ReadAllBytes(res);
    IntPtr h = BeginUpdateResource(exe, false);
    if (h == IntPtr.Zero) throw new IOException("cannot open " + exe);
    int at = 0;
    while (at + 32 <= b.Length) {
      int size = BitConverter.ToInt32(b, at), head = BitConverter.ToInt32(b, at + 4);
      if (size > 0) {
        if (BitConverter.ToUInt16(b, at + 8) != 0xFFFF || BitConverter.ToUInt16(b, at + 12) != 0xFFFF) throw new IOException("only numbered resources are supported");
        IntPtr type = (IntPtr)BitConverter.ToUInt16(b, at + 10), name = (IntPtr)BitConverter.ToUInt16(b, at + 14);
        ushort language = BitConverter.ToUInt16(b, at + 22);
        byte[] data = new byte[size];
        Array.Copy(b, at + head, data, 0, size);
        if (!UpdateResource(h, type, name, language, data, (uint)size)) throw new IOException("cannot add a resource");
      }
      at += (head + size + 3) & ~3;
    }
    if (!EndUpdateResource(h, false)) throw new IOException("cannot save " + exe);
  }
}
"@
[Brand]::Apply($Exe, $res)
