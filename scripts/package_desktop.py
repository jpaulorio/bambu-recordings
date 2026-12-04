"""Prepare native Bun and Python executables for electron-builder."""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def main():
    root = Path(__file__).resolve().parents[1]
    runtime = root / ".desktop-runtime"
    suffix = ".exe" if sys.platform == "win32" else ""
    bun = shutil.which("bun")
    if not bun:
        raise SystemExit("Install Bun before preparing the desktop runtime.")
    ffmpeg = runtime / ("ffmpeg" + suffix)
    if not ffmpeg.is_file():
        raise SystemExit("Build FFmpeg with scripts/build-ffmpeg.sh first.")
    subprocess.run([str(ffmpeg), "-version"], check=True)
    bun_version = subprocess.check_output([bun, "--version"], text=True).strip()
    shutil.copy2(bun, runtime / ("bun" + suffix))

    python_version = ".".join(map(str, sys.version_info[:3]))
    for name, url in (
        ("LICENSE-Bun.md", f"https://raw.githubusercontent.com/oven-sh/bun/bun-v{bun_version}/LICENSE.md"),
        ("LICENSE-Python.txt", f"https://raw.githubusercontent.com/python/cpython/v{python_version}/LICENSE"),
    ):
        subprocess.run(["curl", "-fsSL", "--retry", "3", url, "-o", str(runtime / name)], check=True)

    for dependency in ("react", "react-dom", "lucide-react"):
        shutil.copy2(root / "node_modules" / dependency / "LICENSE", runtime / f"LICENSE-{dependency}.txt")

    with tempfile.TemporaryDirectory(prefix="bambu-pyinstaller-") as temporary:
        build = Path(temporary)
        subprocess.run(
            [sys.executable, "-m", "PyInstaller", "--clean", "--noconfirm", "--onedir",
             "--name", "h2c-worker", "--distpath", str(runtime), "--workpath",
             str(build / "work"), "--specpath", str(build), "--collect-data", "tzdata",
             str(root / "python" / "worker.py")],
            check=True,
        )


if __name__ == "__main__":
    main()
