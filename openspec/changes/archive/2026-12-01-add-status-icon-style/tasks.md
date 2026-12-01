## 1. 准备与数据模型

- [x] 1.1 确认构建环境：`xcode-select -p` 指向 Xcode.app（CLT 缺 SwiftUIMacros 插件），`swift build` 通过
- [x] 1.2 在 `Prefs.swift` 新增 `PinIconStyle`（appIcon / letters）、`PinColor`（sRGB r/g/b）、`PinIconConfig`（style + 可选 color），并验证各类型可按 JSON 编解码、往返相等
- [x] 1.3 给 `DisplayOptions` 增加 `var icon: PinIconConfig?`，验证用不含 `icon` 键的旧 JSON 解码时 `icon` 为 nil、`sort`/`foldersOnTop`/`alias` 保持原值
- [x] 1.4 给 `GroupRecord` 增加 `icon` 字段与 `CodingKeys` 条目，在手写 `init(from:)` 中用 `decodeIfPresent` 读取，验证不含该键的旧 group JSON 仍能解码、`isDefault`/`members` 不变
- [x] 1.5 在 `GroupStore` 增加 `setIcon(_:for:)` 写入并 `save()`，验证写入后重新 `load()` 能读回同样的配置

## 2. 图标绘制

- [x] 2.1 给 `AppIcon.make(size:)` 增加 `tint: PinColor?` 参数（缺省等于现有蓝色），把渐变两端、字色、阴影改为由 tint 派生，验证调用默认路径时生成的图标与改动前外观一致
- [x] 2.2 在 tint 入口实现亮度钳制（HSB brightness 拉到可读区间），验证接近纯白/纯黑的输入会被拉回且 hue 保留
- [x] 2.3 新增 `StatusIcon.appIconImage(tint:)`，内部调用 `AppIcon.make(size: 36)` 并缩放到 20×18；把 `GroupPin` 与 `main.swift` setup item 中重复的构建改为调用它，验证默认 group 与空态图标外观不变
- [x] 2.4 验证 `StatusIcon.make(letters:)` 与 `make(browserIcon:)` 未受影响（Letters 与书签图标照旧、模板属性保持）

## 3. FolderPin 接线

- [x] 3.1 `FolderPin` 的图标构建改为按 `options.icon` 选择：App Icon 走 `appIconImage(tint:)`，Letters 走 `make(letters:)`，缺省回退 Letters；验证新旧数据下默认外观不变
- [x] 3.2 在 `FolderPin.displaySectionItems()` 增加「Icon Style ▸」单选子菜单（勾选当前项），选中后写回 `persistOptions()` 并调用 `refreshChrome()`，验证切样式即时生效
- [x] 3.3 增加「Icon Color ▸」子菜单（6 预置色 + Custom…，带小色块图，Letters 时置灰）；预置 Blue 存 nil，验证选色后图标立即变色、切到 Letters 后入口置灰且切回 App Icon 颜色恢复
- [x] 3.4 「Custom…」接入 `NSColorPanel.shared`，设置 target/action 并把当前色回填；验证拖动取色时图标实时更新，关闭面板/切换 pin 后不串色

## 4. GroupPin 接线

- [x] 4.1 `GroupPin.iconImage` 改为按 `record.icon` 选择，缺省回退 `isDefault ? appIcon : letters`；验证默认 group 仍为蓝方块、命名 group 仍为字母
- [x] 4.2 在 `GroupPin.displaySectionItems()` 增加「Icon Style ▸」与「Icon Color ▸」，动作经 `GroupStore.setIcon` 持久化并 `refreshChrome()`；验证切换即时生效、重启后保留
- [x] 4.3 验证默认 group 切到 Letters 后显示组名字母、颜色入口置灰；改名后已选的 App Icon + 颜色不被清除
- [x] 4.4 处理 `NSColorPanel` 与 GroupPin 的生命周期：pin 关闭时把面板 target 置空，验证关闭 group 后拖动取色不会访问已释放对象

## 5. 集成验证

- [x] 5.1 用旧版本留下的 `instanceDisplay` / `folderGroups` UserDefaults 快照启动新版，验证排序、分组、别名、成员、默认组身份全部保留
- [x] 5.2 分别给 FolderPin、命名 group、默认 group 设置 App Icon 与 6 个预置色，在浅色与深色菜单栏下各截图，验证文字/图形可辨认
- [x] 5.3 设置样式与颜色后退出重启，验证 FolderPin 与 group 的图标完全恢复
- [x] 5.4 运行 `openspec validate add-status-icon-style --strict` 并确认通过
