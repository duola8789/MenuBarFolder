# folder-alias Specification

## Purpose
为固定在菜单栏的文件夹提供纯展示层的自定义名称（别名），覆盖菜单栏图标、tooltip 与下拉菜单标题，不触碰真实文件系统。

## Requirements

### Requirement: 别名仅影响展示层

系统 SHALL 在固定文件夹存在别名时，将该别名用于状态栏按钮 tooltip、下拉菜单中该文件夹的标题及其菜单项 tooltip；当该文件夹的菜单栏图标样式为 Letters 时，别名 SHALL 同时用于图标字母。磁盘上的真实目录名 MUST NOT 受任何影响。别名不存在时，系统 SHALL 回落到目录原始显示名；名称类展示（tooltip、菜单标题）MUST 与本能力引入前一致，图标取字遵循「图标字母对宽字符的适配」要求。

#### Scenario: 设置别名后各展示点更新
- **WHEN** 用户为固定文件夹 `~/project` 设定别名「代码库」，且其图标样式为 Letters
- **THEN** 菜单栏图标字母、按钮 tooltip、菜单标题、菜单项 tooltip 均显示「代码库」
- **THEN** 磁盘上该目录仍名为 `project`，其内容与路径不变

#### Scenario: 无别名文件夹名称展示保持原行为
- **WHEN** 用户从未为某固定文件夹设置别名（或已清除）
- **THEN** tooltip 与菜单标题显示目录原始显示名，与本能力引入前行为一致

#### Scenario: 宽字符名文件夹的图标取字顺带修复
- **WHEN** 某固定文件夹名为「项目」且从未设置别名，图标样式为 Letters
- **THEN** 图标字母显示「项」（引入本能力前为「项目」，2 个 11pt 汉字约 22pt，溢出 22×18pt 图标画布）

#### Scenario: App Icon 样式下别名不影响图标画面
- **WHEN** 用户把某固定文件夹的图标样式设为 App Icon 并为其设定别名「代码库」
- **THEN** 菜单栏图标显示应用图标、不含字母，按钮 tooltip 与菜单标题仍显示「代码库」

#### Scenario: 超长别名在菜单标题截断
- **WHEN** 别名长度超过 30 字符
- **THEN** 菜单标题按现有标题截断逻辑省略号化展示，不撑破菜单布局

### Requirement: 别名即时生效

系统 SHALL 在别名设定或清除后无需重启应用，立即更新按钮 tooltip；当图标样式为 Letters 时，菜单栏图标字母 SHALL 同时立即更新。菜单标题在下次打开菜单时显示新值。

#### Scenario: 设定别名后图标立即刷新
- **WHEN** 图标样式为 Letters 的用户在别名编辑窗口确认新别名
- **THEN** 菜单栏上的图标字母与 hover tooltip 立即反映新别名，无需重启应用

### Requirement: 别名持久化

系统 SHALL 将别名与该文件夹的其余显示选项（排序、分组）一同按文件夹路径持久化。应用重启后别名 SHALL 保留。已存在的、不含别名字段的旧持久化数据 SHALL 能被正常读取，既有的排序与分组设置 MUST NOT 丢失。

#### Scenario: 重启后别名保留
- **WHEN** 用户设定别名后退出并重新启动应用
- **THEN** 该文件夹的菜单展示仍使用该别名

#### Scenario: 旧数据无损升级
- **WHEN** 应用升级到含本能力的版本，且 UserDefaults 中已存在该文件夹不含别名字段的旧显示选项数据
- **THEN** 旧数据正常解码，排序与分组设置保持原值，别名视为未设置

### Requirement: 别名编辑入口

系统 SHALL 在每个固定文件夹的「MenuBarFolder ▸」应用子菜单内的显示设置小节中提供「Rename…」入口，点击后弹出独立文本编辑窗口；窗口打开时 SHALL 预填当前生效的别名（未设置为空）。确认后别名生效；用户提交仅含空白字符的输入时，系统 SHALL 视为清除别名（回落原始显示名）。取消编辑 MUST NOT 改变当前生效的别名。

#### Scenario: 通过菜单入口设定别名
- **WHEN** 用户在该文件夹菜单「MenuBarFolder ▸」子菜单的显示设置小节点击「Rename…」，在弹出窗口输入「代码库」并确认
- **THEN** 别名按上文要求生效并持久化

#### Scenario: 编辑窗口预填当前别名
- **WHEN** 别名已为「代码库」的用户再次打开「Rename…」窗口
- **THEN** 文本框预填「代码库」

#### Scenario: 取消编辑不改变别名
- **WHEN** 用户在编辑窗口修改了文本但点击「取消」
- **THEN** 当前生效的别名保持不变

#### Scenario: 清空输入清除别名
- **WHEN** 用户在编辑窗口清空文本（或仅输入空格）并确认
- **THEN** 别名被清除，各展示点回落目录原始显示名

### Requirement: 图标字母对宽字符的适配

当用于图标字母的显示名以宽字符（如 CJK 表意文字）开头时，系统 SHALL 取 1 个字符作为图标字母；以窄字符（如拉丁字母）开头时 SHALL 取 2 个字符，以避免字母溢出 22×18 pt 的图标画布。

#### Scenario: 中文别名取单字
- **WHEN** 别名为「代码库」
- **THEN** 菜单栏图标字母显示「代」

#### Scenario: 拉丁别名取两字母
- **WHEN** 别名为 `Codebase`
- **THEN** 菜单栏图标字母显示「Co」

### Requirement: 别名参与排序

目录内容排序 SHALL 使用「显示名」作为名称类排序键：条目有别名时取别名，无别名时
取目录原始显示名（后者行为与本能力引入前一致）。Sort by name 模式 SHALL 按显示
名升序排列；date added / date modified / size 模式的名称平局回退 SHALL 同样按
显示名排列。folders on top 分组、组间分隔线与 maxItems 截断 SHALL 按显示名排
序后的顺序生效。别名设定或清除后，菜单下次打开的目录刷新完成时，条目顺序 SHALL
按最新显示名排列（无需重启应用；打开首帧沿用上次快照属正常）。

#### Scenario: Sort by name 按别名排序

- **WHEN** pin 目录下存在子目录 `api-server`（别名 `gateway`）与 `blog`、
  `chinasource-server`，排序为 Sort by name
- **THEN** 该行按显示名 `gateway` 参与排序，位于 `blog` 之后、
  `chinasource-server` 之前，而非按原始名 `api-server` 排在最前

#### Scenario: 平局回退按显示名

- **WHEN** 排序为 date modified 且两个子目录修改时间相同（如 `api` 设别名
  `zeta`，与 `beta` 同 mtime），两者显示名先后关系与原始名相反
- **THEN** 平局回退按显示名排列两者（`beta` 在前，显示名为 `zeta` 的行在后）

#### Scenario: folders on top 分组与截断跟显示名走

- **WHEN** folders on top 开启且 Sort by name，有别名的子目录因别名排位变化越
  过截断边界
- **THEN** 文件夹组内顺序与「+N more」截断均按显示名排序后的顺序生效

#### Scenario: 清除别名后回落原位

- **WHEN** 用户清除某子目录的别名并重新打开菜单
- **THEN** 该子目录按目录原始显示名重新参与排序，顺序回落

#### Scenario: 别名变更后重开菜单顺序更新

- **WHEN** 用户为某子目录设定（或修改）别名后关闭并重新打开菜单
- **THEN** 菜单打开后目录刷新完成时，条目顺序按新显示名排列，无需重启应用

### Requirement: 文件夹 pin 的菜单栏图标样式

系统 SHALL 在每个文件夹 pin 的「PinFold ▸」应用子菜单的显示设置小节提供「Icon Style」选择，可选两种样式：

- **App Icon**：显示应用图标方块（与空态 setup 菜单图标同源同规格，不含字母）。
- **Letters**：folder 轮廓叠加显示名（有别名时取别名）的 1~2 个字符，取字规则沿用「图标字母对宽字符的适配」要求。

未设置过（含旧数据缺失该字段）的文件夹 pin，图标样式 SHALL 默认为 Letters，与本能力引入前保持一致。切换样式后 SHALL 立即重绘该 pin 的菜单栏图标并保留按钮 tooltip 内容，无需重启应用；所选样式 SHALL 与其他显示选项一同按文件夹路径持久化。

#### Scenario: 默认样式为 Letters
- **WHEN** 用户升级到含本能力的版本，且某文件夹 pin 从未设置过图标样式
- **THEN** 其菜单栏图标仍为 folder 轮廓叠加字母，与本能力引入前一致

#### Scenario: 切换到 App Icon 立即生效
- **WHEN** 用户在文件夹 pin 的「Icon Style」中选「App Icon」
- **THEN** 该 pin 的菜单栏图标立即变为应用图标方块，tooltip 保持为该文件夹的显示名，无需重启

#### Scenario: 切回 Letters 后字母跟随当前显示名
- **WHEN** 某文件夹已设别名「代码库」，用户先把图标样式切到 App Icon，再切回 Letters
- **THEN** 菜单栏图标立即变回 folder 轮廓并显示「代」

#### Scenario: 图标样式重启后保留
- **WHEN** 用户把某文件夹 pin 的图标样式设为 App Icon 后退出并重新启动应用
- **THEN** 该 pin 的菜单栏图标仍为应用图标方块

### Requirement: App Icon 样式的图标颜色

当文件夹 pin 的图标样式为 App Icon 时，系统 SHALL 提供「Icon Color」选择，选项 SHALL 包含 Blue（默认）、Purple、Green、Orange、Red、Graphite 六个预置色，以及「Custom…」入口调用系统取色器选择任意颜色。所选颜色 MUST 自动派生图标的渐变、图形与文字的对比色以及阴影，使文字与图形在该颜色上保持可读；自定义颜色 SHALL 经亮度钳制，以保证图标在浅色与深色菜单栏背景下均可辨认，MUST NOT 提供导致不可读的纯白或纯黑效果。颜色选择仅对 App Icon 样式生效：当样式为 Letters 时，「Icon Color」入口 SHALL 不可用（置灰），但已选颜色值 SHALL 保留，以便切回 App Icon 时恢复。

#### Scenario: 选择预置色立即生效
- **WHEN** 图标样式为 App Icon 的用户在「Icon Color」中选择 Green
- **THEN** 该 pin 的菜单栏图标立即变为绿色系应用图标，无需重启

#### Scenario: 自定义颜色
- **WHEN** 用户在「Icon Color」中点「Custom…」，在系统取色器中选择一个颜色并确认
- **THEN** 该 pin 的菜单栏图标立即按该颜色重绘，渐变与文字对比色自动派生

#### Scenario: 自定义颜色的亮度被钳制
- **WHEN** 用户在系统取色器中选择接近纯白或接近纯黑的颜色
- **THEN** 图标实际渲染使用经亮度钳制后的颜色，保证在浅色与深色菜单栏下均可辨认

#### Scenario: Letters 样式下颜色入口不可用且值保留
- **WHEN** 图标样式为 App Icon 且已选 Purple 的用户把样式切到 Letters
- **THEN** 「Icon Color」入口置灰不可选，切回 App Icon 时图标恢复为 Purple

### Requirement: 图标样式与颜色的持久化与兼容

文件夹 pin 的图标样式与颜色 SHALL 与该文件夹的其余显示选项（排序、分组、别名）一同按文件夹路径持久化，应用重启后保留。已存在的、不含图标样式或颜色字段的旧持久化数据 SHALL 能被正常读取，既有的排序、分组与别名设置 MUST NOT 丢失；缺失图标字段时按本能力的默认值解释（样式回退 Letters，颜色回退默认 Blue）。

#### Scenario: 旧数据无损升级
- **WHEN** 应用升级到含本能力的版本，且 UserDefaults 中已存在某文件夹不含图标样式与颜色字段的旧显示选项数据
- **THEN** 旧数据正常解码，排序、分组与别名保持原值，图标样式视为 Letters、颜色视为默认 Blue

#### Scenario: 重启后图标样式与颜色保留
- **WHEN** 用户为某文件夹 pin 设定 App Icon 样式与 Red 颜色后退出并重新启动应用
- **THEN** 该 pin 的菜单栏图标仍为红色系应用图标，图标样式与颜色均保留
