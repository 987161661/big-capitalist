# Big Investor - Development Guide

## 项目概述

大金融家 (Big Investor) - 一款基于Godot 4.x开发的多人对战类大富翁游戏。

## 当前版本功能

### ✅ Phase 1: 核心框架
- [x] 项目初始化（Godot 4.3）
- [x] 基础地图系统
  - 道路、商业区、住宅区、工业区、乡村
  - 城市规划布局
- [x] 玩家移动系统（WASD控制）
- [x] 行动点系统（道路0.5点，城市1.0点）
- [x] 地格类型系统

### ✅ Phase 2: 经济基础
- [x] 地块购买系统
- [x] 租金收取系统
- [x] 玩家破产判定
- [x] 胜利条件判定

### ✅ Phase 3: 银行系统
- [x] 存款功能（2%利率/回合）
- [x] 取款功能
- [x] 贷款功能（8%利率，最高50%资产）
- [x] 利息累计系统

### ✅ Phase 4: 地块升级
- [x] Lv1-Lv4升级系统
- [x] 人流量条件判断
- [x] 升级费用计算
- [x] 视觉反馈

### ✅ Phase 5: 动态经济
- [x] 通货膨胀机制（每15回合10-20%）
- [x] 动态地价计算
- [x] 人流量系统
- [x] 相邻加成系统

### ✅ Phase 6: 多人热座
- [x] 2-4人游戏支持
- [x] 回合管理系统
- [x] WASD移动控制
- [x] 快捷键支持

## 项目结构

```
res://
├── scenes/
│   ├── main_menu.tscn       # 主菜单
│   ├── player_setup.tscn    # 玩家设置
│   ├── game.tscn           # 游戏主场景
│   ├── tile.tscn           # 地格场景
│   └── bank.tscn           # 银行系统
├── scripts/
│   ├── tile_type.gd        # 地格类型枚举
│   ├── tile_data.gd        # 地格数据
│   ├── player_data.gd      # 玩家数据
│   ├── map_manager.gd      # 地图管理
│   ├── game_manager.gd     # 游戏管理
│   ├── ui_controller.gd   # UI控制
│   ├── map_display.gd      # 地图显示
│   ├── tile.gd            # 地格组件
│   ├── bank_system.gd     # 银行系统
│   └── event_bus.gd       # 事件总线
├── resources/
├── project.godot           # 项目配置
└── icon.svg               # 项目图标
```

## 运行项目

### 方法1: 使用Godot编辑器
1. 安装Godot 4.3+
2. 打开Godot编辑器
3. 点击"Import"导入项目
4. 选择项目根目录的`project.godot`文件
5. 点击"Import & Edit"
6. 按F5运行项目

### 方法2: 命令行运行
```bash
cd /path/to/project
godot
```

## 游戏操作

| 按键 | 功能 |
|------|------|
| W/A/S/D | 上下左右移动 |
| Enter | 购买/交互 |
| Space | 结束回合 |
| B | 银行面板 |
| Tab | 查看资产面板 |
| Esc | 打开菜单 |

## 快捷启动

```bash
cd /Users/zian/Documents/trae_projects/glm1
godot
```

## 开发状态

**当前进度**: P0 垂直切片开发中
**下一阶段**: AI 第二版 + 正式结算界面 + 首局引导

### 当前已新增能力
- [x] 单人标准局入口
- [x] 局内银行入口与 `B` 键快捷打开
- [x] 财务风险 UI：净利息、最高收费、风险等级
- [x] 最小可用 AI 回合逻辑
- [x] 主场景“只有 UI”回归问题已修复

### 待开发功能
- [ ] AI 第二版
- [ ] 正式结算界面
- [ ] 首局引导
- [ ] 设置页
- [ ] 股票系统
- [ ] 卡片商店
- [ ] 随机事件系统
- [ ] 音效与打磨

## 技术规格

- **引擎**: Godot 4.3
- **语言**: GDScript
- **渲染**: GL Compatibility
- **目标平台**: macOS (v1.0)

## 近期排障经验

### 1. 出现“只有 UI，棋盘区域一片黑/灰”时先查什么

- 不要先怀疑灯光或相机，先确认 `MapDisplay` 脚本有没有真正加载成功。
- 这次的真实现象不是单纯黑屏，而是 `MapDisplay` 因脚本编译失败退化成普通 `Control`，于是界面里只剩 UI，3D 区域只显示容器默认底色。
- 首查位置：
  - `scripts/map_display.gd`
  - `scripts/ui_controller.gd`
  - `scripts/board_art_library.gd`
  - `scenes/game.tscn`

### 2. 这次问题的根因

- `game.tscn` 和 `ui_controller.gd` 直接硬引用了 `resources/art/ui/icons/*.svg`。
- 命令行直跑 `res://scenes/game.tscn` 时，这些 SVG 对应的 `.godot/imported/*.ctex` 没准备好，就会导致场景资源和脚本 `preload()` 失败。
- `map_display.gd` 和 `board_art_library.gd` 又存在“警告当错误”的类型推断问题，例如 `var foo := ...` 被推断成 `Variant`，在当前项目设置下会直接编译失败。
- 一旦 `map_display.gd` 编译失败，`GameManager` 调用 `map_display.setup()` 就会报 `Nonexistent function 'setup' in base 'Control'`，表面看像视口问题，实际上是脚本根本没挂上。

### 3. 这次有效的修复方式

- 移除 `game.tscn` 中对 SVG 贴图的硬依赖，让界面即使没有导入贴图也能先正常加载。
- 移除 `ui_controller.gd` 中对 SVG 图标的 `preload()`，改成资源缺失时先隐藏图标，而不是让整份脚本编译失败。
- 给 `board_art_library.gd`、`map_display.gd` 中的关键局部变量补显式类型，避免 `Variant` 推断在严格设置下报错。
- `MapDisplay` 中所有 `board_art_library` 的资源调用都要允许失败回退，不能因为外部资源没准备好就把棋盘生成流程打断。

### 4. 关于 SubViewport 的结论

- `SubViewportContainer` 最稳妥的挂载方式，是继续作为 `MapDisplay` 自身的子节点，由 `MapDisplay` 自己管理。
- 不要为了调整层级把它挪到 `CanvasLayer` 根下，这样很容易打乱原本的 `Control` 布局和尺寸同步。
- 当前已经确认下面这些状态正常时，3D 视图就具备工作条件：
  - `viewport_container.visible == true`
  - `viewport_3d.own_world_3d == true`
  - `board_camera.current == true`
  - `board_root` 下确实生成了棋盘节点

### 5. 后续开发必须遵守的规则

- 给 UI 接图片资源时，优先使用“可缺省”的加载方式，不要让核心场景直接依赖尚未完成导入的美术资源。
- 新增 `preload()` 前，先确认该资源在命令行运行和直跑场景时也能稳定加载。
- 修改 GDScript 时，凡是 `Dictionary.get()`、`load()`、复杂表达式结果赋值，优先写显式类型，不要依赖推断。
- 任何会影响主场景启动的改动，必须至少验证两种启动方式：
  - `godot --headless --path <project> --quit`
  - `godot --path <project> res://scenes/game.tscn`
- 如果看到“只有 UI、棋盘不见了”，优先看控制台有没有这几类报错：
  - `Failed to load script`
  - `Parse Error`
  - `Nonexistent function 'setup' in base 'Control'`
  - `referenced non-existent resource`

### 6. 这次问题的核心教训

- 视觉资源接入不能反过来破坏主场景可启动性。
- 对这个项目来说，`能稳定启动并看到棋盘` 的优先级，高于 `UI 资源更精美`。
- 今后接美术资源时必须坚持一条规则：
  - 正式资源优先加载
  - 资源缺失时自动回退到程序化占位表现
  - 绝不允许因为资源未导入而让主界面只剩 UI

## 规格文档

详细游戏规格请参考: `.trae/specs/big-investor-game-spec-v1/spec.md`
