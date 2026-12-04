"""Check the unpacked installer payload without using the user's printer settings."""
import subprocess
import sys
from pathlib import Path


release = Path(__file__).resolve().parents[1] / "release"
if sys.platform == "darwin":
    app, = release.glob("mac*/Bambu Recordings.app")
    executable = app / "Contents" / "MacOS" / "Bambu Recordings"
    ffmpeg = app / "Contents" / "Resources" / "runtime" / "ffmpeg"
elif sys.platform == "win32":
    app = release / "win-unpacked"
    executable = app / "Bambu Recordings.exe"
    ffmpeg = app / "resources" / "runtime" / "ffmpeg.exe"
else:
    raise SystemExit("The desktop installers target macOS and Windows.")

subprocess.run([str(ffmpeg), "-version"], check=True, timeout=10)
subprocess.run([str(executable), "--smoke-test"], check=True, timeout=45)
print("The packaged app opened and its bundled worker and FFmpeg responded.")
