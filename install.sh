#!/usr/bin/env bash
# Install the todo kit for GitHub Copilot CLI.
#
#   ./install.sh              install or update
#   ./install.sh --uninstall  remove what this script added
#
# Links the skill and scripts into this checkout, and points statusLine in
# ~/.copilot/settings.json at todo-statusline. An existing statusLine command is kept
# and run first, through TODO_STATUSLINE_PREFIX. Works with bash 3.2 and later.
set -euo pipefail

KIT="$(cd "$(dirname "$0")" && pwd)"
COPILOT_DIR="${COPILOT_HOME:-$HOME/.copilot}"
BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
SETTINGS="$COPILOT_DIR/settings.json"

link() {
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    echo "skip: $2 exists and is not a symlink" >&2
    return 0
  fi
  ln -sfn "$1" "$2"
  echo "link: $2"
}

unlink_ours() {
  if [ -L "$1" ] && case "$(readlink "$1")" in "$KIT"/*) true ;; *) false ;; esac; then
    rm "$1"
    echo "removed: $1"
  fi
}

# Edit settings.json with Python. It is JSONC, so a file with comments is left alone
# and the snippet is printed for a manual edit instead.
settings() {
  python3 - "$SETTINGS" "$1" "$KIT/bin/todo-statusline" <<'PY'
import json, sys
from pathlib import Path

path, mode, command = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
try:
    data = json.loads(path.read_text()) if path.exists() else {}
except ValueError:
    print(f"manual: {path} has comments or is not plain JSON. Set this by hand:")
    print(json.dumps({"statusLine": {"type": "command", "command": command}}, indent=2))
    sys.exit(0)

current = data.get("statusLine") or {}
ours = current.get("command") == command
if mode == "install":
    if current and not ours:
        print(f"note: statusLine already runs {current.get('command')!r}.")
        print("      To show both, set TODO_STATUSLINE_PREFIX to that command; see README.")
    data["statusLine"] = {**current, "type": "command", "command": command}
elif ours:
    del data["statusLine"]
else:
    sys.exit(0)
path.parent.mkdir(parents=True, exist_ok=True)
path.write_text(json.dumps(data, indent=2) + "\n")
print(f"updated: {path}")
PY
}

if [ "${1:-}" = "--uninstall" ]; then
  unlink_ours "$COPILOT_DIR/skills/todo"
  unlink_ours "$BIN_DIR/todo"
  unlink_ours "$BIN_DIR/todo-statusline"
  settings uninstall
  echo "Left in place: task lists in $COPILOT_DIR/todos"
  exit 0
fi

mkdir -p "$COPILOT_DIR/skills" "$BIN_DIR"
chmod +x "$KIT/bin/todo" "$KIT/bin/todo-statusline"
link "$KIT/skills/todo" "$COPILOT_DIR/skills/todo"
link "$KIT/bin/todo" "$BIN_DIR/todo"
link "$KIT/bin/todo-statusline" "$BIN_DIR/todo-statusline"
settings install

command -v python3 >/dev/null || echo "missing: python3"
case ":$PATH:" in *":$BIN_DIR:"*) ;; *) echo "note: add $BIN_DIR to PATH" ;; esac
echo "Done. Restart Copilot CLI. If the footer stays empty, see README, 'Verify'."
