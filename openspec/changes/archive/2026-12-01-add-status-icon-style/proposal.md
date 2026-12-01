## Why

菜单栏图标目前是写死的：文件夹 pin 与命名 group 固定为「folder 轮廓 + 名字 1~2 字」，默认 group 固定为蓝色应用图标（App Icon），用户无法选择。这带来两个实际问题：想要更克制、更像系统原生图标的用户没有入口；多个 App Icon 同时出现时（默认组、setup 态）是一模一样的蓝方块，难以区分。

## What Changes

- 每个文件夹 pin 与 group 的显示设置小节新增「Icon Style」子菜单，可选：
  - **App Icon**：应用图标方块（即当前默认 group 的外观）；
  - **Letters**：folder 轮廓叠加名字 1~2 字（即当前文件夹 pin / 命名 group 的现有外观）。
- App Icon 样式下新增 per-pin 的「Icon Color」选择：6 个预置色（Blue/Purple/Green/Orange/Red/Graphite）+「Custom…」调用系统取色器。颜色自动派生渐变两端、图形与文字对比色、阴影；自定义色做亮度钳制以保证浅色/深色菜单栏下的可读性。
- 颜色仅作用于 App Icon 样式。Letters 是 template 图，继续由系统按浅色/深色菜单栏自动着色，不参与换色。
- 默认值与回退保持现状：字段缺席时文件夹 pin / 命名 group 回退 Letters，默认 group 回退 App Icon；升级后菜单栏外观不变。
- 所有新增持久化字段采用宽松解码，旧数据无损升级。
- BookmarksPin（浏览器书签源）本次不参与，保持「folder + 浏览器 badge」图标。

## Capabilities

### New Capabilities

（无）

### Modified Capabilities

- `folder-alias`: 文件夹 pin 的菜单栏图标新增「图标样式（App Icon / Letters）」与 App Icon 下的 per-pin 颜色选择；别名/名称取字仍作用于 Letters 样式，图标样式与颜色随文件夹显示选项一同持久化。
- `group-pin`: group 的菜单栏图标新增同样的「图标样式 + 颜色」选择；默认 group 的默认样式仍为 App Icon，命名 group 默认仍为 Letters；改名后所选样式与颜色保留，旧数据无损解码。

## Impact

- 代码：`Prefs.swift`（`DisplayOptions` 增加字段与宽松解码）、`GroupStore.swift`（`GroupRecord` 增加字段）、`StatusIcon.swift` / `AppIcon.swift`（图标绘制参数化与共享 helper）、`FolderPin.swift` / `GroupPin.swift`（设置子菜单、图标构建与即时刷新），可能触及 `main.swift` 中重复的 App Icon 构建。
- 持久化：`instanceDisplay`（文件夹显示选项）与 `folderGroups`（group 记录）新增可选字段；无破坏性迁移，但必须避免旧 JSON 解码失败导致既有设置丢失。
- 无外部依赖、无网络、无权限变更。
