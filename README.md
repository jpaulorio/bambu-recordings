# Bambu Recordings

A local camera recording manager for Bambu printers. Browse camera recordings as **estimated print-job sessions**, select several jobs, and download each as a single merged MP4.

Use the **desktop app**, the local web app, or the keyboard-driven terminal program. All three use the same local printer connection, recording grouping, and video merging.

## Printer compatibility

The desktop, web, and terminal apps have been tested with a **Bambu H2C**. Other Bambu models may work if their firmware exposes MP4 camera recordings over the same local FTPS interface. The default port is `990` and the default recordings folder on the printer is `/ipcam`.

If you try another model, share your printer model, firmware version, operating system, and app edition and version. Include which steps worked or failed, such as connecting, listing recordings, downloading, merging, or playback. [Report printer compatibility on GitHub](https://github.com/jpaulorio/bambu-recordings/issues/new).

## What it does

- Connects directly to your printer over implicit FTPS (port 990).
- Lists MP4 video recordings only, excluding thumbnails and camera index files.
- Groups consecutive chunks into sessions. A gap longer than 20 minutes between chunk starts creates a new entry; the threshold is configurable.
- Downloads multiple selected sessions sequentially, then merges each session’s chunks chronologically using FFmpeg stream copying, without re-encoding.
- Shows overall download percentage, downloaded bytes, transfer speed, and estimated time remaining. Merging is a separate stage with an indeterminate indicator; download ETA does not include merging.
- Retains successfully downloaded chunks after a failure or cancellation for retry. Removes temporary chunks after successful merging. Original printer files and existing local videos are preserved.
- Defaults to Eastern Time (`America/New_York`), with automatic EST/EDT changes.
- Includes a video library and an in-app player with seeking and a browser-download option.

**Sessions are estimates, not verified print jobs.** The camera directory does not provide job names or IDs. Back-to-back prints can share a session; long interruptions can split one. Times shown are the first and last **chunk starts**, not the exact end of a print. An ongoing recording may change while downloading; refresh and retry after it stops.

## Install the desktop app

Download the matching installer from [GitHub Releases](https://github.com/jpaulorio/bambu-recordings/releases/latest). The installer includes Bun, Python, and FFmpeg.

| Computer | Installer | Install |
| --- | --- | --- |
| Mac with Apple Silicon, macOS 13 or later | `Bambu-Recordings-*-mac-arm64.dmg` | Open the disk image and drag **Bambu Recordings** to **Applications**. |
| Intel Mac, macOS 13 or later | `Bambu-Recordings-*-mac-x64.dmg` | Open the disk image and drag **Bambu Recordings** to **Applications**. |
| 64-bit Windows 10 or 11 | `Bambu-Recordings-*-windows-x64.exe` | Run the installer, then open **Bambu Recordings** from Start. |

The Windows installer is unsigned and may show a Microsoft Defender SmartScreen prompt. Release assets include SHA-256 checksums. The matching FFmpeg source archive is provided for redistribution and rebuilding.

### macOS first launch

The Mac app is ad hoc signed. If macOS displays **“Bambu Recordings” Not Opened** because Apple could not verify the app, follow these steps for the copy you downloaded from this repository’s GitHub Releases.

1. In Finder, open **Applications** and double-click **Bambu Recordings**.
2. When the warning appears, click **Done**.

   ![The Bambu Recordings Not Opened warning with a Done button](docs/images/macos-first-launch-warning.png)

3. Open **System Settings → Privacy & Security** and scroll down to **Security**.
4. Next to the message about Bambu Recordings, click **Open Anyway**.

   ![The Open Anyway button next to the Bambu Recordings warning in Privacy & Security](docs/images/macos-privacy-security.png)

5. In the confirmation dialog, click **Open Anyway** again and authenticate if prompted.

   ![The Bambu Recordings confirmation dialog with the Open Anyway button](docs/images/macos-open-anyway-confirmation.png)

If **Open Anyway** is missing, try opening the app again and return immediately to **Privacy & Security**. macOS saves the exception for this app. [Apple’s first-launch instructions](https://support.apple.com/en-us/102445)

## Install the web app from source

Clone the repository and open the project directory.

```sh
git clone https://github.com/jpaulorio/bambu-recordings.git
cd bambu-recordings
```

**macOS and Linux**

```sh
bash scripts/install.sh
./scripts/start.sh
```

**Windows**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/install.ps1
bun run start
```

The installers set up Bun and Python if needed, create the project’s Python environment, install FFmpeg and the JavaScript packages, validate the runtimes and timezone data, check TypeScript, and build the web app. Open a new terminal if you just installed Bun on Windows and the command is unavailable in your current session.

On macOS and Linux, the installer also creates `bambu-recordings-web` and `bambu-recordings-cli` in `~/.local/bin`. Run the web launcher directly or add that directory to your shell’s `PATH`.

## Before you print

To record a print on the Bambu H2C, complete these steps before starting the job.

1. Plug a **USB flash drive** into the printer and leave it connected during the print.
2. Enable camera recording in the Bambu app you use to start the print. In **Bambu Studio**, open **Device → Camera**, click the camera settings icon, and turn on **Allow Live View Camera Recording**.
3. Confirm **External Storage** shows **Installed**, then start the print. The printer saves the camera clips to the USB drive while it prints.

![Bambu Studio camera settings showing Allow Live View Camera Recording enabled and External Storage marked Installed](docs/images/bambu-studio-camera-recording.png)

## Use Bambu Recordings

Open the desktop app, or visit [http://127.0.0.1:3210](http://127.0.0.1:3210) after starting the web app. Connect the computer to the printer’s local network or a VPN that reaches it. Keep the desktop app or web server running while the download queue is active.

### Settings

Enter the printer IP and LAN access code from the printer’s **Settings → Network / LAN Only** screen. New setups save to **Bambu Recordings** in your home folder. To use a different location, enter an absolute path. Save, then choose **Test saved connection**. You can also set the FTPS port, session gap, display timezone, remote camera directory, and filename timezone offset.

A blank access-code field preserves the existing code. Changing printers requires supplying that printer’s code. Settings changes are blocked while downloads are queued/running, so one queue always uses one printer configuration.

### Recordings

Refresh the printer’s video list, search by date/time, and check the sessions you want. Each row uses the printer’s JPEG from the latest clip with a preview. Select all is supported. Click **Download & merge** above or below the list to queue the selected sessions. Allow about twice the selected video size in free space for temporary chunks and the merged file.

### Downloads

Each job shows its state: queued, downloading, merging, complete, failed, cancelled, or interrupted. Downloading shows job-wide percentage, bytes, speed, and ETA, refreshed about once per second. Completed cached chunks count toward progress but are excluded from speed calculations.

Jobs run sequentially to limit printer connections and disk usage. Cancel a waiting or running job without cancelling other jobs. Retry refreshes the printer snapshot and reuses completed cached chunks when the recording files are unchanged. After a server restart, unfinished entries are marked interrupted. Completed entries stay in Downloads if the MP4 is moved or deleted, and the page marks the file as unavailable.

The final file is named `job_DATE_TIME_TIMEZONE_ID.mp4`. If that name already exists, identical merged content is skipped; different content gets a numbered filename.

### Videos

Lists MP4 files in the configured download folder (non-recursive; symlinks are ignored). New merged videos appear when jobs complete; **Refresh** also picks up existing MP4s. Click **Play video** to open the built-in player. Standard controls support play/pause, volume, seeking, and fullscreen. **Download video** saves a copy through the browser.

The backend supports HTTP byte ranges so large videos can be sought without downloading the entire file. Playback uses the original codec: browser/OS codec support varies, particularly for HEVC/H.265. If a browser cannot play a file, download it and use a compatible player such as VLC. The app does not transcode it.

## Use the terminal program

For first-time setup without the browser:

```bash
bambu-recordings-cli --configure
```

This saves the printer IP, access code, and download folder in the same private settings file used by the web app.

Then run:

```bash
bambu-recordings-cli
```

On an interactive terminal:

| Key                     | Action                          |
| ----------------------- | ------------------------------- |
| ↑ / ↓                   | Move between sessions           |
| Space                   | Select / deselect               |
| ← / → or Page Up / Down | Move between pages              |
| Home / End              | First / last entry              |
| a                       | Select all                      |
| c                       | Clear selections                |
| Enter                   | Continue with selected sessions |
| q or Escape             | Cancel                          |

Choose the download folder and confirm. Every selected session downloads and merges into its own MP4. The terminal shows job-wide percentage, bytes, speed, and remaining download time, followed by the merging stage. A numbered selector is used when curses or an interactive terminal is unavailable.

```bash
bambu-recordings-cli --test-connection       # TLS, login, encrypted listing; no downloads
bambu-recordings-cli --all                   # Queue all sessions; still asks for folder and confirmation
bambu-recordings-cli --session-gap 10         # Start a new estimated session after a 10-minute gap
bambu-recordings-cli --host 192.168.1.50      # Override printer; prompts for its code if host differs
bambu-recordings-cli --remote-dir /ipcam      # Camera folder (default)
bambu-recordings-cli --active                # Try active FTP data connections if passive fails
bambu-recordings-cli --help
```

The terminal program can run directly without installing Bun or the web app:

```bash
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python python/h2c_recordings.py --configure
.venv/bin/python python/h2c_recordings.py
```

## How it works

```text
React UI → Bun HTTP API → Python JSON-line worker → implicit FTPS printer
               │                    │
        sequential queue       cached MP4 chunks
               │                    ↓
        progress polling       FFmpeg concat → merged MP4
               │                    ↓
               └────────── video library + ranged playback
```

The Bun backend serves React, validates local API requests, manages/persists the multi-job queue, streams completed videos, and launches the Python worker. The Python code handles TLS session reuse on FTPS data connections, MLSD or Unix LIST fallback, video filtering, session grouping, downloads, and FFmpeg merging. Credentials are passed to no command-line arguments; the worker reads them from private local settings.

FTP `modify` timestamps are UTC. The tested H2C writes recording filename timestamps in UTC+8; this app converts filename times from that offset and FTP times from UTC into the selected display timezone. Change the filename offset under Advanced settings if your printer behaves differently.

Printer certificates are self-signed, so TLS encrypts traffic but certificate identity verification is disabled. Use this app on a trusted local network. The backend binds **127.0.0.1 only**, rejects unrelated Host/Origin headers, and requires JSON for mutating API requests. It is a single-user local application, not an internet-facing or multi-user service. Do not expose its port publicly.

The access code is stored in plain text in your local settings file. macOS and Linux give that file owner-only permissions. Windows stores it in your user profile. The app sends only access-code status to the interface. The desktop app starts its own loopback server on a temporary port and authenticates its requests to that server.

## Local files and configuration

| Location                                                                                            | Purpose                                                               |
| --------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------- |
| `~/Library/Application Support/Bambu Recordings/settings.json` (macOS)                                | Shared printer settings and credentials                               |
| `$XDG_CONFIG_HOME/bambu-recordings/settings.json` or `~/.config/bambu-recordings/settings.json` (Linux) | Shared printer settings and credentials                               |
| `%APPDATA%\Bambu Recordings\settings.json` (Windows) | Shared printer settings and credentials |
| `.data/queue.json`                                                                                  | Local download queue/history; ignored by Git                          |
| Selected download folder                                                                            | Finished MP4 videos                                                   |
| `<download folder>/.h2c-parts/`                                                                     | Temporary chunks retained for retries; cleaned per successful session |

The renamed app reads your previous H2C Recordings settings when there is no new settings file. Saved download folders are retained. The desktop app keeps its own queue in its application data folder. All editions show finished videos from the configured download folder.

Environment overrides:

```bash
PORT=3211 bambu-recordings-web
H2C_CONFIG_FILE=/absolute/private/settings.json bambu-recordings-web
H2C_DATA_DIR=/absolute/private/app-state bambu-recordings-web
H2C_PYTHON=/absolute/path/to/python3 bambu-recordings-web
```

`H2C_CONFIG_FILE` also applies to `h2c`. Do not put credentials in environment example files or commit private settings.

## Development and tests

```bash
bun install --frozen-lockfile
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
bun run dev                 # local server with hot reload
bun run check               # TypeScript
bun test                    # queue sequencing/cancellation and HTTP ranges
bun run test:python         # FTPS parsing, grouping, download safety, merge integration, settings
bun run build               # builds the Bun server and React assets in dist/
```

The standard tests are offline: they do not require a printer or use its credentials. Merge tests generate small real MP4 files and verify FFmpeg output. Browser/API verification can use the optional synthetic FTPS fixture described in `tests/README.md`.

## Troubleshooting

- **Cannot connect:** check IP, LAN access code, port 990, local network/VPN route, and printer firmware restrictions. Test the saved connection in Settings or run `bambu-recordings-cli --test-connection`.
- **Recording changed or disappeared:** the camera may still be writing, or older recordings may have rotated off the drive. Refresh and select the updated session after recording stops.
- **Not enough disk space:** free approximately twice that session’s listed size. Retry chunks are under `.h2c-parts`; remove that hidden folder manually only when no downloads are running if you want to discard cached progress.
- **Merge failed:** completed chunks are retained. Check FFmpeg installation and available space, then retry. Inputs need compatible codecs/parameters for lossless stream copying.
- **Video will not play:** try another browser or download it and use VLC. Browser codec support is independent of whether a merged file is valid.
- **Port already in use:** stop the other app instance or choose another `PORT`.
- **Installer cannot create venv:** install Python’s venv/pip components for your OS and rerun the installer.

This is an independent utility, not an official Bambu Lab application. Compatibility was checked against one H2C printer; other models and firmware may differ.

### Desktop builds

The [Desktop installers workflow](.github/workflows/desktop-release.yml) builds and smoke-tests each native installer before publishing a release. For a new release, update the version in `desktop/package.json` and its lockfile, then run the workflow from the target branch.

To build locally on macOS, install the source web dependencies first, then run the desktop build steps below. On Windows, run the FFmpeg build step in an MSYS2 UCRT64 shell with GCC and Make. Run the remaining packaging steps in the native shell.

```sh
bash scripts/build-ffmpeg.sh
python3 -m pip install -r requirements-desktop.txt
python3 scripts/package_desktop.py
cd desktop
bun install --frozen-lockfile
bun run package
```

The installers appear in `release/`. The FFmpeg build script compiles a separate LGPL binary for MP4 remuxing from the pinned upstream source. Release assets include the matching source archive. [FFmpeg licensing](https://ffmpeg.org/legal.html)

## License

The Bambu Recordings project code is source-available for noncommercial use, modification, and redistribution under the terms of the license. [PolyForm Noncommercial License 1.0.0](LICENSE)

Include the required attribution and either the license text or its official URL when distributing a fork or any copy of the project code, including excerpts. The notice credits JP (jpaulorio) and links to this repository. [Required attribution](NOTICE), [official license URL](https://polyformproject.org/licenses/noncommercial/1.0.0)

Third-party components are distributed under their own licenses.
