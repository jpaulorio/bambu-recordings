"""Check that the web installer provisioned Python, timezone data, and FFmpeg."""
import subprocess
from zoneinfo import ZoneInfo

import imageio_ffmpeg

ZoneInfo.no_cache("America/New_York")
ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
subprocess.run([ffmpeg, "-version"], check=True, stdout=subprocess.DEVNULL)
print("Python, timezone data, and FFmpeg are ready.")
