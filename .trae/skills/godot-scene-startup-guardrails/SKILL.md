---
name: "godot-scene-startup-guardrails"
description: "Diagnoses Godot scene startup and render-fallback failures. Invoke when a scene shows only UI, direct scene run fails, or script/resource changes may break startup."
---

# Godot Scene Startup Guardrails

用于处理 Godot 项目里最容易误判的一类问题：

- 进入场景后只有 UI，没有棋盘/地图/3D 画面
- 直觉上像是相机、灯光、`SubViewport`、层级问题
- 但本质上其实是脚本编译失败、资源硬引用失效、或严格类型推断导致脚本没有真正挂载

## 何时调用

- 用户反馈“进入游戏只有 UI，没有实际画面”
- 新增 UI 资源、场景资源、`preload()`、`load()` 后主场景异常
- 修改 GDScript 后主场景还能打开 UI，但核心逻辑节点像“失效”了一样
- 需要验证主场景是否还能稳定启动

## 核心判断

不要先假设是渲染问题。

在 Godot 里，`只有 UI` 往往并不代表相机坏了，而可能代表：

1. 某个关键脚本编译失败
2. 节点退化成基类节点
3. 上层管理器继续调用脚本方法，报出类似：
   - `Nonexistent function 'setup' in base 'Control'`
4. 最终视觉层没有真正初始化，于是只剩 UI 容器在显示

## 本质原因模型

### 1. 脚本编译失败会伪装成渲染故障

典型链路：

- 某脚本新增了有问题的推断变量、无效类型、坏掉的 `preload()`
- Godot 在运行时无法编译该脚本
- 对应节点不再带有预期行为脚本，退化成基类
- 上层逻辑继续按原脚本接口调用
- 画面表现成“场景空了/只有 UI/棋盘没生成”

所以先查脚本是否真正加载成功，再查相机/灯光/视口。

### 2. 严格类型项目里，`:=` 不是低风险写法

在开启严格告警或把相关告警视为错误时，下面这些写法很危险：

- `Dictionary.get()` 结果直接 `:=`
- `load()` 或 `get_node_or_null()` 结果直接 `:=`
- 复杂表达式结果直接 `:=`
- 混合 `null`、对象、字典、数值的推断赋值

因为它们很容易落成 `Variant` 推断，而当前项目可能会直接把这种情况当成编译错误。

结论：

- 核心启动路径中的局部变量，优先显式类型
- 不要把“能运行”建立在推断恰好成功上

### 3. 资源硬依赖会反向破坏启动稳定性

高风险做法：

- 在主场景 `.tscn` 里直接硬绑尚未稳定导入的资源
- 在核心脚本顶部 `preload()` UI 图标、SVG、实验性美术资源

一旦资源缺失或导入状态异常，结果不是“图标不显示”，而可能是：

- 整份脚本编译失败
- 整个场景加载失败
- 主场景退化成“只有 UI”

结论：

- 核心路径优先“可缺省加载”
- 资源缺失时隐藏图标、回退占位、保留主场景可启动

## 标准排障顺序

### 第一步：查控制台，而不是先调镜头

先搜这些报错：

- `Failed to load script`
- `Parse Error`
- `Nonexistent function`
- `referenced non-existent resource`

如果这些报错存在，先修编译和资源，不要先碰相机参数。

### 第二步：验证关键脚本有没有退化

重点检查：

- 核心管理器脚本是否成功挂载
- 关键节点是否还拥有预期方法
- 是否出现“在 `Control` / `Node` 基类上调用自定义方法”的报错

如果出现：

- `Nonexistent function 'setup' in base 'Control'`

就优先判断该节点脚本编译失败，而不是 `setup()` 逻辑本身有 bug。

### 第三步：双启动验证

任何影响主场景启动的改动，都必须至少跑两种验证：

```bash
godot --headless --path <project> --quit
godot --path <project> res://scenes/game.tscn
```

含义：

- 第一条验证项目初始化是否正常
- 第二条验证游戏主场景能否脱离主菜单直接启动

只跑 `F5` 不够，因为有些资源和脚本问题只会在直跑场景时暴露。

### 第四步：最后才看视口和镜头

只有在脚本、资源、启动链都确认正常后，才排查：

- `SubViewportContainer.visible`
- `SubViewport.own_world_3d`
- 相机 `current`
- 棋盘根节点是否实际生成
- UI 控件是否遮挡输入或遮挡画面

## 核心规则

- 主场景稳定启动优先级高于 UI 资源精美度
- 新增 `preload()` 前，先判断该资源是否属于核心启动路径
- 核心启动脚本里优先显式类型，不依赖宽松推断
- 资源接入必须允许失败回退，不能让棋盘生成流程被美术资源拖死
- 出现“只有 UI”时，优先按“脚本没挂上”而不是“相机坏了”思考

## 交付前检查清单

- 是否新增了任何主场景硬引用资源
- 是否给关键局部变量写了显式类型
- 是否跑过 `headless --quit`
- 是否跑过直启 `game.tscn`
- 是否确认关键节点没有退化成基类
- 是否确认资源缺失时仍会回退到占位表现
