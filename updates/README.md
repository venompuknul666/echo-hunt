# ECHO HUNT update drop

Upload new Claude/Godot update archives into this folder. Historical ZIPs are kept separately in `archive/legacy-overlays/` so the repository root stays clean. GitHub Actions applies every `*.zip` here **after the pinned baseline overlays**, in filename order, to both validation and Android export jobs.

## Upload rules
- Put the ZIP in this folder, not in the repository root.
- Archive contents should be project-relative paths such as `scripts/`, `assets/`, `scenes/`, `tests/`, and optionally `project.godot`.
- A single enclosing folder is also supported.
- Do not include `.git/` or `.github/` in an update archive.
- Do not upload screenshots, APKs, or unrelated files here.
- Keep only the update ZIPs that should be applied on every future build. Old updates are cumulative; remove an obsolete ZIP from this folder once its changes are incorporated into the baseline.

## Recommended naming
Use an ordered, descriptive name, for example `2026-12-19-settings-textures.zip`.

Every push to this branch starts the build automatically. The workflow checks ZIP integrity and rejects unsafe archive paths before extracting anything.
