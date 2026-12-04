const { app, BrowserWindow, dialog, session } = require("electron");
const { spawn } = require("node:child_process");
const { randomBytes } = require("node:crypto");
const { appendFileSync } = require("node:fs");
const { homedir } = require("node:os");
const { join, resolve } = require("node:path");
const { createInterface } = require("node:readline");

const smokeDirectory = process.env.BAMBU_DESKTOP_SMOKE_DIR;
const smokeTest = Boolean(smokeDirectory);
const desktopToken = randomBytes(32).toString("hex");
let backend;
let window;
let quitting = false;
let exitCode = 0;

app.setName("Bambu Recordings");
if (smokeDirectory) {
  app.setPath("userData", smokeDirectory);
  app.disableHardwareAcceleration();
}

function reportSmoke(message) {
  if (smokeDirectory)
    appendFileSync(join(smokeDirectory, "smoke.log"), message + "\n");
}

function startBackend() {
  const source = resolve(__dirname, "..");
  const web = app.isPackaged
    ? join(process.resourcesPath, "web")
    : join(source, "dist");
  const runtime = app.isPackaged
    ? join(process.resourcesPath, "runtime")
    : join(source, ".desktop-runtime");
  const executable = (name) =>
    process.platform === "win32" ? name + ".exe" : name;
  const child = spawn(join(runtime, executable("bun")), ["server.js"], {
    cwd: web,
    windowsHide: true,
    env: {
      ...process.env,
      PORT: "0",
      H2C_DESKTOP_TOKEN: desktopToken,
      H2C_DATA_DIR: join(app.getPath("userData"), "queue"),
      H2C_BUNDLED_WORKER: join(runtime, "h2c-worker", executable("h2c-worker")),
      H2C_FFMPEG: join(runtime, executable("ffmpeg")),
      ...(smokeDirectory && {
        H2C_CONFIG_FILE: join(smokeDirectory, "settings.json"),
      }),
    },
    stdio: ["pipe", "pipe", "pipe"],
  });
  backend = child;
  return new Promise((resolve, reject) => {
    let ready = false;
    let diagnostics = "";
    const timeout = setTimeout(
      () => reject(new Error("The recording service took too long to start.")),
      20000,
    );
    child.stderr.on("data", (chunk) => {
      diagnostics = (diagnostics + chunk).slice(-1500);
    });
    child.stdin.on("error", () => {});
    child.once("error", (error) => {
      clearTimeout(timeout);
      reject(error);
    });
    child.once("close", (code) => {
      clearTimeout(timeout);
      backend = undefined;
      if (quitting) {
        app.exit(exitCode);
      } else {
        const error = new Error(
          diagnostics.trim() || "The recording service stopped (" + code + ").",
        );
        if (ready) fail(error);
        else reject(error);
      }
    });
    const lines = createInterface({ input: child.stdout });
    lines.on("line", (line) => {
      const port = line.match(
        /^Bambu Recordings → http:\/\/127\.0\.0\.1:(\d+)$/,
      )?.[1];
      if (!ready && port) {
        ready = true;
        clearTimeout(timeout);
        reportSmoke("Bundled recording service started");
        resolve("http://127.0.0.1:" + port);
      }
    });
  });
}

function fail(error) {
  if (quitting) return;
  exitCode = 1;
  if (smokeTest) reportSmoke(error.stack || error.message);
  else dialog.showErrorBox("Bambu Recordings", error.message);
  app.quit();
}

async function openWindow(origin) {
  if (window) {
    if (window.isMinimized()) window.restore();
    window.focus();
    return;
  }
  const appSession = session.fromPartition("bambu-desktop");
  appSession.setPermissionRequestHandler((_contents, _permission, callback) =>
    callback(false),
  );
  appSession.webRequest.onBeforeSendHeaders(
    { urls: ["http://127.0.0.1/*"] },
    (details, callback) => {
      const headers = details.requestHeaders;
      if (new URL(details.url).origin === origin)
        headers["X-Bambu-Desktop-Token"] = desktopToken;
      callback({ requestHeaders: headers });
    },
  );
  window = new BrowserWindow({
    width: 1180,
    height: 820,
    minWidth: 420,
    minHeight: 540,
    show: false,
    backgroundColor: "#f6f5f1",
    webPreferences: {
      session: appSession,
      nodeIntegration: false,
      contextIsolation: true,
      sandbox: true,
      backgroundThrottling: !smokeTest,
    },
  });
  window.webContents.setWindowOpenHandler(() => ({ action: "deny" }));
  for (const event of ["will-navigate", "will-redirect"]) {
    window.webContents.on(event, (navigation, url) => {
      const target = navigation.url || url;
      if (!target || new URL(target).origin !== origin)
        navigation.preventDefault();
    });
  }
  window.once("closed", () => {
    window = undefined;
  });
  if (!smokeTest) window.once("ready-to-show", () => window?.show());
  await window.loadURL(origin);
  if (smokeTest) {
    reportSmoke("Desktop window loaded");
    const result = await window.webContents.executeJavaScript(
      'fetch("/api/settings").then(async (response) => ({ status: response.status, title: document.title, settings: await response.json() }))',
    );
    const untrusted = await fetch(origin + "/api/settings");
    if (
      result.status !== 200 ||
      result.title !== "Bambu Recordings" ||
      result.settings.downloadFolder !== join(homedir(), "Bambu Recordings") ||
      untrusted.status !== 403
    )
      throw new Error(
        "The packaged app did not serve the expected page and settings.",
      );
    reportSmoke("Packaged UI and worker passed");
    app.quit();
  }
}

if (!smokeTest && !app.requestSingleInstanceLock()) {
  app.quit();
} else {
  app.on("before-quit", (event) => {
    if (!backend) {
      if (exitCode) app.exit(exitCode);
      return;
    }
    event.preventDefault();
    if (quitting) return;
    quitting = true;
    backend.stdin.end();
    const child = backend;
    setTimeout(() => {
      child.kill();
      app.exit(exitCode);
    }, 3000).unref();
  });
  app.on("window-all-closed", () => app.quit());
  app.on("second-instance", () => {
    if (window?.isMinimized()) window.restore();
    window?.focus();
  });
  if (smokeTest)
    setTimeout(
      () => fail(new Error("Desktop smoke test timed out.")),
      30000,
    ).unref();
  app
    .whenReady()
    .then(() => {
      reportSmoke("Electron initialized");
      return startBackend();
    })
    .then(openWindow)
    .catch(fail);
}
