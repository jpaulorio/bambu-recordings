"""Check the unpacked installer payload without using the user's printer settings."""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


root = Path(__file__).resolve().parents[1]
release = root / "release"
if sys.platform == "darwin":
    app, = release.glob("mac*/Bambu Recordings.app")
    executable = app / "Contents" / "MacOS" / "Bambu Recordings"
    resources = app / "Contents" / "Resources"
    ffmpeg = resources / "runtime" / "ffmpeg"
elif sys.platform == "win32":
    app = release / "win-unpacked"
    executable = app / "Bambu Recordings.exe"
    resources = app / "resources"
    ffmpeg = resources / "runtime" / "ffmpeg.exe"
else:
    raise SystemExit("The desktop installers target macOS and Windows.")

for filename in ("LICENSE", "NOTICE"):
    packaged = resources / f"{filename}-Bambu-Recordings.txt"
    if packaged.read_bytes() != (root / filename).read_bytes():
        raise RuntimeError(f"Packaged {filename} differs from the project file.")

subprocess.run([str(ffmpeg), "-version"], check=True, timeout=10)
scratch = Path(tempfile.mkdtemp(prefix="bambu-smoke-"))
try:
    environment = dict(os.environ, BAMBU_DESKTOP_SMOKE_DIR=str(scratch))
    subprocess.run([str(executable)], env=environment, check=True, timeout=45)
    report = (scratch / "smoke.log").read_text(encoding="utf-8")
    if "Packaged UI and worker passed" not in report:
        raise RuntimeError("The packaged app exited before checking its UI and worker.")
finally:
    log = scratch / "smoke.log"
    if log.is_file():
        print(log.read_text(encoding="utf-8"), end="")
    shutil.rmtree(scratch, ignore_errors=True)
print("The packaged app opened and its bundled worker and FFmpeg responded.")
