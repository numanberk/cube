#!/usr/bin/env bash
# Exports the Windows build (task 10.1): builds/windows/CubeIdle.exe, 64-bit, the .pck embedded, the icon and version
# (project.godot's config/version) in the .exe. Uses export_presets.cfg's "Windows Desktop" preset, which leaves out
# the dev-only scenes/dev, scripts/dev, tools, tests and docs, and packs assets/CREDITS.md + the font licenses.
#
#   bash tools/export.sh            # release build
#   DEBUG=1 bash tools/export.sh    # debug build (F9/F10 debug keys, console)
#
# Needs the Windows export template. If it's missing (Linux), only that file is fetched from Godot's templates archive
# (tools/fetch_template.py), not the whole 1.3 GB. On Windows, install the templates from the editor instead.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/tools/find_godot.sh"

VERSION="$("$GODOT" --version | cut -d. -f1-3)"  # e.g. 4.7.2: the templates must match the Godot that exports
KIND="release"
[[ -n "${DEBUG:-}" ]] && KIND="debug"
TEMPLATE="windows_${KIND}_x86_64.exe"
if [[ "$(uname -s)" == "Linux" ]]; then
  TEMPLATE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${VERSION}.stable"
  if [[ ! -f "$TEMPLATE_DIR/$TEMPLATE" ]]; then
    echo "== Fetching the $TEMPLATE export template ($VERSION)"
    mkdir -p "$TEMPLATE_DIR"
    python3 "$ROOT/tools/fetch_template.py" "$VERSION" "$TEMPLATE" "$TEMPLATE_DIR/$TEMPLATE"
    echo "${VERSION}.stable" > "$TEMPLATE_DIR/version.txt"
  fi
fi  # elsewhere: install the export templates from the editor (Editor > Manage Export Templates)

mkdir -p "$ROOT/builds/windows"
OUT="$ROOT/builds/windows/CubeIdle.exe"
rm -f "$OUT"
echo "== Importing project"
"$GODOT" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
echo "== Exporting ($KIND)"
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
status=0
"$GODOT" --headless --path "$ROOT" "--export-$KIND" "Windows Desktop" "$OUT" >"$LOG" 2>&1 || status=$?
grep -vE "^(Godot Engine|$)" "$LOG" || true
if [[ $status -ne 0 || ! -s "$OUT" ]] || grep -qE "SCRIPT ERROR|Parse Error|ERROR:" "$LOG"; then
  echo "FAILED: the export reported errors (exit $status)" >&2
  grep -E -A3 "SCRIPT ERROR|Parse Error|ERROR:" "$LOG" >&2 || true
  exit 1
fi
echo "Exported $OUT ($(du -h "$OUT" | cut -f1))"
