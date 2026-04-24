#!/bin/zsh

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"

if command -v godot >/dev/null 2>&1; then
  GODOT_BIN="$(command -v godot)"
elif [ -x "$HOME/.local/bin/godot" ]; then
  GODOT_BIN="$HOME/.local/bin/godot"
elif [ -x "/Applications/Godot.app/Contents/MacOS/Godot" ]; then
  GODOT_BIN="/Applications/Godot.app/Contents/MacOS/Godot"
else
  osascript -e 'display alert "无法启动游戏" message "没有找到 Godot 可执行文件。请先安装 Godot，或把 godot 加到 PATH。"' || true
  exit 1
fi

cd "$PROJECT_DIR"
exec "$GODOT_BIN" --path "$PROJECT_DIR"
