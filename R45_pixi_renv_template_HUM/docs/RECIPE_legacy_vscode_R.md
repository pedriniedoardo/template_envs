# LEGACY recipe: RStudio-like R session in VS Code (R extension terminal) with pixi + renv

> **Status:** the current project setup uses R Lab (`RECIPE_r_lab.md`) and notebooks
> (`RECIPE_notebooks_R.md`). The R-extension-terminal workflow below (radian wrapper,
> `sess`, httpgd, R: Workspace) is kept as an alternative and for the pixi + renv
> steps and troubleshooting; `.vscode/radian-pixi.sh` is no longer in the project.

Tested with: R 4.5, pixi, renv 1.3, REditorSupport R extension 3.4.0,
openvscode-server. Everything is project-local except the one-time VS Code
extension install and the one-time `sess` consent.

## Fast path: copy this project as a template into a new project
Run from inside the template project (this folder). `cp -a` keeps the exec bit
on the `.vscode/*.sh` scripts. Do NOT copy `.pixi/` (2.7 GB, rebuilt from the
lock), `renv/library`, `renv/staging` or `renv/sandbox` (rebuilt by renv).
```bash
NEW=/path/to/new_project
mkdir -p "$NEW/renv" "$NEW/.vscode"
cp -a pixi.toml pixi.lock renv.lock .Rprofile .R "$NEW/"
cp -a .vscode/settings.json .vscode/install-kernel.sh .vscode/r-kernel-start.sh "$NEW/.vscode/"   # then fix r-lab.rConsolePath (RECIPE_r_lab.md)
cp -a renv/activate.R renv/settings.json renv/.gitignore "$NEW/renv/"
cd "$NEW"
sed -i 's/^name = ".*"/name = "new_project"/' pixi.toml   # also fix `authors`
pixi install                                              # env from pixi.lock
pixi run Rscript -e 'renv::restore()'                     # packages from renv.lock
pixi run Rscript -e 'renv::install(c("languageserver","later","lintr","IRkernel"))'   # add "httpgd" only for the R-extension terminal workflow
chmod +x .vscode/*.sh                                     # in case it was lost
.vscode/install-kernel.sh                                 # notebooks only: register kernel
```
Notes:
- The editor packages are NOT in `renv.lock` (implicit snapshot), so the last
  `renv::install` line is required in every copy. To skip it, add them to the
  template's lockfile once with `renv::snapshot(type = "all")` (they then
  become part of every project's lock).
- `renv.lock` also carries this template's analysis packages. For a clean
  base, start from a trimmed lockfile (`renv::init()` in a fresh project)
  instead of copying `renv.lock`.
- The `default` path in `.vscode/settings.json` assumes the pixi environment
  is named `default`.
- First R terminal in the new project: still click **Install** on the `sess`
  notification only if the extension asks (it is cached per extension/R
  version, so usually it won't ask again).
- Optional: copy `.vscode/keybindings.json.example` (shortcuts are user-wide
  anyway, so only needed once), and register a notebook kernel with a unique
  name (see section 7).

## 0. One-time per VS Code server
- Install the **R** extension (REditorSupport.r) on the remote/server side.
- (Notebooks only) Install the **Jupyter** extension.

## 1. New project: pixi + renv
```bash
pixi init && pixi add r-base ">=4.5,<4.6" c-compiler cxx-compiler fortran-compiler make \
    pkg-config freetype fontconfig libcurl zlib   # system libs your packages need
pixi add radian jupyter_client ipykernel          # radian console + notebook plumbing
pixi run Rscript -e 'install.packages("renv"); renv::init()'
```
- Add to `pixi.toml` so source builds find headers (see `.R/Makevars` below):
  ```toml
  [activation.env]
  NOT_CRAN = "true"
  R_MAKEVARS_USER = "$PIXI_PROJECT_ROOT/.R/Makevars"
  ```
- `.R/Makevars` (fixes missing `ft2build.h` when building `systemfonts`):
  `CPPFLAGS += -I$(CONDA_PREFIX)/include/freetype2 -I$(CONDA_PREFIX)/include/cairo`
- `.Rprofile` must contain `source("renv/activate.R")` (renv::init does this).

## 2. Editor tooling, installed with renv (NOT pixi)
`r-httpgd` on conda-forge has no R 4.5 build, so compile via renv. (`httpgd` is
only needed for this R-extension workflow; R Lab and notebooks do not use it.)
```bash
pixi run Rscript -e 'renv::install(c("languageserver", "httpgd", "later", "lintr"))'
```
- `later` (+ `processx`, `jsonlite`) are dependencies of the extension's `sess`
  helper. Pre-installing `later` avoids a long silent compile on first start.
- `lintr` (>= 3.3.0) is needed for editor diagnostics. Skip it and set
  `"r.lsp.diagnostics": false` if you don't want it.
- Do NOT `renv::snapshot()` these into `renv.lock` unless you want editor tools
  in the lockfile.

## 3. `.vscode/radian-pixi.sh` (chmod +x)
Needed because launching radian directly skips pixi activation (no R on PATH).
```bash
#!/usr/bin/env bash
cd "$(dirname "$0")/.." || exit 1
exec pixi run radian "$@"
```

## 4. `.vscode/settings.json`
```json
{
  "r.rterm.linux": "${workspaceFolder}/.vscode/radian-pixi.sh",
  "r.rpath.linux": "${workspaceFolder}/.pixi/envs/default/bin/R",
  "r.bracketedPaste": true,
  "r.plot.useHttpgd": true,
  "r.sessionWatcher": true,
  "r.alwaysUseActiveTerminal": true,
  "r.lsp.diagnostics": true,
  "[r]": { "editor.tabSize": 2, "editor.rulers": [80] }
}
```
`${workspaceFolder}` makes it portable: copy the file to any pixi project.
(Change `default` if your pixi environment has another name.)

## 5. Optional keybindings (user-wide, not per project)
Command Palette -> "Preferences: Open Keyboard Shortcuts (JSON)":
```json
[
  { "key": "alt+-", "command": "type", "args": { "text": " <- " }, "when": "editorTextFocus && editorLangId == r" },
  { "key": "ctrl+shift+m", "command": "type", "args": { "text": " |> " }, "when": "editorTextFocus && editorLangId == r" }
]
```

## 6. Start a session
1. Reload window (Developer: Reload Window).
2. **R: Create R Terminal** (not a plain terminal; only these attach to the
   plot/workspace panes).
3. **First start only:** a bell notification asks to install the bundled `sess`
   into the extension's managed library -> click **Install**
   (not "Don't ask again"). Wait; **do not press Ctrl+C**.
4. Look for `[sess] Connected to VS Code`. Then Ctrl+Enter runs code, plots go
   to the plot viewer, objects show in the R: Workspace sidebar.

## 7. Notebooks (.ipynb)
See `RECIPE_notebooks_R.md` (kernel registration via `.vscode/install-kernel.sh`,
pixi activation and renv from any notebook folder via `.vscode/r-kernel-start.sh`).

## Troubleshooting
| Symptom | Cause / fix |
|---|---|
| Terminal prompt appears but "session watcher startup was interrupted" | You pressed Ctrl+C during first-start `sess` install. Close terminal, remove stale lock (below), retry. |
| "Timed out waiting for another sess setup ... .setup-lock" | Stale lock from an interrupted start. Check no R process owns it (`ps aux \| grep exec/R`), then `rmdir` the path named in the message. Dir is under `<server data>/User/globalStorage/reditorsupport.r/sess/...`. |
| `could not start session watcher` / sess install stalls | Missing `later`/`processx`/`jsonlite`: `renv::install("later")`. |
| "Backend 'lintr' requires lintr >= 3.3.0" | `renv::install("lintr")` or set `r.lsp.diagnostics` false. |
| Terminal fails immediately | Launching radian/R directly (no pixi activation). Use the wrapper script. |
| `renv::rebuild("systemfonts")` / `ft2build.h` missing | Add the `.R/Makevars` line above. |
| Delete plots | Plot viewer toolbar: trash (current) / clear (all). No `hgd_clear()` in httpgd. |
| `~/.vscode-R/init.R` points to an old extension version | Leftover from extension 2.x; ignored by 3.x. |
| radian completion doesn't show | `.radian_profile` options had no effect here; unresolved. Editor completion (languageserver) is separate and works. |

## Copy checklist for a new project
1. `pixi.toml`: deps + `[activation.env]` (+ `.R/Makevars`)
2. `renv::init()`, then `renv::install(c("languageserver","later","lintr"))` (+ `httpgd` only for the R-extension terminal workflow; with R Lab see `RECIPE_r_lab.md` section 2b)
3. Copy `.vscode/settings.json` and the `.vscode/*.sh` scripts (`chmod +x`); for the radian-terminal alternative also recreate `radian-pixi.sh` (section 3)
4. Reload window -> R: Create R Terminal -> (first time) Install `sess`
