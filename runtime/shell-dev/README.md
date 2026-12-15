# shell-dev — AS3MXML / F5 workspace

Open **this** folder in VS Code or Cursor (the one with `asconfig.json`). Do **not** open the parent `SSF2 Shell` game folder for F5.

The playable game is `../../SSF2 Shell` (the folder with `Super Smash Flash 2 Beta.exe`). F5:

1. Compiles starter → `.debug/SSF2.swf`
2. Overlays that SWF + `SSF2-app.xml` + ANEs + `icons/` onto the game folder for ADL
3. On stop, restores the packaged SWF and removes those overlays

**Docs:** double-click [docs/Open Docs.bat](docs/Open%20Docs.bat). Start with **Set up Mod Manager** (download the latest release, use the launcher).
