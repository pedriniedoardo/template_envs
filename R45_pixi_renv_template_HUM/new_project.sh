#!/usr/bin/env bash
# Create a new R 4.5 pixi + renv project from this template (HUM cluster).
# Usage: new_project.sh /path/to/new_project
set -euo pipefail
[ $# -eq 1 ] || { echo "usage: $0 /path/to/new_project" >&2; exit 1; }
T="$(cd "$(dirname "$0")" && pwd)"
command -v pixi >/dev/null || { echo "pixi not on PATH" >&2; exit 1; }
mkdir -p "$1"
NEW="$(cd "$1" && pwd)"
for f in pixi.toml pixi.lock renv.lock renv .Rprofile .R .vscode; do
  [ ! -e "$NEW/$f" ] || { echo "$NEW/$f already exists, not overwriting" >&2; exit 1; }
done
mkdir -p "$NEW"/{.R,renv,.vscode,scr,data,out,notebooks}
cp "$T"/{pixi.toml,pixi.lock,.Rprofile} "$NEW/"
[ -e "$NEW/.gitignore" ] || cp "$T/.gitignore" "$NEW/"
cp "$T/.R/Makevars" "$NEW/.R/"
cp "$T"/renv/{activate.R,settings.json,.gitignore} "$NEW/renv/"
cp "$T"/.vscode/{settings.json,install-kernel.sh,r-kernel-start.sh} "$NEW/.vscode/"
chmod +x "$NEW"/.vscode/*.sh
NAME="$(basename "$NEW")"
sed -i "s/^name = \".*\"/name = \"$NAME\"/" "$NEW/pixi.toml"
sed -i "s#__PROJECT__#$NEW#" "$NEW/.vscode/settings.json"
cd "$NEW"
pixi install --locked
# editor tooling; activate.R installs renv itself on first start
pixi run Rscript -e 'renv::install(c("languageserver", "later", "lintr", "IRkernel", "here"), prompt = FALSE)'
echo "Done: $NEW"
echo "For notebooks, register the kernel: $NEW/.vscode/install-kernel.sh"
