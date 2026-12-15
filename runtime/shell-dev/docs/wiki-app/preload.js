const { contextBridge, ipcRenderer } = require("electron");

contextBridge.exposeInMainWorld("wiki", {
  author: () => ipcRenderer.invoke("author"),
  history: (file) => ipcRenderer.invoke("history", file),
  images: () => ipcRenderer.invoke("images"),
  pickImage: () => ipcRenderer.invoke("pick-image"),
  savePage: (file, body, author, note) => ipcRenderer.invoke("save-page", { file, body, author, note }),
  packagePage: (file, author) => ipcRenderer.invoke("package-page", { file, author }),
  deletePage: (file) => ipcRenderer.invoke("delete-page", file),
  downloadTutorial: (id) => ipcRenderer.invoke("download-tutorial", id),
  createTutorial: (title) => ipcRenderer.invoke("create-tutorial", title)
});
