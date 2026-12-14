#!/usr/bin/env bash
# Register a Jupyter kernel for THIS pixi project so VS Code can find it.
# The kernel starts through `pixi run`, so conda activation (PATH, GDAL_DATA,
# PROJ_DATA, [activation.env]) is applied. r-kernel-start.sh starts R in the
# project root (so .Rprofile activates renv) and then returns to the notebook's
# folder, so notebooks work from any subfolder.
# Usage: .vscode/install-kernel.sh [kernel-name]   (default: r-<folder name>)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NAME="${1:-r-$(basename "$ROOT")}"
command -v pixi >/dev/null || { echo "pixi not on PATH" >&2; exit 1; }
DIR="${JUPYTER_DATA_DIR:-$HOME/.local/share/jupyter}/kernels/$NAME"
mkdir -p "$DIR"
cat > "$DIR/kernel.json" <<JSON
{
  "argv": ["$ROOT/.vscode/r-kernel-start.sh", "{connection_file}"],
  "display_name": "R ($NAME)",
  "language": "R"
}
JSON
echo "Kernel '$NAME' written to $DIR"
