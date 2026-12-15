const { app, BrowserWindow, dialog, ipcMain, Menu } = require("electron");
const path = require("path");
const fs = require("fs");
const https = require("https");
const { spawn } = require("child_process");
const { rejectRel, rejectWritten, pageInside } = require("./security");

function findWikiRoot() {
  if (process.env.SSF2_WIKI && fs.existsSync(path.join(process.env.SSF2_WIKI, "_static", "index.html"))) {
    return path.resolve(process.env.SSF2_WIKI);
  }
  let dir = __dirname;
  for (let i = 0; i < 8; i++) {
    const candidate = path.join(dir, "wiki");
    if (fs.existsSync(path.join(candidate, "_static", "index.html"))) return candidate;
    const parent = path.dirname(dir);
    if (parent === dir) break;
    dir = parent;
  }
  return path.resolve(__dirname, "..");
}

const docsRoot = findWikiRoot();
const historyDir = path.join(docsRoot, "_history");
const imagesDir = path.join(docsRoot, "_images");
const iconPath = path.join(__dirname, "icon.ico");

app.setName("SSF2 Mod Manager Wiki");

function readAuthor() {
  const file = path.join(historyDir, "author.txt");
  return fs.existsSync(file) ? fs.readFileSync(file, "utf8").trim() : "";
}

function historyPath(file) {
  return path.join(historyDir, encodeURIComponent(file) + ".json");
}

function readRecord(file) {
  const p = historyPath(file);
  if (!fs.existsSync(p)) return { userMade: false, entries: [] };
  try {
    const data = JSON.parse(fs.readFileSync(p, "utf8"));
    if (Array.isArray(data)) return { userMade: false, entries: data };
    return { userMade: !!data.userMade, entries: Array.isArray(data.entries) ? data.entries : [] };
  } catch {
    return { userMade: false, entries: [] };
  }
}

function writeRecord(file, record) {
  fs.mkdirSync(historyDir, { recursive: true });
  fs.writeFileSync(historyPath(file), JSON.stringify({
    userMade: !!record.userMade,
    entries: record.entries || []
  }, null, 2));
}

function rebuild() {
  return new Promise((resolve, reject) => {
    const ps = spawn("powershell", [
      "-NoProfile", "-ExecutionPolicy", "Bypass",
      "-File", path.join(docsRoot, "_static", "build-docs.ps1")
    ], { cwd: docsRoot, windowsHide: true });
    let err = "";
    ps.stderr.on("data", (d) => { err += d; });
    ps.on("exit", (code) => {
      if (code === 0) resolve();
      else reject(new Error(err || "Docs rebuild failed"));
    });
  });
}

function scanFolder(folder) {
  const mp = path.join(process.env.ProgramFiles || "C:\\Program Files", "Windows Defender", "MpCmdRun.exe");
  if (!fs.existsSync(mp)) return Promise.resolve();
  return new Promise((resolve, reject) => {
    const proc = spawn(mp, ["-Scan", "-ScanType", "3", "-File", folder], { windowsHide: true });
    const timer = setTimeout(() => { proc.kill(); resolve(); }, 30000);
    proc.on("exit", (code) => {
      clearTimeout(timer);
      if (code === 2) reject(new Error("Windows Defender reported a threat in the download."));
      else resolve();
    });
  });
}

function download(url) {
  return new Promise((resolve, reject) => {
    https.get(url, { headers: { "User-Agent": "SSF2ModManager-Wiki" } }, (res) => {
      if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.location) {
        res.resume();
        download(res.headers.location).then(resolve, reject);
        return;
      }
      if (res.statusCode !== 200) {
        reject(new Error("Download failed (" + res.statusCode + ")"));
        return;
      }
      const chunks = [];
      res.on("data", (c) => chunks.push(c));
      res.on("end", () => resolve(Buffer.concat(chunks)));
    }).on("error", reject);
  });
}

function copyAllowedTree(fromDir, destDir) {
  fs.mkdirSync(destDir, { recursive: true });
  let copied = 0;
  const walk = (dir) => {
    for (const name of fs.readdirSync(dir)) {
      const abs = path.join(dir, name);
      const rel = path.relative(fromDir, abs);
      if (fs.statSync(abs).isDirectory()) {
        walk(abs);
        continue;
      }
      const reason = rejectRel(rel);
      if (reason) continue;
      const target = path.join(destDir, rel);
      fs.mkdirSync(path.dirname(target), { recursive: true });
      fs.copyFileSync(abs, target);
      rejectWritten(target);
      copied++;
    }
  };
  walk(fromDir);
  return copied;
}

function createWindow() {
  const win = new BrowserWindow({
    width: 1100,
    height: 800,
    title: "SSF2 Mod Manager Wiki",
    icon: iconPath,
    autoHideMenuBar: true,
    webPreferences: {
      preload: path.join(__dirname, "preload.js"),
      contextIsolation: true,
      nodeIntegration: false
    }
  });
  win.setMenuBarVisibility(false);
  win.loadFile(path.join(docsRoot, "_static", "index.html"));
}

app.whenReady().then(function () {
  Menu.setApplicationMenu(null);
  createWindow();
});

ipcMain.handle("author", () => readAuthor());
ipcMain.handle("history", (_e, file) => readRecord(file));
ipcMain.handle("images", () => {
  if (!fs.existsSync(imagesDir)) return [];
  return fs.readdirSync(imagesDir).filter((n) => !rejectRel(n));
});

ipcMain.handle("pick-image", async () => {
  const pick = await dialog.showOpenDialog({
    filters: [{ name: "Images", extensions: ["png", "jpg", "jpeg", "gif", "webp"] }],
    properties: ["openFile"]
  });
  if (pick.canceled || !pick.filePaths[0]) return "";
  const src = pick.filePaths[0];
  const reason = rejectRel(path.basename(src));
  if (reason) throw new Error(reason);
  fs.mkdirSync(imagesDir, { recursive: true });
  const dest = path.join(imagesDir, path.basename(src));
  fs.copyFileSync(src, dest);
  rejectWritten(dest);
  return path.basename(dest);
});

ipcMain.handle("save-page", async (_e, payload) => {
  const file = payload.file;
  const author = String(payload.author || "").trim();
  const note = String(payload.note || "").trim();
  if (!author) throw new Error("Author name is required.");
  if (!note) throw new Error("Say what changed before saving.");
  const abs = pageInside(docsRoot, file);
  if (!abs) throw new Error("That page cannot be saved.");
  fs.mkdirSync(path.dirname(abs), { recursive: true });
  fs.writeFileSync(abs, String(payload.body ?? ""), "utf8");
  fs.mkdirSync(historyDir, { recursive: true });
  fs.writeFileSync(path.join(historyDir, "author.txt"), author, "utf8");
  const prior = readRecord(file);
  const entries = prior.entries.slice();
  entries.unshift({ at: new Date().toISOString(), author, note });
  writeRecord(file, { userMade: prior.userMade, entries });
  await rebuild();
});

ipcMain.handle("delete-page", async (_e, file) => {
  const abs = pageInside(docsRoot, file);
  if (!abs) throw new Error("That page cannot be deleted.");
  if (!readRecord(file).userMade) throw new Error("Only pages you created can be deleted.");
  fs.rmSync(abs, { force: true });
  const hist = historyPath(file);
  if (fs.existsSync(hist)) fs.rmSync(hist, { force: true });
  const dir = path.dirname(abs);
  const tutorials = path.resolve(docsRoot, "Dev Wiki", "Tutorials");
  if (dir.startsWith(tutorials + path.sep)) {
    const names = fs.existsSync(dir) ? fs.readdirSync(dir) : [];
    if (!names.some((n) => String(n).toLowerCase().endsWith(".md"))) {
      fs.rmSync(dir, { recursive: true, force: true });
    }
  }
  await rebuild();
});

ipcMain.handle("package-page", async (_e, payload) => {
  const abs = pageInside(docsRoot, payload.file);
  if (!abs) throw new Error("That page cannot be packaged.");
  if (!readRecord(payload.file).userMade)
    throw new Error("Only tutorials you created can be packaged.");
  const save = await dialog.showSaveDialog({
    defaultPath: path.basename(payload.file, ".md") + "-tutorial.zip",
    filters: [{ name: "Zip", extensions: ["zip"] }]
  });
  if (save.canceled || !save.filePath) return;
  const tmp = fs.mkdtempSync(path.join(app.getPath("temp"), "ssf2-tutorial-"));
  fs.copyFileSync(abs, path.join(tmp, "tutorial.md"));
  fs.writeFileSync(path.join(tmp, "info.json"), JSON.stringify({
    name: path.basename(payload.file, ".md"),
    creator: String(payload.author || readAuthor() || ""),
    type: "Tutorial",
    description: "Wiki tutorial exported from the Dev Wiki."
  }, null, 2));
  const text = fs.readFileSync(abs, "utf8");
  const imgRe = /!\[[^\]]*\]\(([^)]+)\)/g;
  let match;
  while ((match = imgRe.exec(text))) {
    const rel = match[1].trim();
    if (rejectRel(path.basename(rel))) continue;
    const fromPage = path.resolve(path.dirname(abs), rel);
    if (fromPage.startsWith(path.resolve(docsRoot) + path.sep) && fs.existsSync(fromPage)) {
      const dest = path.join(tmp, path.basename(fromPage));
      fs.copyFileSync(fromPage, dest);
      rejectWritten(dest);
    }
  }
  await new Promise((resolve, reject) => {
    const ps = spawn("powershell", [
      "-NoProfile", "-Command",
      "Compress-Archive -Path '" + tmp + "\\*' -DestinationPath '" + save.filePath.replace(/'/g, "''") + "' -Force"
    ], { windowsHide: true });
    ps.on("exit", (code) => code === 0 ? resolve() : reject(new Error("Could not write the tutorial zip.")));
  });
});

ipcMain.handle("download-tutorial", async (_e, idRaw) => {
  const id = String(idRaw || "").match(/\d+/);
  if (!id) throw new Error("Enter a GameBanana mod id.");
  const profile = await download("https://gamebanana.com/apiv11/Mod/" + id[0] + "?_csvProperties=_aFiles,_sName");
  const mod = JSON.parse(profile.toString("utf8"));
  const files = (mod._aFiles || []);
  const zip = files.find((f) => /\.zip$/i.test(f._sFile || f._sDownloadUrl || ""));
  if (!zip || !zip._sDownloadUrl) throw new Error("That mod has no zip file.");
  const bytes = await download(zip._sDownloadUrl);
  const tmp = fs.mkdtempSync(path.join(app.getPath("temp"), "ssf2-dl-"));
  const zipPath = path.join(tmp, "tutorial.zip");
  fs.writeFileSync(zipPath, bytes);
  const expanded = path.join(tmp, "out");
  fs.mkdirSync(expanded);
  await new Promise((resolve, reject) => {
    const ps = spawn("powershell", [
      "-NoProfile", "-Command",
      "Expand-Archive -LiteralPath '" + zipPath + "' -DestinationPath '" + expanded + "' -Force"
    ], { windowsHide: true });
    ps.on("exit", (code) => code === 0 ? resolve() : reject(new Error("Could not extract the tutorial.")));
  });
  const name = String(mod._sName || ("tutorial-" + id[0])).replace(/[<>:"/\\|?*]/g, "_").trim() || ("tutorial-" + id[0]);
  const dest = path.join(docsRoot, "Dev Wiki", "Tutorials", name);
  const copied = copyAllowedTree(expanded, dest);
  if (!copied) throw new Error("The zip had no allowed tutorial files.");
  await scanFolder(dest);
  await rebuild();
});

ipcMain.handle("create-tutorial", async (_e, titleRaw) => {
  const title = String(titleRaw || "").trim();
  if (!title) throw new Error("A title is required.");
  let slug = title.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "") || "tutorial";
  let rel = "Dev Wiki/Tutorials/" + slug + "/tutorial.md";
  let n = 2;
  while (fs.existsSync(path.join(docsRoot, rel))) {
    rel = "Dev Wiki/Tutorials/" + slug + "-" + n + "/tutorial.md";
    n++;
  }
  const abs = pageInside(docsRoot, rel);
  if (!abs) throw new Error("That title cannot be used.");
  const safeTitle = title.replace(/[\r\n]/g, " ");
  const body = "---\ntitle: " + safeTitle + "\nsummary:\norder: 50\n---\n\n# " + safeTitle + "\n\n";
  fs.mkdirSync(path.dirname(abs), { recursive: true });
  fs.writeFileSync(abs, body, "utf8");
  writeRecord(rel, { userMade: true, entries: [] });
  await rebuild();
  return rel;
});
