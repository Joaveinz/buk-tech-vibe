#!/bin/sh
# Builds the browser version into game/export/web/ (index.html is the entry point).
# Needs the Godot 4.7 export templates (Godot: Editor > Manage Export Templates).
# Usage:  GODOT=/path/to/godot game/tools/export_web.sh
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-godot}
mkdir -p "$here/export/web"
"$godot" --headless --path "$here" --import
"$godot" --headless --path "$here" --export-release Web "$here/export/web/index.html"
