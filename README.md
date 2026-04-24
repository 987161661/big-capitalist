# Big Investor

基于 Godot 4.x 开发的多人对战类大富翁游戏原型。

## 快速开始

### 方式 1：使用 Godot 编辑器

```bash
cd /Users/zian/Documents/trae_projects/glm1
godot -e
```

- 打开后按 `F5` 运行项目
- 主场景为 `res://scenes/main_menu.tscn`

### 方式 2：直接验证游戏主场景

```bash
cd /Users/zian/Documents/trae_projects/glm1
godot --headless --path /Users/zian/Documents/trae_projects/glm1 --quit
godot --path /Users/zian/Documents/trae_projects/glm1 res://scenes/game.tscn
```

- 第一条命令用于验证项目能正常初始化
- 第二条命令用于验证 `game.tscn` 能直接启动

## 文档导航

- `STARTUP_GUIDE.md`：启动方式、游戏操作、常见问题
- `DEVELOPMENT.md`：开发手册、项目结构、近期排障经验
- `.trae/specs/big-investor-game-spec-v1/spec.md`：详细规格文档

## 最近踩坑提醒

### 只有 UI 显示，棋盘不显示时

- 先查控制台有没有 `Failed to load script`
- 先查控制台有没有 `Parse Error`
- 先查控制台有没有 `Nonexistent function 'setup' in base 'Control'`
- 先查控制台有没有 `referenced non-existent resource`
- 重点检查 `scripts/map_display.gd`、`scripts/board_art_library.gd`、`scripts/ui_controller.gd`、`scenes/game.tscn`

### 为什么不要给主场景直接绑未导入资源

- `game.tscn` 里的硬引用如果指向未完成导入的 SVG 或贴图，可能直接导致场景启动失败
- UI 资源优先使用可回退的动态加载
- 资源缺失时允许隐藏图标或显示占位，不要让核心场景跟着挂掉

### GDScript 编写约定

- 对 `Dictionary.get()`、`load()`、复杂表达式结果优先写显式类型
- 在当前项目设置下，类型推断落成 `Variant` 可能会被当成错误
- 任何会影响主场景启动的改动，至少执行一次上面的两条验证命令

## 当前状态

- 已完成：地图系统、玩家移动、行动点、地产购买/升级、银行系统、动态经济、多人热座
- 待扩展：股票系统、卡片商店、随机事件、AI 玩家、音效音乐、存档读档
