#!/usr/bin/env bash
# Start the R Jupyter kernel for this pixi project from ANY notebook folder.
# R reads .Rprofile (renv activation) only from its starting directory, so we
# start in the project root, then setwd() back to the notebook's folder.
# Usage: r-kernel-start.sh <connection_file>
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export KERNEL_NOTEBOOK_WD="$PWD"
cd "$ROOT" || exit 1
exec pixi run --manifest-path "$ROOT/pixi.toml" R --slave \
  -e 'setwd(Sys.getenv("KERNEL_NOTEBOOK_WD")); IRkernel::main()' \
  --args "$1"
