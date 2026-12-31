# CV-1 Converter

A desktop file converter that looks and behaves like a small machine: feed it
files, choose a format, press the orange button. Written entirely in
[Blood](https://github.com/anomalyco/blood).

- 60 source formats: data, documents, images, audio, video, subtitles and archives
- Each file can have its own output format, or set them all at once
- Join pictures or documents into one file, or zip everything
- Quality, size and turn dials for pictures and media
- A history of what was converted, and keyboard shortcuts for everything

## Download

Get the file for your system from the **Releases** page.

| System | File | How to start |
|---|---|---|
| Windows 10/11 (x86-64) | `CV1-Converter-windows-x86_64.zip` | Unzip, then run `converter.exe`, or `install.ps1` for shortcuts |
| Linux (x86-64) | `CV1-Converter-x86_64.AppImage` | `chmod +x CV1-Converter-x86_64.AppImage`, then run it |
| macOS 15+ (Apple Silicon) | `CV1-Converter-macos-arm64.zip` | Unzip and move the app to Applications |

The macOS app is not notarised by Apple. The first time, macOS will refuse to open
it: go to **System Settings, Privacy & Security** and choose **Open Anyway**.

### What your system needs

Every system needs `ffmpeg` on the PATH for audio, video and AVIF. Everything else
works without it. Writing AVIF needs ffmpeg 5 or newer.

**Linux.** The AppImage is for desktop distributions built on glibc 2.35 or newer
(Ubuntu 22.04, Debian 12, Fedora 36, Arch, openSUSE Tumbleweed and later). It does
**not** run on musl systems such as Alpine. It also needs:

- a working Vulkan driver (`mesa-vulkan-drivers` or your GPU vendor's)
- a processor with AVX2 (Intel Haswell, AMD Zen or newer)
- `zenity` or `kdialog` for the Open dialogs
- `wl-clipboard` or `xclip` for PASTE
- `libarchive-tools` (`bsdtar`) to read 7z and RAR

If AppImages will not start, install FUSE 2, or run with
`APPIMAGE_EXTRACT_AND_RUN=1`.

### Differences between systems

| | Windows | Linux | macOS |
|---|---|---|---|
| Drop files onto the window | yes | not yet | not yet |
| Window fixed to the machine's size | yes | no | no |
| Paste, dialogs, sounds, history | yes | yes | yes |

Without drag and drop, use **FILES**, **FOLDER** or **PASTE**, or pass files on the
command line.

## Command line

```sh
converter photo.png jpg      # convert one file
converter a.png b.png        # open the window with these files
```

## Building

Install [Blood 0.0.28](https://github.com/anomalyco/blood/releases), then:

```sh
sh scripts/build-unix.sh             # Linux and macOS
python3 tests/test-all.py dist/converter
```

```powershell
.\scripts\build-windows.ps1          # Windows, with LLVM and MSVC Build Tools
```

Linux also needs Clang 19, `wgpu-native` v29 in `/usr/local` and the Wayland, XCB,
xkbcommon, FreeType, HarfBuzz and Fontconfig development packages; the exact list
is in [the workflow](.github/workflows/release.yml).

## Layout

| Path | What is in it |
|---|---|
| `src/` | The app: screens, animation, sound and every converter |
| `platform/windows/` | Win32 calls: window, dialogs, drop, sounds |
| `platform/unix/` | Linux and macOS, through the programs those systems ship |
| `packaging/` | AppImage, macOS bundle and Windows details |
| `.github/workflows/` | Builds all three and publishes a release for each tag |

## Releasing

Push a tag:

```sh
git tag v0.1.0
git push origin v0.1.0
```
