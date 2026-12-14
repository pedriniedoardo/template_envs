# Recipe: R notebooks (.ipynb) in VS Code with pixi + renv

Companion to `RECIPE_legacy_vscode_R.md` (script/console workflow). Tested with R 4.5,
pixi, renv 1.3, IRkernel 1.3.2, VS Code Jupyter extension, openvscode-server.

Needs only the **Jupyter** VS Code extension (no R extension, `httpgd` or
`sess` required; plots are inline).

**No Variables panel for R notebooks:** the Jupyter extension's toolbar
Variables button only shows for Python notebooks (its `when` clause requires
`jupyter.ispythonnotebook`; checked in extension 2025.9.1). To inspect objects
in a notebook use cells: `ls()`, `ls.str()`, `glimpse(df)`, `head(df)`,
`summary(df)` (IRkernel renders data frames as HTML tables; `View()` does not
work). For a real Environment pane use the script workflow
(`RECIPE_legacy_vscode_R.md`: R terminal + R: Workspace sidebar).

From scratch (new pixi project):
```bash
pixi init && pixi add r-base ">=4.5,<4.6" jupyter_client ipykernel   # + compilers/libs as needed
pixi run Rscript -e 'install.packages("renv"); renv::init()'
pixi run Rscript -e 'renv::install("IRkernel")'                      # kernel lives in renv
cp /path/to/template/.vscode/{install-kernel.sh,r-kernel-start.sh} .vscode/   # from the template
chmod +x .vscode/*.sh
.vscode/install-kernel.sh                                            # registers kernel "r-<folder>"
```
Then reload the window, open/create an `.ipynb`, **Select Kernel -> Jupyter
Kernel -> R (r-<folder>)** (use the refresh icon if it isn't listed).
First cell: `.libPaths()` -> the project's `renv/library/...` must be first.

Why these pieces (all verified by starting the kernel headlessly):
- **Discoverable:** the script writes `kernel.json` to
  `~/.local/share/jupyter/kernels/<name>/` (user-wide). Check with
  `pixi run jupyter kernelspec list`. Use a unique name per project.
- **`pixi run` in the kernel argv:** VS Code launches kernels without pixi
  activation, so `CONDA_PREFIX`, `GDAL_DATA`, `PROJ_DATA` and
  `[activation.env]` would be empty. The script's spec goes through
  `pixi run --manifest-path <project>/pixi.toml` to apply them. It needs
  `pixi` on the PATH of the VS Code server.
- **`r-kernel-start.sh` (works from any subfolder):** R reads `.Rprofile`
  only from its starting directory and renv does not search upward, so a
  kernel started in a subfolder would not activate renv, `IRkernel` would not
  be found and the kernel would die ("Kernel died before replying to
  kernel_info"). The kernel spec therefore points at `.vscode/r-kernel-start.sh`,
  which starts R in the project root (renv + `pixi run` activation) and then
  `setwd()`s back to the notebook's folder. Verified for a notebook in the
  root and in a subfolder. Relative paths in a notebook are relative to the
  notebook's folder (use `../data/x.csv` or the `here` package).
  `jupyter.notebookFileRoot` is NOT needed (and was not reliable).
- **Moved/renamed project:** the spec stores the absolute project path; rerun
  `.vscode/install-kernel.sh` (and remove old kernels with
  `jupyter kernelspec remove <name>`).
- `IRkernel::installspec()` also works but writes a spec that starts the raw
  conda `R` (no activation, and only works from the project root); the script
  above replaces it.

## How `.vscode/r-kernel-start.sh` works
The kernel spec (`~/.local/share/jupyter/kernels/<name>/kernel.json`) contains
only: `argv = ["<project>/.vscode/r-kernel-start.sh", "{connection_file}"]`.
VS Code/Jupyter substitutes the connection file and starts that command with
the **notebook's folder as the working directory**. The script:
```bash
ROOT="$(cd "$(dirname "$0")/.." && pwd)"     # 1. project root, from the script's own location
export KERNEL_NOTEBOOK_WD="$PWD"             # 2. remember the notebook's folder
cd "$ROOT" || exit 1                         # 3. go to the project root
exec pixi run --manifest-path "$ROOT/pixi.toml" R --slave \
  -e 'setwd(Sys.getenv("KERNEL_NOTEBOOK_WD")); IRkernel::main()' \
  --args "$1"                                # 4-6 below
```
1. **Locate the root** from the script path, so nothing is hard-coded except
   the path stored in `kernel.json`.
2. **Save the notebook folder** in an environment variable (it survives the
   `cd` and `pixi run`).
3. **`cd` to the root.** R reads `.Rprofile` only from its starting directory;
   starting in the root runs `source("renv/activate.R")`, which puts
   `renv/library` first in `.libPaths()`. That is what makes `IRkernel` (which
   lives in renv) loadable.
4. **`pixi run`** applies the conda activation (`CONDA_PREFIX`, `GDAL_DATA`,
   `PROJ_DATA`, `[activation.env]`) before R starts, and `--manifest-path`
   makes it independent of the cwd.
5. **`-e 'setwd(...); IRkernel::main()'`**: renv is already active (step 3),
   so R switches back to the notebook's folder, then starts the kernel loop.
   `setwd()` does not undo the library paths.
6. **`--args "$1"`** passes the connection file that Jupyter uses to talk to
   the kernel. `exec` replaces the shell, so the kernel process can be
   stopped/restarted cleanly by VS Code.

Result: renv + pixi environment from any folder, working directory = the
notebook's folder (standard Jupyter behaviour).

## Reading files: use `here`
Install once (`renv::install("here")`) and read data from the project root
regardless of where the notebook lives:
```r
library(here)
cars <- readr::read_csv(here("data", "mtcars_sample.csv"))
```
`here()` finds the root through `.git` / `renv.lock` (or an empty `.here`
file). `here` is recorded in `renv.lock` after `renv::snapshot()` once code
calls `library(here)`. Verified working from a notebook in `notebooks/`.

## Copy-from-template version
Copy `pixi.toml`, `pixi.lock`, `renv.lock`, `.Rprofile`, `.R/`,
`renv/{activate.R,settings.json,.gitignore}`, `.vscode/settings.json`,
`.vscode/install-kernel.sh` and `.vscode/r-kernel-start.sh` (see the fast path in `RECIPE_legacy_vscode_R.md`), then:
```bash
pixi install
pixi run Rscript -e 'renv::restore()'
pixi run Rscript -e 'renv::install("IRkernel")'   # not in renv.lock unless snapshotted
pixi run Rscript -e 'renv::install("here")'       # if you use here() and it isn't in renv.lock
chmod +x .vscode/*.sh && .vscode/install-kernel.sh
```
Then reload the window and restart the kernel. Confirmed working in the VS
Code UI with a notebook in `notebooks/` (kernel `r-test`).
