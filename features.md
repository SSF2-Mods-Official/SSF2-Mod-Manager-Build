# SSF2 Mod Manager — Features

**SSF2 Mod Manager** is an all-in-one Windows launcher, mod browser, manager, and creation toolkit for **Super Smash Flash 2**. It runs on **SSF2 Shell** — a modular copy of SSF2 Beta 1.4.0.1 that keeps your original game untouched while letting you add characters, stages, buddies, costumes, music, events, and custom menus.

> **Test Build note:** **SSF2 Shell** is already included right next to `SSF2ModManager.exe`, so you can jump straight into playing and modding. Double-click `Check for Updates.exe` anytime (with Mod Manager closed) to pull newer test builds.

## Contents

- [Download Mods & 1-Click Installs](#download-mods--1-click-installs)
- [Manage Mods & In-Game Editors](#manage-mods--in-game-editors)
- [Quick-Launch & Match Presets (Configure)](#quick-launch--match-presets-configure)
- [Music, Intros & Personalization](#music-intros--personalization)
- [Make Mods (Built-In Creation Toolkit)](#make-mods-built-in-creation-toolkit)
- [Engine Mods (How They Work & How to Make One)](#engine-mods-how-they-work--how-to-make-one)
- [Setup, Updates & Power-User Extras](#setup-updates--power-user-extras)

---

## Download Mods & 1-Click Installs

- **Multi-Source Mod Browser:** Browse and install directly from **GameBanana** (Characters, Stages, Events, Music, Intros, Tutorials, and General Mods) and the **YouTube Archive** (curated YouTube releases with verified download links).
- **Cross-Game Ports:** Browse and install **Super Smash Bros. Crusade Stages**, **Rivals of Aether Stages**, and **Rivals of Aether Buddies**, plus dedicated buttons to import RoA Workshop stages and buddies.
- **Download Queue:** Queue up multiple mods while browsing and batch-install them all at once.
- **1-Click Installs (`ssf2mm:` links):** Click 1-Click Install buttons on GameBanana to send downloads straight into Mod Manager.
- **Smart Import Review:** Automatically prompts you to name unnamed stages, lets you pick which character alts to keep (unchecked by default so your roster stays clean), and lets you **drag & zoom character CSS icons** right inside the import review dialog.
- **Auto-Updates & Dependencies:** Optionally auto-update installed GameBanana mods when newer files are posted, and track mod dependencies automatically.

---

## Manage Mods & In-Game Editors

- **Toggle Without Deleting:** Enable or disable mods anytime without uninstalling them, organized into **Mods**, **Characters**, **Alts**, **Sounds**, **Stages**, **Events**, **Intros**, and **Essentials**.
- **Turn Characters into Alts (and Back):** Use the alt parent dropdown on any expansion character to assign it as an alt of another fighter, or promote it back to its own Character Select slot.
- **Inline CSS Icon Editing:** Hover over any character's CSS icon in the list to **left-click & drag** the portrait, **scroll wheel** to zoom, or **double-click** to reset — changes save automatically to `assets/select.png`.
- **Quick-Open In-Game Editors:** Jump straight from **Manage Mods** into SSF2 Shell's built-in editors:
  - **Character Select Editor:** Drag fighters onto the Character Select Screen and add extra rows, columns, or pages.
  - **Stage Select Editor:** Drag stages into place and pick custom stage backgrounds.
  - **Costume Gallery / Palette Maker:** View, create, and manage saved fighter recolors.
  - **My Jukebox:** Upload MP3s and customize stage and menu playlists.
- **Crazy CSS Designer:** Build custom Character Select grids of any size, painting cells with custom labels and even mismatched chip art vs. playable fighter (*"looks like X, plays as Y"*).

---

## Quick-Launch & Match Presets (Configure)

- **Skip Straight to the Action:** Launch directly into any menu (**Versus**, **Training**, **Classic**, **Events**, **Home-Run Contest**, **Vault**, and more) or check **Load match immediately** to boot straight into a ready-to-play match.
- **Full Match Setup:** Pre-select the stage, rules (Time, Stock, Hazards, Score limit), P1–P4 fighters, Human/CPU toggles, CPU levels, teams, and nametags.
- **Classic Plus:** Launch **Classic** mode on **Classic Plus** difficulty alongside Easy, Normal, Hard, and Very Hard.
- **Stackable Special Smash:** Stack as many modifiers together as you want (`Mini`, `Mega`, `Slow`, `Lightning`, `Vampire`, `Vengeance`, `Freeze`, `Egg`, `Dramatic`, `Turbo`, `Invisible`, `Metal`, `Light`, `Heavy`, `SSF1`).
- **Fun Overrides:** Override the scripted fighter in Events, or swap the **Sandbag** in Home-Run Contest to any vanilla or expansion fighter.
- **Live Game Control:** When SSF2 Shell is already open, click **Apply to game** or **Goto menu** to push match settings or switch menus live. Save presets with **Remember** and toggle **Fullscreen** on launch.

---

## Music, Intros & Personalization

- **My Jukebox & Stage Playlists:** Upload custom `.mp3` songs inside SSF2 Shell, set track info and optional loop points, and customize menu and per-stage playlists with song weights.
- **Built-In Music Bar & Live Sync:** Control playback from the top-left music bar in Mod Manager. With **Sync music with the game** enabled, picking a song plays it in-game with the song banner while muting the launcher so audio never doubles up (or enable **Pause music when the game launches**).
- **Windows Media Key Support:** Integrates with Windows System Media Transport Controls so keyboard media keys and the Windows media flyout work out of the box.
- **Manage Game Intros:** Preview boot intros, choose your startup intro, or build a **Random pool** that rotates intros each time you launch.
- **Custom Menu & Stage Backgrounds:** Use any stage, image (`.png`, `.jpg`, `.gif`), video (`.mp4`, `.flv`), or `.swf` as your in-game menu backdrop, custom stage background (via Stage Select's **MEDIA** button), or Mod Manager's own background (animated files loop).
- **13 Built-In Themes:** Switch between Default, Dark, Light, Midnight, Neon, Forest, Friendly, High Contrast, Pastel, Retro, Solarized, Sunset, and Vampire.
- **Quality-of-Life Polish:** Built-in **News** feed for release notes, an AM/PM or 24-hour sidebar clock, and a **Don't show file paths** privacy toggle for screenshots and streams.

---

## Make Mods (Built-In Creation Toolkit)

- **Create a Character / Stage:** Clone any existing fighter or stage into a standalone expansion pack complete with an editable `.fla`, extracted assets, and instant in-game playtesting.
- **Create a Buddy:** Scaffold a companion buddy pack (`buddy.json`, `icon.png`, sprite strips) that follows players in matches and reacts to taunts, ledges, hits, and KOs.
- **Edit CSS Icons:** Customize bust portraits, mask framing, zoom, custom PNGs, multi-line nameplates, and Beta base recolors for any expansion character.
- **Make Costume Recolors:** Launch straight into SSF2 Shell's **Palette Maker** (`Vault → Manage Costumes`) to paint and save custom fighter recolors.
- **Make & Compile Custom Events:** Remix any Event with your own stage, custom stage background, music (with preview), rules, and fighter lineup — compiles automatically and launches straight into playtesting, with one-click recompiling if you edit its script later.
- **Import Loose Files & Mod Packs:** Import loose `.swf` or `.ssf` characters and stages, or install `.ssfe`, `.zip`, `.rar`, `.7z` archives and unpacked mod folders.
- **Edit Mod Info & Package to Share:** Set `info.json` metadata and GameBanana dependencies, then export clean, self-contained **`.ssfe`** (or `.zip`) packages that automatically exclude heavy `FLA/` source files.
- **Advanced & Developer Tools:**
  - **Convert SSF2 Files to `.fla`:** Decompile built-in game files or `.swf`/`.ssf` files into editable `.fla` projects for Adobe Animate / Flash CS6.
  - **Compile a Mod Folder:** Compile ActionScript mod source folders back into `.swf`.
  - **Pressor:** Compress and decompress between `.swf` and `.ssf`, plus a Settings toggle to keep your `data/` folder compressed as `.ssf`.
  - **Game Debug Console & VS Code Setup:** Stream `SSF2API.print` and uncaught errors live in Mod Manager, with optional guided VS Code + ActionScript / SSF2 Stream extension setup.
  - **Built-In Modding Wiki:** Step-by-step guides accessible right from **Make Mods**.

---

## Engine Mods (How They Work & How to Make One)

### How Engine Mods Work

SSF2 Shell includes **ModHost**, a built-in runtime that discovers and loads drop-in ActionScript 3 (`mod.swf`) mods from `SSF2 Shell/expansions/mods/<mod_id>/` at boot — without overwriting the core `engine2.swf`. This is the same modular system that powers SSF2 Shell's built-in features (like Palette Maker, My Jukebox, Menu Editor, and Controller Rumble).

Instead of replacing whole game files, engine mods plug into the game through three extension mechanisms ("doors"):

- **Hooks (`host.addHook`):** Subscribe to game lifecycle and combat events such as `MATCH_START`, `BEFORE_APPLY_DAMAGE`, `BEFORE_KO`, `MENU_SHOW`, `RUMBLE`, and `CAMERA_UPDATE`.
- **Patches (`host.patch`):** Override specific engine functions such as `calcKnockback`, `calcHitStun`, `calcDamageRatio`, `playMusic`, and palette/costume callbacks.
- **Class Replacements & Extras (`host.replaceClass`, `host.addKeyListener`, `host.emit`):** Swap engine classes by reference, intercept keyboard input (returning `true` consumes the key), and communicate with built-in shell mods (such as opening the in-game **Options → Mods** hub with `host.emit("mod_menu.open")`).

Each mod runs inside its own child `ApplicationDomain` so its classes and statics stay isolated from other mods, and it can be toggled on or off in **Manage Mods** (stored in `info.json` as `"enabled"`) or live-reloaded without modifying base game files.

> **Direct `engine2` editing:** If you want to inspect the core engine source or make changes that no hook/patch exposes, open **Make Mods → Convert a SSF2 file to FLA**, pick the `engine` folder → `engine2.swf`, and decompile it into `SSF2 Shell/expansions/decompiled/engine2/` (along with its linked extern libraries). You can then select `engine2` in **Make Mods → Compile a mod folder** to rebuild `SSF2 Shell/data/engine/engine2.swf`.

### How to Make an Engine Mod

1. **Copy the starter template:** Duplicate `SSF2 Shell/expansions/mods/_template/` to `SSF2 Shell/expansions/mods/<your_mod_id>/`. Remove the leading `_` — folders starting with `_` are skipped by the game.
2. **Edit `mod.json` and `info.json`:**
   - `mod.json` configures ModHost: `id`, `name`, `description`, `version`, `lifetime` (`"boot"`, `"match"`, or `"both"`), `entryClass`, and `enabledByDefault`.
   - `info.json` configures **Manage Mods**: `name`, `creator`, `type` (`"Mod"`), `description`, and `enabled`.
3. **Write your ActionScript 3 entry class in `src/`:** Start from `src/ExampleMod.as` (keeping `entryClass` in `mod.json` and `mainClass` in `asconfig.json` in sync).
   - Register your hooks, patches, and key listeners in `onBoot(host:*)` (and optionally implement `onMatchInit(stageData:*)` / `onMatchDeinit()` for match-scoped logic).
   - Unregister everything in `onBootEnd()` so disabling or live-reloading your mod leaves no leftover listeners.
   - Resolve engine classes at runtime with `getDefinitionByName("com.mcleodgaming.ssf2...")` instead of bundling the engine into your SWF.
4. **Compile to `mod.swf`:** Open **Make Mods → Compile a mod folder**. Any folder under `expansions/mods/` containing both `src/` and `asconfig.json` appears automatically. Pick your mod and click **Compile** to build `mod.swf` with Mod Manager's bundled Next2Flash / Flex-AIR toolchain. *(If your `asconfig.json` references engine externs, decompile `engine2.swf` once first via **Convert a SSF2 file to FLA**.)*
5. **Enable and test:** Turn your mod on in **Manage Mods**, launch SSF2 Shell, and watch `trace()` / `SSF2API.print` messages and errors in Mod Manager's **Game Debug Console** (or `game.log`).
6. **Package and share:** Use **Make Mods → Edit mod info** and **Package a mod to share** to export a `.ssfe` or `.zip`. Players only need `mod.json`, `info.json`, `mod.swf`, and any extra assets your mod loads.

---

## Setup, Updates & Power-User Extras

- **Guided Setup & Non-Destructive Rebuilds:** Builds SSF2 Shell cleanly without modifying your original SSF2 Beta 1.4.0.1 folder, and rebuilds on updates while keeping your mods and settings intact.
- **Automatic Updates & Experimental Channel:** Optional auto-updates for Mod Manager and SSF2 Shell, plus an **Experimental branch** toggle for early prereleases (and `Check for Updates.exe` in the Test Build).
- **Build Integrity Check:** Verify downloaded SSF2 Shell builds by hashing `SSF2.swf` in **Build Info**.
- **Command-Line Interface:** Trigger installs or manage mods from scripts and terminals using CLI flags (`--install`, `--enable`, `--disable`, `--uninstall`, `--check-updates`, `--register-protocol`, `--diagnostics`, `--verbose`).
