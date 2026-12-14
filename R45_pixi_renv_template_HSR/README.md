# R 4.5 + pixi + renv template

Base environment for R 4.5 analyses on the cluster (conda-forge via pixi, packages via renv).

## Use for a new project
Copy all the files and folders of this template, including the hidden ones (`.R/`, `.pixi/`, `.Rprofile`):
```
cp -r R45_pixi_renv_template/. /path/to/new_project/    # note the trailing /.
cd /path/to/new_project                                 # project root, so .Rprofile activates renv
pixi install                                            # rebuilds env from pixi.lock
pixi shell
R                                                       # or, without pixi shell: pixi run R
```
Then, in R:
```r
renv::restore()   # installs the packages recorded in renv.lock
```
In the template, `.pixi/` holds only ignore files. If you copy from a project already in use, don't copy `.pixi/envs/` or `renv/library/` (absolute paths).

## What is in it
- `pixi.toml` / `pixi.lock`: R 4.5.2, compilers, system libs (gdal, hdf5, arrow, cairo/fontconfig via `expat`, ...).
- `.R/Makevars`: compile flags (freetype2 + cairo includes), loaded via `R_MAKEVARS_USER`.
- `.Rprofile`, `renv/activate.R`, `renv/settings.json`: renv bootstrap (Bioconductor 3.22).

## Notes
- `expat` was added so `gdtools >= 0.5.2` (fontconfig/cairo-ft) builds from source.
- `freetype` + `fontconfig` were added (2026-11-16) so `systemfonts` 1.3.3 builds from source (needs `ft2build.h`); `renv.lock` records systemfonts 1.3.3.
- Avoid a bare `pixi update`: it can bump libstdcxx/cairo/r-base and break compiled packages in the renv cache (fix: `renv::rebuild()`).
- Back up `pixi.toml` and `pixi.lock` before changing the env.
- Source: 261030_BulkRNAseq_MG_Aletta/analysis/analysis_R45_pixi (2026-11-02).
