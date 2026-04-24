# Big Investor - 快速启动指南

## 🚀 运行游戏

由于Godot命令行在macOS环境下存在一些已知问题，建议使用以下方式启动游戏：

### 方式1: Godot编辑器（推荐）

1. **打开终端**
   ```bash
   cd /Users/zian/Documents/trae_projects/glm1
   ```

2. **启动Godot编辑器**
   ```bash
   godot -e
   ```
   
   或者直接双击 `project.godot` 文件

3. **在编辑器中运行**
   - 按 `F5` 或点击播放按钮 ▶️
   - 游戏将启动并显示主菜单

### 方式2: 导出为可执行文件

1. 在Godot编辑器中
2. 点击 `Project` → `Export`
3. 选择 `Mac OSX`
4. 点击 `Export Project`
5. 选择导出位置
6. 运行生成的 `.app` 文件

## 🎮 游戏操作指南

### 主界面
- **Start Game**: 开始新游戏
- **Settings**: 设置（开发中）
- **Quit**: 退出游戏

### 玩家设置
- 使用滑块选择2-4名玩家
- 点击 "Start Game" 开始

### 游戏内操作

| 按键 | 功能 | 说明 |
|------|------|------|
| **W** | 上移 | 消耗行动点 |
| **A** | 左移 | 消耗行动点 |
| **S** | 下移 | 消耗行动点 |
| **D** | 右移 | 消耗行动点 |
| **Enter** | 购买/交互 | 站在空地上购买，站在自己地上升级 |
| **Space** | 结束回合 | 进入下一玩家回合 |
| **Tab** | 资产面板 | 查看所有玩家资产排名 |
| **Esc** | 菜单 | 打开游戏菜单 |

### 行动点消耗
- 道路地格: 0.5 点/格
- 城市地格: 1.0 点/格
- 乡村地格: 1.0 点/格

### 地产业务
- **购买**: 站在空地上按 Enter
- **升级**: 站在自己地上按 Enter（需满足人流量条件）
- **租金**: 其他玩家路过你的地时支付过路费

### 银行系统
- **存款**: 存入现金赚取2%利息/回合
- **取款**: 随时取回存款
- **贷款**: 可贷款资产50%，利率8%/回合

### 胜利条件
- 让所有其他玩家破产！
- 玩家破产条件: 总资产 < 0

## 🔧 开发状态

### ✅ 已完成功能
- 核心地图系统
- 玩家移动系统
- 行动点系统
- 地产业务（购买、升级、租金）
- 银行系统（存款、取款、贷款）
- 通货膨胀机制
- 动态地价系统
- 多人热座模式

### 🔨 待开发功能
- 股票系统
- 卡片商店
- 随机事件系统
- AI玩家
- 音效和音乐
- 存档/读档功能

## 📝 核心系统测试

项目包含核心系统测试脚本，位于 `scripts/test_core.gd`

要运行测试：
1. 在Godot编辑器中打开项目
2. 在文件系统面板中找到 `test_core.gd`
3. 右键点击 → "Set As Main Scene"
4. 按 F5 运行测试

## 🎯 下一步开发

1. **完善地图可视化**
   - 添加卡通风格地格纹理
   - 实现建筑升级视觉效果
   - 添加玩家角色动画

2. **实现银行UI**
   - 添加银行地格
   - 完善银行交互界面

3. **开发股票系统**
   - 创建证券交易中心
   - 实现股票交易逻辑

4. **添加随机事件**
   - 实现问号地格
   - 添加各类事件效果

## 📚 学习资源

- [Godot 4 文档](https://docs.godotengine.org/en/stable/)
- [GDScript 教程](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/index.html)
- [Godot 4 入门教程](https://www.youtube.com/watch?v=nzhLrGhXgE4)

## 🐛 常见问题

**Q: Godot编辑器启动失败？**
A: 确保已安装Godot 4.3+，可从 [godotengine.org](https://godotengine.org) 下载

**Q: 命令行运行报错？**
A: 这是macOS已知问题，建议使用编辑器模式运行

**Q: 只有 UI 显示，棋盘区域是黑色/灰色，怎么排查？**
A: 按这个顺序查：

1. 先看控制台是否有这些报错：
   - `Failed to load script`
   - `Parse Error`
   - `Nonexistent function 'setup' in base 'Control'`
   - `referenced non-existent resource`
2. 重点检查这些文件：
   - `scripts/map_display.gd`
   - `scripts/board_art_library.gd`
   - `scripts/ui_controller.gd`
   - `scenes/game.tscn`
3. 不要先怀疑灯光或相机。这类现象很多时候不是 3D 真黑屏，而是 `MapDisplay` 脚本编译失败后退化成普通 `Control`，导致界面只剩 UI。
4. 如果最近加过图标、贴图、SVG，优先排查是不是资源硬引用或 `preload()` 让场景加载失败。

**Q: 为什么不要直接给主场景绑未导入的 SVG 或其他美术资源？**
A: 因为主场景里的硬引用一旦指向未完成导入的资源，命令行直跑场景时就可能直接加载失败。更稳妥的做法是：

- UI 资源尽量用可回退的动态加载
- 资源缺失时隐藏图标或显示占位，不要让脚本编译失败
- 不要让非核心美术资源阻断 `game.tscn` 启动

**Q: 修改主场景后，推荐用什么命令快速验证没有把启动搞坏？**
A: 至少跑下面两条：

```bash
cd /Users/zian/Documents/trae_projects/glm1
godot --headless --path /Users/zian/Documents/trae_projects/glm1 --quit
godot --path /Users/zian/Documents/trae_projects/glm1 res://scenes/game.tscn
```

第一条用于检查项目能否正常初始化，第二条用于验证 `game.tscn` 能否直接跑起来。

**Q: 如何导出游戏？**
A: 在编辑器中使用 Project → Export 功能

## 📞 技术支持

查看 `.trae/specs/big-investor-game-spec-v1/spec.md` 了解详细规格

---

**祝你开发愉快！ 🎮**
