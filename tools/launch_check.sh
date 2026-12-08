#!/usr/bin/env bash
# Launch checklist, the parts a machine can run (task 10.4). Each in a throwaway user data dir (never your save):
#  1. Fresh install: the exported build (builds/windows/CubeIdle.exe; its .pck run by this machine's Godot) starts on a
#     clean machine, runs 15 s of game time, is closed like a player clicking × (tools/close_after.gd), with no errors
#     or leaks, and leaves a valid save made at the close (not the 10 s autosave).
#  2. Offline progress across a restart: that save is moved 1 hour into the past (with 10 Cubing Friends); the next
#     start must pay for the time away.
#  3. Soak: tools/soak.gd plays the main screen for SOAK_MINUTES of game time (default 60; ~6-8 min here) with no
#     errors and no pile-up of nodes or objects.
# Not covered (needs a person and real hardware): the first run on Windows itself, a real reboot, fps on a low-end PC
# with Graphics Low.
#
#   bash tools/launch_check.sh                 # exports first if there's no build
#   SOAK_MINUTES=10 bash tools/launch_check.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/tools/find_godot.sh"
BUILD="$ROOT/builds/windows/CubeIdle.exe"
SOAK_MINUTES="${SOAK_MINUTES:-60}"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT
export XDG_DATA_HOME="$SANDBOX/data" XDG_CONFIG_HOME="$SANDBOX/config" XDG_CACHE_HOME="$SANDBOX/cache"
SAVE="$XDG_DATA_HOME/godot/app_userdata/Cube Idle/save.json"
failed=0

errors_in() {  # prints the error lines of a log; true if there were any
  grep -E -A2 "SCRIPT ERROR|Parse Error|ERROR:|leaked at exit|CLOSE FAILED" "$1"
}

[[ -f "$BUILD" ]] || bash "$ROOT/tools/export.sh"

echo "== 1. Fresh install (the exported build)"
timeout 300 "$GODOT" --headless --main-pack "$BUILD" --audio-driver Dummy --fixed-fps 60 -s "$ROOT/tools/close_after.gd" -- --frames 900 >"$SANDBOX/run1.log" 2>&1 || true
if errors_in "$SANDBOX/run1.log"; then
  echo "FAILED: errors on a fresh install" >&2; failed=1
elif ! python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['version'] > 0" "$SAVE" 2>/dev/null; then
  echo "FAILED: no valid save after 20 s" >&2; failed=1
elif ! python3 -c "import json,sys; t=json.load(open(sys.argv[1]))['stats']['time_played']; sys.exit(0 if 14 < t < 16 else 1)" "$SAVE"; then
  echo "FAILED: the save is the 10 s autosave, not the one made when the window closed (15 s)" >&2; failed=1
else
  echo "OK: it starts clean and saves ($(python3 -c "import json,sys; print('save v%d' % json.load(open(sys.argv[1]))['version'])" "$SAVE"))"
fi

echo "== 2. Offline progress across a restart"
if [[ ! -f "$SAVE" ]]; then
  echo "FAILED: no save from step 1 to restart from" >&2
  exit 1
fi
before="$(python3 - "$SAVE" <<'PY'
import json, sys
path = sys.argv[1]
data = json.load(open(path))
data["saved_at"] = float(data["saved_at"]) - 3600.0  # closed an hour ago
data["buildings"]["friend"] = 10                       # with a team that works while you're away
json.dump(data, open(path, "w"))
print(data["total_solves"])
PY
)"
timeout 300 "$GODOT" --headless --main-pack "$BUILD" --audio-driver Dummy --fixed-fps 60 -s "$ROOT/tools/close_after.gd" -- --frames 1200 >"$SANDBOX/run2.log" 2>&1 || true
after="$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['total_solves'])" "$SAVE")"
if errors_in "$SANDBOX/run2.log"; then
  echo "FAILED: errors after the restart" >&2; failed=1
elif ! python3 -c "import sys; sys.exit(0 if float(sys.argv[2]) > float(sys.argv[1]) + 100 else 1)" "$before" "$after"; then
  echo "FAILED: no offline progress ($before -> $after lifetime Solves)" >&2; failed=1
else
  echo "OK: an hour away paid ($before -> $after lifetime Solves)"
fi

echo "== 3. Soak: $SOAK_MINUTES min of game time"
rm -rf "$XDG_DATA_HOME"
timeout 3600 "$GODOT" --headless --path "$ROOT" --audio-driver Dummy --fixed-fps 60 -s res://tools/soak.gd -- --minutes "$SOAK_MINUTES" \
  >"$SANDBOX/soak.log" 2>&1 || true
grep -E "^Soak" "$SANDBOX/soak.log" | tail -4
if errors_in "$SANDBOX/soak.log"; then
  echo "FAILED: errors during the soak" >&2; failed=1
elif ! grep -q "^Soak OK" "$SANDBOX/soak.log"; then
  echo "FAILED: the soak didn't finish clean" >&2; failed=1
fi

if [[ $failed -eq 0 ]]; then
  echo "Launch check passed."
fi
exit "$failed"
