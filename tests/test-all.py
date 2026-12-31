"""Run the converter on a sample of every source format, into every target it offers.

usage: python test-all.py path/to/converter
"""
import lzma, os, shutil, subprocess, sys, tarfile, tempfile, zipfile

exe = os.path.abspath(sys.argv[1])
work = tempfile.mkdtemp(prefix="convtest-")
samples = {}

DATA = ["json", "jsonl", "yaml", "toml", "csv", "tsv", "xml", "msgpack", "cbor", "xlsx", "ods"]
DOCS = ["md", "html", "txt", "pdf", "epub", "docx", "odt", "rtf"]
DOC_IN = DOCS + ["pptx"]
SUBS = ["srt", "vtt", "ass"]
IMAGES = ["png", "jpg", "webp", "gif", "bmp", "tga", "tiff", "qoi", "ppm", "ico", "avif"]
ARCHIVES = ["zip", "tar", "tar.gz", "tar.zst", "tar.br", "tar.lz4"]
SINGLE = ["gz", "zst", "br", "lz4"]
AUDIO = ["mp3", "wav", "flac", "ogg", "opus", "m4a", "aac"]
VIDEO = ["mp4", "mkv", "webm", "mov", "avi"]

passed, failed = 0, []

# ffmpeg older than 5 cannot write AVIF at all (Ubuntu 22.04 ships 4.4).
if " avif " not in subprocess.run(["ffmpeg", "-hide_banner", "-muxers"], capture_output=True, text=True).stdout:
    print("skipping AVIF: this ffmpeg cannot write it")
    IMAGES.remove("avif")


def targets(src):
    """Mirror of formats.blood `targets`."""
    t = []
    if src in DATA: t = DATA + DOCS
    elif src in DOC_IN: t = DOCS
    elif src in IMAGES or src == "svg": t = IMAGES + ["pdf"]
    elif src in AUDIO: t = AUDIO
    elif src in VIDEO: t = VIDEO + AUDIO + ["gif", "png", "jpg"]
    elif src in SUBS: t = SUBS
    if src == "gif": t = t + ["mp4", "webm"]
    if src in ARCHIVES + ["tar.xz", "7z"]: t = t + ARCHIVES
    elif src in SINGLE + ["xz"]: t = t + ["unpacked"]
    else: t = t + ["zip", "tar.gz"] + SINGLE
    return list(dict.fromkeys(x for x in t if x != src))


def convert(path, target):
    """Run one conversion in its own folder; returns the new file or None."""
    d = tempfile.mkdtemp(dir=work)
    src = os.path.join(d, os.path.basename(path))
    shutil.copy(path, src)
    r = subprocess.run([exe, src, target], capture_output=True, text=True, errors="replace", timeout=120)
    made = [f for f in os.listdir(d) if f != os.path.basename(path)]
    if r.returncode == 0 and made and os.path.getsize(os.path.join(d, made[0])) > 0:
        return os.path.join(d, made[0]), ""
    return None, (r.stderr.strip() or f"exit {r.returncode}")[:160]


def write(name, content):
    p = os.path.join(work, name)
    with open(p, "w", newline="\n") as f:
        f.write(content)
    return p


def derive(src_path, fmt):
    made, err = convert(src_path, fmt)
    if not made:
        sys.exit(f"cannot make a {fmt} sample: {err}")
    p = os.path.join(work, "sample." + fmt)
    shutil.copy(made, p)
    return p


samples["json"] = write("sample.json", '[{"name":"Ada","age":36,"tags":"a, b"},{"name":"Linus","age":12,"tags":"c"}]')
for f in DATA[1:]:
    samples[f] = derive(samples["json"], f)
samples["md"] = write("sample.md", "# Title\n\nHello **world**.\n\n- one\n- two\n")
for f in DOCS[1:]:
    samples[f] = derive(samples["md"], f)
pptx = os.path.join(work, "sample.pptx")
with zipfile.ZipFile(pptx, "w") as z:
    z.writestr("ppt/slides/slide1.xml", '<p:sld xmlns:p="p" xmlns:a="a"><a:p><a:r><a:t>Slide text</a:t></a:r></a:p></p:sld>')
samples["pptx"] = pptx
samples["srt"] = write("sample.srt", "1\n00:00:00,000 --> 00:00:01,000\nHello\n")
for f in SUBS[1:]:
    samples[f] = derive(samples["srt"], f)
samples["xz"] = os.path.join(work, "sample.xz")
with lzma.open(samples["xz"], "wb") as f:
    f.write(b"hello hello hello")
samples["tar.xz"] = os.path.join(work, "sample.tar.xz")
with tarfile.open(samples["tar.xz"], "w:xz") as t:
    t.add(samples["md"], "sample.md")
samples["7z"] = os.path.join(work, "sample.7z")
# Any libarchive tar can write the 7z sample.
tar = os.path.join(os.environ["SystemRoot"], "System32", "tar.exe") if os.name == "nt" else shutil.which("bsdtar") or "/usr/bin/tar"
subprocess.run([tar, "-a", "-cf", samples["7z"], "-C", work, "sample.md"], check=True)
samples["svg"] = write("sample.svg", '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="48"><rect width="64" height="48" fill="teal"/><circle cx="32" cy="24" r="16" fill="gold"/></svg>')
for f in IMAGES:
    samples[f] = derive(samples["svg"], f)
for f in ARCHIVES:
    samples[f] = derive(samples["md"], f) if f in ("zip", "tar.gz") else derive(samples["zip"], f)
for f in SINGLE:
    samples[f] = derive(samples["md"], f)
for fmt, args in [("wav", ["-f", "lavfi", "-i", "sine=duration=1"]),
                  ("mp4", ["-f", "lavfi", "-i", "testsrc=duration=1:size=128x96:rate=10",
                           "-f", "lavfi", "-i", "sine=duration=1", "-shortest", "-pix_fmt", "yuv420p"])]:
    p = os.path.join(work, "sample." + fmt)
    subprocess.run(["ffmpeg", "-v", "error", "-y", *args, p], check=True)
    samples[fmt] = p
for f in AUDIO:
    if f != "wav": samples[f] = derive(samples["wav"], f)
for f in VIDEO:
    if f != "mp4": samples[f] = derive(samples["mp4"], f)

for src, path in samples.items():
    for target in targets(src):
        made, err = convert(path, target)
        if made:
            passed += 1
        else:
            failed.append((src, target, err))

print(f"{len(samples)} source formats, {passed + len(failed)} conversions: {passed} ok, {len(failed)} failed")
for src, target, err in failed:
    print(f"  {src} -> {target}: {err}")
shutil.rmtree(work, ignore_errors=True)
sys.exit(1 if failed else 0)
