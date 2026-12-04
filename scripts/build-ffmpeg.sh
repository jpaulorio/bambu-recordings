#!/usr/bin/env bash
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
version=8.1.4
checksum=8155bdaf6640bfcec206d543a152832d1737a225eb64edf7d9e4f912f0f04bac
scratch="$(mktemp -d)"
trap 'rm -rf -- "$scratch"' EXIT
archive="${1:-$scratch/ffmpeg-$version.tar.xz}"
mkdir -p -- "$(dirname -- "$archive")" "$root/.desktop-runtime"
if [[ ! -f "$archive" ]]; then
  curl -fsSL --retry 3 "https://ffmpeg.org/releases/ffmpeg-$version.tar.xz" -o "$archive"
fi
if command -v sha256sum >/dev/null; then
  actual="$(sha256sum "$archive" | cut -d ' ' -f 1)"
else
  actual="$(shasum -a 256 "$archive" | cut -d ' ' -f 1)"
fi
if [[ "$actual" != "$checksum" ]]; then
  printf 'FFmpeg source checksum did not match.\n' >&2
  exit 1
fi

tar -xJf "$archive" -C "$scratch"
mkdir "$scratch/build"
cd "$scratch/build"
case "$(uname -s)" in
  MINGW*|MSYS*|UCRT*) set -- --target-os=mingw32 --arch=x86_64 --cc=gcc --extra-ldflags=-static; suffix=.exe ;;
  *) set --; suffix= ;;
esac
"$scratch/ffmpeg-$version/configure" "$@" \
  --disable-autodetect --disable-debug --disable-doc --disable-network \
  --disable-x86asm --disable-ffplay --disable-ffprobe --disable-everything \
  --enable-protocol=file --enable-demuxer=concat,mov --enable-muxer=mp4 \
  --enable-parser=aac,h264,hevc \
  --enable-bsf=aac_adtstoasc,extract_extradata,h264_mp4toannexb,hevc_mp4toannexb
make -j "${BAMBU_FFMPEG_BUILD_JOBS:-4}" ffmpeg"$suffix"
cp ffmpeg"$suffix" "$root/.desktop-runtime/"
cp "$scratch/ffmpeg-$version/COPYING.LGPLv2.1" "$root/.desktop-runtime/LICENSE-FFmpeg.txt"
./ffmpeg"$suffix" -version | head -n 3
