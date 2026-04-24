#!/bin/bash

echo "=== Big Investor Project Verification ==="
echo ""

echo "1. Checking project structure..."
if [ -f "project.godot" ]; then
    echo "✅ project.godot found"
else
    echo "❌ project.godot NOT found"
    exit 1
fi

echo ""
echo "2. Checking scripts..."
SCRIPTS=(
    "scripts/tile_type.gd"
    "scripts/tile_data.gd"
    "scripts/player_data.gd"
    "scripts/map_manager.gd"
    "scripts/game_manager.gd"
    "scripts/ui_controller.gd"
    "scripts/main_menu.gd"
    "scripts/player_setup.gd"
)

for script in "${SCRIPTS[@]}"; do
    if [ -f "$script" ]; then
        echo "✅ $script"
    else
        echo "❌ $script NOT found"
    fi
done

echo ""
echo "3. Checking scenes..."
SCENES=(
    "scenes/main_menu.tscn"
    "scenes/player_setup.tscn"
    "scenes/game.tscn"
    "scenes/tile.tscn"
)

for scene in "${SCENES[@]}"; do
    if [ -f "$scene" ]; then
        echo "✅ $scene"
    else
        echo "❌ $scene NOT found"
    fi
done

echo ""
echo "4. Checking Godot installation..."
if command -v godot &> /dev/null; then
    GODOT_VERSION=$(godot --version 2>/dev/null || echo "unknown")
    echo "✅ Godot installed: $GODOT_VERSION"
else
    echo "❌ Godot NOT found in PATH"
fi

echo ""
echo "5. Project summary:"
echo "   - Scripts: $(find scripts -name "*.gd" | wc -l | tr -d ' ') files"
echo "   - Scenes: $(find scenes -name "*.tscn" | wc -l | tr -d ' ') files"
echo "   - Total lines of code: $(find scripts -name "*.gd" -exec wc -l {} + | tail -1 | awk '{print $1}')"

echo ""
echo "=== Verification Complete ==="
