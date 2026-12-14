# Recipe: R Lab (oridwanbello.r-layout) on top of pixi + renv

R Lab is an RStudio-style 3-pane layout (editor / R console / plots + workspace
+ data viewer). It needs the official **R** extension (REditorSupport) for
syntax, completion and diagnostics, and runs its own R console and its own
plot/workspace watcher (files in `.R-lab/` in the workspace root).
Tested: R Lab 0.5.0 with R extension 3.4.0, pixi + renv, openvscode-server.
Replaces the `sess`/httpgd/R: Workspace panes of `RECIPE_legacy_vscode_R.md` (that
recipe is now only needed for the pixi + renv part and the troubleshooting).

## 1. Install
Install **R Lab** (`oridwanbello.r-layout`) on the server side. Activate with
the status-bar "R Lab" button or Command Palette -> "Toggle R Lab".

## 2. `.vscode/` contents (the whole folder)
```
.vscode/settings.json        # R Lab + minimal R extension settings
.vscode/install-kernel.sh    # notebooks: registers the Jupyter kernel
.vscode/r-kernel-start.sh    # notebooks: kernel launcher (see RECIPE_notebooks_R.md)
```
`settings.json` (the `r-lab.rConsolePath` must be an ABSOLUTE path):
```json
{
  "r-lab.rConsoleType": "Standard R",
  "r-lab.rConsolePath": "/ABS/PATH/TO/PROJECT/.pixi/envs/default/bin/R",
  "r.rpath.linux": "${workspaceFolder}/.pixi/envs/default/bin/R",
  "r.lsp.diagnostics": true,
  "workbench.editor.closeEmptyGroups": false,
  "[r]": { "editor.tabSize": 2, "editor.rulers": [80] }
}
```
- R Lab uses `rConsolePath` as the terminal `shellPath` as-is. It does **not**
  expand `${workspaceFolder}` (checked in the extension code), so write the
  full path of the project's pixi R. It is project-specific: regenerate it when
  you copy a project:
  ```bash
  sed -i "s#\"r-lab.rConsolePath\": \".*\"#\"r-lab.rConsolePath\": \"$PWD/.pixi/envs/default/bin/R\"#" .vscode/settings.json
  ```
- `r.rpath.linux` (accepts `${workspaceFolder}`) tells the R extension, which
  R Lab depends on, which R to use for its language server (completion,
  diagnostics). `r.lsp.diagnostics` needs the `lintr` package (>= 3.3.0) in
  renv; set it to `false` if you don't install it.
- "Standard R" starts plain R (renv activates through `.Rprofile` because the
  console starts in the workspace root).
- Removed from the older setup (see `RECIPE_legacy_vscode_R.md`): `radian-pixi.sh`,
  `r.rterm.linux`, `r.plot.useHttpgd`, `r.sessionWatcher`, the keybindings
  example. Without `r.rterm.linux`, the R extension's own **R: Create R
  Terminal** would start whatever `R` is on the PATH, so start R from R Lab.

## 2b. R packages needed in the renv library (install with renv, not pixi)
```bash
pixi run Rscript -e 'renv::install(c("languageserver", "later", "lintr", "IRkernel"))'
```
| Package | Needed for | Required? |
|---|---|---|
| `languageserver` | R extension language server (completion, diagnostics) that R Lab relies on | yes |
| `later` | R Lab's live update loop for workspace/plots (it checks for `later` at startup) | yes, recommended |
| `jsonlite` | R Lab's workspace watcher | yes (already there via `tidyverse`) |
| `IRkernel` | Jupyter notebooks (`RECIPE_notebooks_R.md`) | only for notebooks |
| `lintr` (>= 3.3.0) | diagnostics (`r.lsp.diagnostics`) | optional; else set it to `false` |
| `httpgd` | only the R extension's own plot viewer | **not needed with R Lab** |
| `processx` | only the R extension's `sess` helper | not needed (may come via other packages) |

Based on what R Lab 0.5.0's code refers to (it never references `httpgd`);
removing `httpgd` was not tested. These editor packages are not in `renv.lock`
(implicit snapshot), so reinstall them after every `renv::restore()` in a new copy.

## 3. Project layout used so far
`scr/` scripts, `data/` inputs, `out/` outputs, `notebooks/` notebooks.
Read files with paths relative to the project root (the console starts there)
or `here::here()`. Add to `.gitignore`:
```
.R-lab/
```
(R Lab writes plots, workspace snapshots and its watcher script there.)

## 4. Caveats
- **No pixi activation in R Lab's console** when `rConsolePath` is the raw R
  binary: `CONDA_PREFIX`, `GDAL_DATA`, `[activation.env]` are not set (the
  extension starts the terminal with a restricted environment). Fine for
  running code with renv; for installs use `pixi run Rscript -e 'renv::install(...)'`.
  Pointing `rConsolePath` at a wrapper script that runs `pixi run R` might
  apply the activation (the extension accepts any existing file), but this is
  UNTESTED.
- The notebook workflow (`RECIPE_notebooks_R.md`) is independent of R Lab.
- Third-party extension with a small user base: review it before relying on it.

## Copy checklist for a new project
1. Create the project from the pixi + renv files (`RECIPE_legacy_vscode_R.md` -> "Fast path", skipping its `.vscode/radian-pixi.sh`).
2. Write `.vscode/settings.json` as above (run the `sed` line, or edit the path).
   Install the R packages from section 2b.
3. `echo '.R-lab/' >> .gitignore`; create `scr/ data/ out/`.
4. Reload window -> Toggle R Lab.
