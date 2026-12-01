## Context

当前菜单栏图标由两类绘制路径生成：

- `StatusIcon.make(letters:)`：folder 轮廓 + 显示名 1~2 字，`isTemplate = true`，由菜单栏按浅色/深色自动着色。FolderPin 与命名 GroupPin 使用。
- `AppIcon.make(size:)`：程序化绘制的方块（蓝色渐变 + 白色 folder + 蓝色 "MB"），非 template。默认 GroupPin、空态 setup item 使用，且分别在 `GroupPin.swift` 与 `main.swift` 各自做了一次 `make(size: 36)` 再缩放到 20×18。

持久化侧有三处可挂载点：`DisplayOptions`（FolderPin，按路径存在 `instanceDisplay`）、`BookmarkDisplayOptions`（本次不涉及）、`GroupStore.GroupRecord`（按 group 存在 `folderGroups`）。`DisplayOptions` 用合成的 `Codable`，`alias` 之所以能兼容旧数据，是因为它是 `String?`——合成解码对 Optional 属性走 `decodeIfPresent`。`GroupRecord` 则手写了 `init(from:)`，新字段必须显式 `decodeIfPresent`。

约束：菜单栏图标必须同时适配浅色与深色菜单栏；Letters 模板图不能引入固定颜色。

## Goals / Non-Goals

**Goals:**

- FolderPin 与 GroupPin 可独立选择图标样式（App Icon / Letters）与 App Icon 的颜色。
- 不改变任何既有 pin 的默认外观，旧数据无损升级。
- 图标绘制参数化，预置色与自定义色共用一条绘制路径。

**Non-Goals:**

- BookmarksPin 的 browser badge 图标不变。
- 不改空态 setup item 的外观（仅可复用同一构建 helper）。
- 不引入全局主题色或跨 pin 调色板。
- 不处理应用图标里 "MB" 字样的品牌遗留。
- 不为 Letters 样式提供自定义颜色（template 需保留浅深自适应）。

## Decisions

### 1. 用一个 `PinIconConfig` 承载样式与颜色，作为可选字段挂到两个存储结构

```swift
enum PinIconStyle: String, Codable { case appIcon, letters }

struct PinColor: Codable, Equatable {
    var r: Double; var g: Double; var b: Double   // sRGB 0...1
}

struct PinIconConfig: Codable, Equatable {
    var style: PinIconStyle          // 非 optional，缺省时整体回退
    var color: PinColor?             // nil = 默认 Blue
}
```

- `DisplayOptions` 增加 `var icon: PinIconConfig?`。因为是 Optional，合成 `Codable` 会自动 `decodeIfPresent`，旧 JSON 无损；**不要**给 `DisplayOptions` 加非 Optional 的新字段（那会让合成解码在缺 key 时抛错，而 `InstancePrefs.load` 用 `try?` 吞错后返回空字典，导致所有排序/别名清零）。
- `GroupRecord` 增加 `var icon: PinIconConfig?`，在它手写的 `init(from:)` 里补 `icon = try c.decodeIfPresent(PinIconConfig.self, forKey: .icon)`，并加入 `CodingKeys`。

### 2. 默认值是"缺席即现状"，回退规则按 pin 类型区分

- FolderPin：`icon?.style ?? .letters`；颜色 `icon?.color`（nil 视为 Blue）。
- GroupPin：`icon?.style ?? (isDefault ? .appIcon : .letters)`。这保留了默认组的蓝方块，同时让默认组改名后（`isDefault` 变 false）按既有行为回退到字母；若用户显式选过样式则不参与回退。

### 3. 图标构建集中到两个 helper，消除重复

- `AppIcon.make(size:tint:)` 增加可选 `tint: PinColor?`，默认值等于现有蓝色。绘制时由 tint 派生：渐变亮端 = tint 提亮、暗端 = tint 压暗、白色 folder、字色 = tint 的暗化版（画在白色前脸上）、阴影 = 暗端再压暗、sheen 保持白色半透明。
- `StatusIcon` 增加 `appIconImage()`：调用 `AppIcon.make(size: 36, tint:)` 并缩放到 20×18，供 FolderPin/GroupPin/`main.swift` 的 setup item 共用。`StatusIcon.make(letters:)` 保持不变。

### 4. 自定义颜色的亮度钳制在派生入口做一次

对 `PinColor` 转 HSB 后钳制 brightness 到约 `[0.25, 0.85]`，再参与派生（用户选的 hue/saturation 保留）。这样接近纯白/纯黑的输入会被拉回可读区间，预置色本身已在该区间内、不受影响。不额外给方块加描边——白 folder 图形本身提供对比。

### 5. 设置入口挂在每个 pin 已有的 `displaySectionItems()` 上

两个 pin 类型都已有 `displaySectionItems()` 插入「PinFold ▸」子菜单，追加两段：

```
Icon Style ▸  [App Icon | Letters]        （单选，勾选当前）
Icon Color ▸  [Blue][Purple][Green][Orange][Red][Graphite] / Custom…
```

- 颜色菜单项用 12×12 的小色块 `NSImage` 作为 `image`；预置 Blue 写 nil。
- 「Icon Color」子菜单在样式为 Letters 时置灰（`NSMenuItem.isEnabled`）。
- 「Custom…」调用 `NSColorPanel.shared`：设置 `target` 为当前 pin、`action` 为更新方法，面板打开时把当前色回填。面板是全局单例，每次打开前重设 target，避免串到上一个 pin。
- 切换样式或颜色后：写回存储 → 立即重绘 `statusItem.button.image` → 若处于 Settings 打开状态发 `notifyPinsChanged()`（GroupPin 已有此调用；FolderPin 的颜色不影响 Settings 列表，可不发）。

### 6. GroupPin 的持久化写入走 GroupStore

`GroupStore` 增加 `setIcon(_ config: PinIconConfig, for id: UUID)`，写 `groups[i].icon` 后 `save()`；`GroupPin` 的样式/颜色动作调用它，与成员操作共用同一持久化。

## Risks / Trade-offs

- **多个 App Icon 撞脸** → 恰好由 per-pin 颜色缓解；文档提示 App Icon 更适合少量、需区分的场景。
- **旧数据被清空** → 新字段一律 Optional + `decodeIfPresent`；GroupRecord 的手写解码器必须同步补字段，遗漏会让该字段永远为 nil（表现为图标样式设置不生效、重启后丢失），需在验证清单里覆盖「设置后重启仍保留」。
- **NSColorPanel 全局单例** → 每次打开前重设 target/action；面板开启期间若关闭当前 pin，需把 target 置空，避免野指针。
- **浅色/深色菜单栏对比度** → 预置色避开极端明度，自定义色钳制；验证时在两种外观下各截图检查。
- **AppIcon 是非 template** → 换色后不受系统 tint 影响，属于预期行为。

## Migration Plan

- 无数据迁移脚本：新字段均为 Optional，旧 JSON 解码后为 nil，按回退规则解释。
- 回滚：移除新字段后，老版本读到未知 key 会忽略，分组/排序/别名不受影响。

## Open Questions

- 预置 6 色的最终色值（如 Graphite 的具体灰度）可在实现时微调，不影响规格与任务拆分。
