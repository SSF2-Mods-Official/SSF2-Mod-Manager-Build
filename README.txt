SSF2 Mod Manager tester folder
==============================

Clone this folder, then run SSF2ModManager.exe.
No separate .NET install. The exe is single-file.

What is in the folder:
  SSF2ModManager.exe
  Build\          the game (SSF2 Shell). No saved expansion mods.
  runtime\        ffmpeg, jre, and ffdec, next to the exe
  Next2Flash\     compile tools, next to the exe

The first launch with no saved game folder in %AppData%\SSF2ModManager\
uses the sibling Build folder. It does not ask you to pick a folder.

Windows SmartScreen may say Windows protected your PC, because this
build is not signed. Click More info, then Run anyway.

Settings and downloads stay in %AppData%\SSF2ModManager\.
