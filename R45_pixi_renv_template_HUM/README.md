# R 4.5 + pixi + renv template, HUM cluster

Clean base: no analysis packages, no `renv.lock`.
Built from the working project `test/test_pixi/test_R_renv`.
**Status: not yet tested from zero.**

## New project
```bash
/mnt/backup/absinta/edpedrini/templates/template_envs/R45_pixi_renv_template_HUM/new_project.sh /path/to/new_project
cd /path/to/new_project
pixi run R
```
Then:
```r
renv::install("Seurat")   # whatever you need
renv::snapshot()          # records the packages your code uses
```
The editor packages are not picked up by a plain `renv::snapshot()`.
Use `renv::snapshot(type = "all")` to record them too.

## Differences from the HSR template
- adds `radian`, `jupyter_client`, `ipykernel` to `pixi.toml`
- adds `.vscode/` (R Lab settings, notebook kernel scripts) and `docs/`
- no `renv.lock`; `new_project.sh` replaces the manual copy

## HUM cluster notes
- `PIXI_CACHE_DIR` is set in `~/.bashrc` to `/scratch/edpedrini/.pixi_cache`,
  to keep the home from filling up. `/scratch` is local to each node.
- The renv cache is `~/.cache/R/renv`, in the home.
- Do not copy `.pixi/envs/` or `renv/library/` between projects.
- Avoid a bare `pixi update`: it can break compiled packages (`renv::rebuild()`).
- Never put `.Renviron` (tokens) in this template.
