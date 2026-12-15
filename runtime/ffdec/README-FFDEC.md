# Bundled JPEXS Free Flash Decompiler (FFDec)

Next2Flash ships an **unmodified** release of [JPEXS FFDec](https://github.com/jindrapetrik/jpexs-decompiler)
and invokes it as a **separate process** for SWF → FLA geometry export.

## License

FFDec is licensed under the **GNU General Public License v3.0**. See `license.txt`
in this directory (copied from the upstream release).

Next2Flash itself remains MIT. Bundling an unmodified GPL binary and calling it
via `java -jar` is mere aggregation, not a derivative work of FFDec.

## Source offer

Upstream source for the bundled build:

- Project: https://github.com/jindrapetrik/jpexs-decompiler
- Release used by the fetch script: see `VERSION` in this directory
- Mirror: https://github.com/jindrapetrik/jpexs-decompiler/releases

## Fetch / update

From the repo root:

```powershell
powershell -File scripts\fetch_ffdec.ps1
```

`build-release.bat` runs the same fetch and **fails the release** if `ffdec.jar`
is missing, so shipped builds always include SWF → FLA.
