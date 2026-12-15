const path = require("path");
const fs = require("fs");

const DOC_EXT = new Set([".md", ".png", ".jpg", ".jpeg", ".gif", ".webp", ".svg", ".json", ".txt"]);

function rejectRel(rel) {
  const name = String(rel || "").replace(/\\/g, "/");
  if (!name || name.startsWith("/") || name.includes("\0") || name.split("/").includes("..")) {
    return "Path escapes the folder: " + rel;
  }
  const ext = path.extname(name).toLowerCase();
  if (!DOC_EXT.has(ext)) return "File type is not allowed: " + rel;
  return null;
}

function rejectWritten(filePath) {
  const fd = fs.openSync(filePath, "r");
  const buf = Buffer.alloc(2);
  const n = fs.readSync(fd, buf, 0, 2, 0);
  fs.closeSync(fd);
  if (n === 2 && buf[0] === 0x4d && buf[1] === 0x5a) {
    fs.unlinkSync(filePath);
    throw new Error("Blocked a Windows executable disguised as " + path.basename(filePath));
  }
}

function pageInside(docsRoot, file) {
  const rel = String(file || "").replace(/\\/g, "/");
  if (!rel.endsWith(".md") || rel.split("/").includes("..") || rel.startsWith("_")) return null;
  const abs = path.resolve(docsRoot, rel);
  const root = path.resolve(docsRoot) + path.sep;
  if (!abs.startsWith(root)) return null;
  return abs;
}

module.exports = { rejectRel, rejectWritten, pageInside, DOC_EXT };
