# easy_design_system

[![CI](https://github.com/kyinwind/easy_design_system/actions/workflows/ci.yml/badge.svg)](https://github.com/kyinwind/easy_design_system/actions/workflows/ci.yml)

easy_design_system 是一套面向 Flutter 多平台应用的设计系统，是 Swift 版 [EasyDesignSystem](https://github.com/kyinwind/EasyDesignSystem) 的忠实移植。它使用统一的语义 API，让 Android、iOS、macOS、Windows、Linux 与 Web 应用快速获得一致的界面，同时为特殊页面保留完整的精细控制能力。两边的 JSON 主题 schema 完全兼容，同一份主题文件可以在 SwiftUI 与 Flutter 应用之间复用。

- Flutter ≥ 3.27 / Dart ≥ 3.6
- 纯 Dart，无 platform channel，无三方运行时依赖
- API 前缀：`Eds`
- 亮暗双外观、交互形态自适应、无障碍大字号自适应

## 1. 设计理念

### 调用方描述"这是什么"

业务代码更适合表达页面结构和业务语义，而不是重复声明颜色、padding、圆角和阴影。

```dart
Column(
  children: [
    // 业务内容
  ],
).easyDesign(style: EdsEasyStyle.card);
```

调用方只说明这是一张 Card，easy_design_system 负责将它映射为卡片的内边距、语义背景、圆角、边框和阴影。

### ColorScheme 2.0：色系与风格分离

颜色也使用语义模型。Seed 回答“是什么色系”，Color Style 回答“这套色系呈现得多浓烈或多淡雅”，组件只读取最终的 Semantic Color Role：

```mermaid
flowchart LR
    Seeds["五类 Seed<br/>Brand · Information · Success · Warning · Danger"] --> HCT["Material Color Utilities<br/>HCT Tonal Palette"]
    HCT --> Tone["Light / Dark Tone Mapping"]
    Style["Color Style JSON<br/>默认 · 浓烈 · 淡雅 · 自定义"] -->|"Tone 与交互态"| Tone
    Tone --> Semantic["Semantic Colors"]
    Style -->|"可选 contentColors"| Semantic
    Override["Theme semanticOverrides"] -->|"最高优先级"| Semantic
    Semantic --> Components["按钮 · 徽标 · 表面 · 边框 · 文字"]
```

同一个橙色 Seed 可以选择不同风格，不需要修改组件代码。风格 JSON 定义 Tone 映射、hover/pressed 偏移以及可选的文字与图标前景色；未配置的前景角色继续由 HCT 色调盘自动生成。内置风格同时验证浅色、深色和 WCAG AA 正文对比度。

### 易用 API 与精细 API 并行

easy_design_system 提供两层 API：

| API | 适合场景 | 调用方负责 | easy_design_system 负责 |
| --- | --- | --- | --- |
| Easy API | 大多数普通页面 | 声明 Page、Section、Group、Card 等语义 | 整体色彩、宽度、padding 和表面层级 |
| 精细 API | 特殊布局、定制页面、底层组件 | 选择组件、Token 和具体参数 | 提供一致的 Token、组件和渲染原语 |

两层 API 不互相排斥。一个页面可以用 Easy API 管理整体层级，内部继续使用 `EdsButton`、`EdsBadge`、`EdsSettingRow` 等业务语义组件。

### 最佳实践不等于"所有地方都填色"

Page、Content、Section 和 Plain 默认继承宿主背景，让 `Scaffold`/`Material` 的外观和原有容器层级自然生效。Group 和 Card 只在需要表达内容分组或独立层级时绘制自适应语义表面。

### Easy API 只作用于组合容器

Easy API 不定义 `.button` 或 `.text` 这类叶子样式。按钮的确定、次要、危险等含义仍由调用方显式提供：

```dart
EdsButton('确定', role: EdsButtonRole.primary, action: confirm);

EdsButton('删除', role: EdsButtonRole.danger, action: delete);
```

## 2. 安装

> 本包不发布到 pub.dev。注意：pub.dev 上的 `easy_design_system` 是另一个无关的包，**不要**对它执行 `flutter pub add easy_design_system`。

方式一：本地路径依赖（推荐，自己的项目与本仓库在同一台机器上时，改动即时生效）：

```yaml
dependencies:
  easy_design_system:
    path: ../easy_design_system
```

方式二：Git 依赖（其他机器、CI 或宿主 App 使用正式版本时推荐）：

```yaml
dependencies:
  easy_design_system:
    git:
      url: https://github.com/kyinwind/easy_design_system.git
      ref: 0.4.0
```

然后在 Dart 文件中导入：

```dart
import 'package:easy_design_system/easy_design_system.dart';
```

> 当前正式版本为 `0.4.0`（ColorScheme 2.0 Breaking Release）。如需体验尚未发布的改动，可将 `ref` 改为 `main`。

## 3. 使用向导

如果你只想快速开始，完成下面两个步骤就可以使用 easy_design_system。后续章节都是更详细的规则、定制能力和组件参考，可以需要时再阅读。

### 步骤一：在 App 初始化时配置主题

在 `main()` 中完成一次全局配置，并用 `EdsThemeScope` 包裹 `MaterialApp`：

```dart
import 'package:easy_design_system/easy_design_system.dart';
import 'package:flutter/material.dart';

void main() {
  // 最常见的主题定制只需要替换 Brand Seed。
  EdsTheme.instance.configureTheme(
    seeds: const EdsColorSeedOverrides(
      brand: Color(0xFF0000FF),
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return EdsThemeScope(
      // 不显式传 theme 时，Scope 订阅全局主题；
      // 之后修改 EdsTheme.instance 会让整棵子树自动重建。
      child: MaterialApp(
        theme: ThemeData(fontFamily: 'PingFang SC'),
        home: const SettingsPage(),
      ),
    );
  }
}
```

如果不想手动配置 Token，也可以直接选择预设主题：

```dart
void main() {
  EdsTheme.instance.applyPreset(EdsPresetTheme.orange);
  runApp(const MyApp());
}
```

当前提供 `defaultTheme`、`blue`、`orange` 和 `purple`，其中 `blue` 是 `defaultTheme` 的别名。不配置时使用内置默认主题，零配置即可启动。

### 步骤二：用 Easy API 编写页面

编写页面时，只需要记住这个常用层级：

```text
Page
└── Section
    ├── Group
    │   └── Row / Toggle / Button
    └── Card
        └── 业务内容
```

- Page 是页面根内容，使用 `.easyDesign()`。
- Section 是页面中的一个信息区块，使用 `.easyDesign(style: EdsEasyStyle.section)`。
- Group 把同一功能的内容组织在一起，使用 `.easyDesign(style: EdsEasyStyle.group)`。
- Card 用于需要独立视觉层级的内容，使用 `.easyDesign(style: EdsEasyStyle.card)`。

下面是一个可直接参考的完整设置页：

```dart
import 'package:easy_design_system/easy_design_system.dart';
import 'package:flutter/material.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _automaticUpdates = true;

  void _purchase() {
    // 执行业务操作
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const EdsPageTitle('设置', subtitle: '管理应用偏好'),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const EdsSectionTitle('通用'),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EdsSettingRow(
                      '自动更新',
                      subtitle: '定期检查是否有新版本。',
                      trailing: EdsToggle(
                        isOn: _automaticUpdates,
                        label: '启用',
                        onChanged: (value) =>
                            setState(() => _automaticUpdates = value),
                      ),
                    ),
                  ],
                ).easyDesign(style: EdsEasyStyle.group),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const EdsSectionTitle(
                      '专业版',
                      subtitle: '解锁更多高级功能。',
                    ),

                    Row(
                      children: [
                        const EdsBadge('推荐', style: EdsBadgeStyle.brand),
                        const Spacer(),
                        EdsButton(
                          '立即升级',
                          role: EdsButtonRole.primary,
                          action: _purchase,
                        ),
                      ],
                    ),
                  ],
                ).easyDesign(style: EdsEasyStyle.card),
              ],
            ).easyDesign(style: EdsEasyStyle.section),
          ],
        ).easyDesign(),
      ),
    );
  }
}
```

这个页面中：

- `.easyDesign()` 自动应用页面 padding、居中的最大宽度和主题前景色。
- `.section` 建立页面区块的垂直节奏。
- `.group` 自动应用轻量语义背景、padding 和圆角。
- `.card` 自动应用卡片背景、padding、圆角、边框和阴影。
- `EdsButton(role:)` 和 `EdsBadge(style:)` 仍由业务代码指定"主要操作"或"强调状态"等语义。

> Easy API 不会自动添加滚动、导航和页面标题，因为这些属于页面结构，应由调用方决定。

到这里就已经完成了 easy_design_system 的基本接入。需要更多场景、局部覆盖、主题或精细组件时，再继续阅读后面的章节。

## 4. Easy API

### 最小用法

`.easyDesign()` 默认等价于 `.easyDesign(style: EdsEasyStyle.page)`：

```dart
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const EdsPageTitle('设置'),

        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const EdsLabelText('自动更新'),
            EdsToggle(
              isOn: true,
              label: '启用',
              onChanged: (value) {},
            ),
          ],
        ).easyDesign(style: EdsEasyStyle.group),
      ],
    ).easyDesign();
  }
}
```

Page 会应用主题环境、默认文本样式、页面 padding 和居中的最大内容宽度。

> `.easyDesign(style: EdsEasyStyle.page)` 是样式修饰器，不会隐式添加滚动、导航或页面标题。需要完整页面骨架时可以使用后文的 `EdsPage`。

### 六种语义场景

| 场景 | 用途 | 默认行为 |
| --- | --- | --- |
| `EdsEasyStyle.page` | 普通页面根内容 | 页面 padding、最大宽度 880、居中、继承背景 |
| `EdsEasyStyle.content` | 已位于导航或滚动容器内的内容 | 轻量 padding、填满可用宽度、继承背景 |
| `EdsEasyStyle.section` | 页面中的信息区块 | 垂直节奏、填满可用宽度、继承背景 |
| `EdsEasyStyle.group` | 同一功能的内容集合 | 分组 padding、subtle 语义表面、圆角、无阴影 |
| `EdsEasyStyle.card` | 需要独立视觉层级的内容 | 卡片 padding、语义表面、圆角、边框和阴影 |
| `EdsEasyStyle.plain` | 只希望子树跟随主题 | 仅应用主题和文本样式，不改变几何尺寸 |

一个常规页面的层级通常是：

```text
Page
└── Section
    ├── Group
    │   └── Row / Toggle / Button
    └── Card
        └── 业务内容
```

### Page、Section、Group 和 Card

```dart
SingleChildScrollView(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const EdsPageTitle('设置', subtitle: '管理应用偏好'),

      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EdsSectionTitle('通用'),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EdsSettingRow(
                '自动更新',
                trailing: EdsToggle(
                  isOn: isEnabled,
                  label: '启用',
                  onChanged: (value) {},
                ),
              ),
            ],
          ).easyDesign(style: EdsEasyStyle.group),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const EdsLabelText('专业版功能'),
              EdsButton('升级', role: EdsButtonRole.primary, action: purchase),
            ],
          ).easyDesign(style: EdsEasyStyle.card),
        ],
      ).easyDesign(style: EdsEasyStyle.section),
    ],
  ).easyDesign(),
)
```

### 局部覆盖

Easy API 只开放少量高频覆盖，避免将易用入口重新扩张成另一套 Token API：

```dart
ContentView().easyDesign(
  style: EdsEasyStyle.page,
  options: const EdsEasyOptions(
    padding: EdsSpace.xl,
    maxContentWidth: EdsEasyWidth.fixed(960),
    background: EdsEasyVisibility.visible,
  ),
);
```

#### Padding

```dart
padding: EdsSpace.automatic // 使用场景的默认配方
padding: EdsSpace.none      // 明确取消 padding
padding: EdsSpace.xl        // 使用当前主题 spacing.xl
```

可用语义间距为 `EdsSpace.xxs`、`xs`、`sm`、`md`、`lg`、`xl`、`xxl` 和 `xxxl`。

#### 内容宽度

```dart
maxContentWidth: EdsEasyWidth.automatic
maxContentWidth: EdsEasyWidth.fixed(960)
maxContentWidth: EdsEasyWidth.unlimited
```

#### 背景策略

```dart
background: EdsEasyVisibility.automatic
background: EdsEasyVisibility.visible
background: EdsEasyVisibility.hidden
```

`automatic` 使用场景配方。`visible` 要求绘制对应的语义表面，`hidden` 要求继承父容器背景。

### 嵌套 Easy API

每次显式调用都会生效：

```dart
Column(
  children: [
    const DetailView().easyDesign(style: EdsEasyStyle.card),
  ],
).easyDesign();
```

系统不会猜测或去重调用方的语义。常规页面保持 Page → Section → Group/Card 两到四层即可。

### 平台自动适配

同一份页面代码可以直接用于移动端和桌面端，无需在业务层判断平台：

```dart
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EdsPageTitle('账户'),
          EdsSettingRow(
            '自动同步',
            trailing: EdsToggle(
              isOn: true,
              label: '启用',
              onChanged: (value) {},
            ),
          ).easyDesign(style: EdsEasyStyle.group),
        ],
      ).easyDesign(style: EdsEasyStyle.page),
    );
  }
}
```

easy_design_system 会按运行平台自动选择交互档案：

| 运行环境 | 默认档案 | 主要行为 |
| --- | --- | --- |
| Android / iOS / 移动端 Web | Touch | 44pt 最小触控目标、紧凑或常规页面边距 |
| macOS / Windows / Linux 桌面 | Pointer | 保留桌面端紧凑控件、启用 Hover 增强 |
| 触屏 + 键盘混合设备 | 不自动判定 | 需要时显式指定 `hybrid`（见下） |

页面在紧凑宽度下默认使用 16pt 边距，在常规宽度下默认使用 32pt 边距，内容最大宽度默认是 880pt。显式传入 Easy API 的 `padding` 或 `maxContentWidth` 时，显式值始终优先。

通常不需要覆盖自动判断；预览特殊环境或构建自定义容器时，可以在局部指定档案：

```dart
ContentView().easyDesignInteractionProfile(EdsInteractionProfile.touch);
```

也可以通过主题统一调整自适应值：

```dart
EdsTheme.instance.configure((theme) {
  return theme.copyWith(
    tokens: theme.tokens.copyWith(
      adaptiveLayout: theme.tokens.adaptiveLayout.copyWith(
        compactPagePadding: 20,
        regularPagePadding: 36,
        readableContentMaxWidth: 960,
        minimumTouchTarget: 44,
      ),
    ),
  );
});
```

## 5. 主题

### 全局主题

建议在 `main()` 阶段完成全局配置：

```dart
void main() {
  EdsTheme.instance.configureTheme(
    seeds: const EdsColorSeedOverrides(
      brand: Color(0xFF0000FF),
    ),
  );

  EdsTheme.instance.configure((theme) {
    return theme.copyWith(
      tokens: theme.tokens.copyWith(
        spacing: theme.tokens.spacing.copyWith(lg: 22),
      ),
    );
  });

  runApp(const MyApp());
}
```

也可以使用内置预设：

```dart
EdsTheme.instance.applyPreset(EdsPresetTheme.orange);
```

当前提供 `defaultTheme`、`blue`、`orange` 和 `purple`，其中 `blue` 是 `defaultTheme` 的别名。

> **ColorScheme 2.0 使用 Seed 驱动。** 最常见的品牌定制只需要设置 `EdsColorSeedOverrides(brand: ...)`；Focus、Selected、Primary Action、Active Navigation 会自动跟随 Brand。Information / Success / Warning / Danger 是独立语义家族，不会因为 Brand 改变而被一起染色。

同一组 Seed 可以独立选择平衡、浓烈或淡雅风格：

```dart
EdsTheme.instance.configureTheme(
  seeds: const EdsColorSeedOverrides(brand: Color(0xFFFF6B00)),
  colorStyle: EdsColorStyle.vivid,
);

// EdsColorStyle.defaultStyle：平衡，默认
// EdsColorStyle.vivid：浓烈
// EdsColorStyle.elegant：淡雅
```

调用方也可以从随 App 发布的 JSON Asset 加载自定义风格：

```dart
final style = await EdsColorStyle.loadAsset('assets/my_color_style.json');
EdsTheme.instance.applyColorStyle(style);
```

Style JSON 支持 `light` / `dark` Tone、`strongInteraction` / `softInteraction` / `mediumInteraction`，以及可选 `contentColors.light/dark`。允许覆盖 `foregroundPrimary/Secondary/Tertiary/Disabled/Inverse` 和五个颜色族的 `*OnStrong`。解析优先级为：Material 自动结果 → Style `contentColors` → Theme `semanticOverrides`。

### 运行时换主题

`EdsTheme.instance` 基于 `ValueNotifier`。`EdsThemeScope` 未显式传 theme 时会订阅全局变化，任何时刻再次 `configure` / `applyPreset`，整棵子树自动重建，无需额外代码。也可以直接监听：

```dart
ListenableBuilder(
  listenable: EdsTheme.instance.themeListenable,
  builder: (context, _) => const ThemeIndicator(),
)
```

### 局部主题

局部主题通过 `EdsThemeScope`（InheritedWidget）传递，不会修改 `EdsTheme.instance`：

```dart
PurchaseCard().easyDesignPreset(
  EdsPresetTheme.orange,
  style: EdsEasyStyle.card,
);
```

如果只想在局部替换 Brand Seed，可以直接使用 `EdsThemeScope`：

```dart
EdsThemeScope(
  seeds: const EdsColorSeedOverrides(
    brand: Color(0xFFAF52DE),
  ),
  child: const PurchaseCard(),
);
```

非颜色 Token 仍然可以单独覆盖：

```dart
final customTokens = const EdsDesignTokens().copyWith(
  spacing: const EdsSpacingTokens().copyWith(lg: 22),
);

PurchaseCard().easyDesignTokens(
  customTokens,
  style: EdsEasyStyle.card,
);
```

如果只希望传递主题，不应用任何 Easy 布局或表面：

```dart
ContentView().easyDesignThemePreset(EdsPresetTheme.purple);

ContentView().easyDesignTheme(customTokens);
```

也可以直接用 Scope 挂载局部主题或亮度覆盖：

```dart
EdsThemeScope(
  preset: EdsPresetTheme.orange,
  brightness: Brightness.dark, // 可显式覆盖宿主 ThemeMode
  child: const PurchaseCard(),
)
```

未显式传 `brightness` 时，EDS 会读取 `Theme.of(context).brightness`，因此宿主的
`ThemeMode.system / light / dark` 会自然同步到 EDS。

### 在自定义 Widget 中读取主题

需要跟随局部主题时，从 context 读取：

```dart
class CustomPanel extends StatelessWidget {
  const CustomPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.edsTokens; // 局部优先，回退全局
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: tokens.spacing.md,
      children: [
        // ...
      ],
    );
  }
}
```

只关心全局主题时，仍可以使用简单的直接读取：

```dart
EdsTheme.instance.tokens.spacing.md
EdsTheme.instance.seeds.brand
```

语义色（含亮暗解析）通过 `context.edsScheme` 读取：

```dart
final scheme = context.edsScheme;
scheme.foregroundPrimary;   // 主文本
scheme.foregroundSecondary; // 次文本
scheme.surfacePage;         // 页面背景
scheme.surfaceRaised;       // Raised 容器
scheme.borderDefault;       // 默认边框
scheme.brandForeground;     // Brand 前景色
scheme.brandSurfaceStrong;  // Brand 强表面
scheme.dangerForeground;    // Danger 前景色
```

### Semantic Override

Seed 适合调整整个 Brand / Status 家族；如果产品需要精调某个语义角色，可以使用 Light / Dark 分开的部分覆盖：

```dart
EdsThemeScope(
  semanticOverrides: const EdsSemanticOverrides(
    light: EdsSemanticColorOverrides(
      surfaceRaised: Color(0xFFFDFDFD),
    ),
    dark: EdsSemanticColorOverrides(
      surfaceRaised: Color(0xFF29292D),
    ),
  ),
  child: const PurchaseCard(),
)
```

没有覆盖的角色继续由 Seed → Tonal Palette → Semantic Mapping 自动生成。

## 6. 精细 API

当页面需要完整骨架、特殊布局或具体参数时，使用精细 API。

### 完整页面骨架

`EdsPage` 负责页面标题、可选滚动、内容限宽、padding 和 Section 节奏：

```dart
EdsPage(
  '设置',
  subtitle: '管理应用偏好',
  child: EdsPageSection(
    '通用',
    showsDivider: true,
    child: EdsGroup(
      '常用偏好',
      child: EdsSettingRow(
        '自动更新',
        subtitle: '启动后检查新版本。',
        trailing: EdsToggle(
          isOn: isEnabled,
          label: '启用',
          onChanged: (value) {},
        ),
      ),
    ),
  ),
)
```

`EdsPage` 默认不显式绘制背景，让宿主的语义背景自然跟随浅色与深色模式；需要时传 `showsBackground: true`。已经处于自定义 `ScrollView` 或导航容器时，可以只使用 `EdsPageStack`。

### 容器

```dart
// 默认 EdsGroup：浅色分组背景、padding 和圆角
EdsGroup('通用', subtitle: '常用偏好', child: content)

// 默认 EdsCard：只提供 padding，不绘制背景
EdsCard(child: content)

// 需要标准 Raised 表面时使用语义样式
EdsCard(style: EdsCardStyle.raised, child: content)
```

精细组件的默认行为不强制等于 Easy Recipe。例如 Easy `.card` 会提供完整卡片表面，而精细 `EdsCard` 默认是轻量 padding 容器。

### 按钮、徽章与开关

```dart
Row(
  children: [
    EdsButton('主要操作', role: EdsButtonRole.primary, action: () {}),
    EdsButton('次要操作', role: EdsButtonRole.secondary, action: () {}),
    EdsButton('轻量操作', role: EdsButtonRole.soft, action: () {}),
    EdsButton('危险操作', role: EdsButtonRole.danger, action: () {}),
    EdsButton('已完成', role: EdsButtonRole.done, action: () {}),
    EdsButton('常规灰底', role: EdsButtonRole.normal, action: () {}),
  ],
)

Row(
  children: const [
    EdsBadge('Pro', style: EdsBadgeStyle.brand),
    EdsBadge('已完成', style: EdsBadgeStyle.success),
    EdsBadge('待处理', style: EdsBadgeStyle.warning),
    EdsBadge('失败', style: EdsBadgeStyle.danger),
  ],
)

EdsToggle(isOn: isEnabled, label: '启用自动处理', onChanged: (value) {})
```

### 表单与设置控件

常见设置页控件可以直接使用 EDS 包装，不需要在业务页面单独维护 Material 样式：

```dart
EdsCheckbox(
  value: autoStart,
  label: '开机启动',
  onChanged: (value) => setState(() => autoStart = value ?? false),
)

EdsDropdown<String>(
  value: language,
  items: const ['zh', 'en'],
  labelBuilder: (value) => value == 'zh' ? '中文' : 'English',
  onChanged: (value) => setState(() => language = value ?? language),
)

// Form 场景使用 FormField 版本：
EdsDropdownFormField<String>(
  initialValue: language,
  items: const ['zh', 'en'],
  labelBuilder: (value) => value == 'zh' ? '中文' : 'English',
  validator: (value) => value == null ? '请选择语言' : null,
  onChanged: (value) {},
)

EdsSegmented<int>(
  value: mode,
  values: const [0, 1, 2],
  labelBuilder: (value) => ['自动', '浅色', '深色'][value],
  onChanged: (value) => setState(() => mode = value),
)

EdsTextField(
  controller: controller,
  label: '规则名称',
  hint: '请输入名称',
  errorText: nameError,
)

// 需要 Flutter Form 校验/保存能力时：
EdsTextFormField(
  label: '规则名称',
  validator: (value) =>
      value == null || value.isEmpty ? '请输入名称' : null,
  onSaved: (value) {},
)

EdsRadioGroup<int>(
  groupValue: selected,
  onChanged: (value) => setState(() => selected = value),
  child: const Column(
    children: [
      EdsRadio(value: 1, label: '选项一'),
      EdsRadio(value: 2, label: '选项二'),
    ],
  ),
)

EdsSlider(
  value: opacity,
  min: 0,
  max: 1,
  onChanged: (value) => setState(() => opacity = value),
)
```

`EdsRadioGroup` 使用 Flutter 新版 `RadioGroup` 语义，组选中值和键盘导航由祖先统一管理。

> Dart 没有 `.disabled()` 修饰器：`action` 传 `null` 即渲染为禁用态并忽略点击。
>
> `EdsButton` 支持桌面键盘焦点、Tab 遍历、Enter / Space 激活、Semantics 和可选
> `tooltip`。需要控制焦点时可传 `focusNode` / `autofocus`，纯图标或自定义
> label 场景可通过 `semanticLabel` 补充无障碍文案。

#### 按钮的三个维度

按钮外观由三个**正交**维度决定，可以自由组合：

| 维度 | 取值 | 含义 |
| --- | --- | --- |
| `Emphasis` | `filled` `medium` `outline` `soft` `plain` | 视觉分量——这块按钮"多重" |
| `Tone` | `brand` `neutral` `information` `success` `warning` `danger` | 语义色调——这块按钮"是什么性质" |
| `Size` | `small`(28) `regular`(34) `large`(44) | 尺寸档位 |

```dart
EdsButton.styled(
  '忽略并删除',
  emphasis: EdsButtonEmphasis.soft,
  tone: EdsButtonTone.danger,
  action: () {},
);

EdsButton.styled(
  '中底操作',
  emphasis: EdsButtonEmphasis.medium,
  action: () {},
);

EdsButton.styled(
  '更多',
  emphasis: EdsButtonEmphasis.plain,
  icon: Icons.more_horiz,
  action: () {},
);

EdsButton.styled(
  '刷新',
  emphasis: EdsButtonEmphasis.outline,
  size: EdsButtonSize.small,
  action: () {},
);

EdsButton.styled(
  '开始处理',
  emphasis: EdsButtonEmphasis.filled,
  size: EdsButtonSize.large,
  action: () {},
);

// 常见整行主操作：
EdsButton.fullWidth(
  '保存并继续',
  action: () {},
);
```

`role:` 参数是一张**预设别名表**：一个角色等价于一组固定的三维组合。

| `Role` | 等价于 |
| --- | --- |
| `primary` | `filled` + `brand` + `regular` |
| `secondary` | `medium` + `brand` + `regular` |
| `soft` | `soft` + `brand` + `regular` |
| `danger` | `filled` + `danger` + `regular` |
| `done` | `filled` + `success` + `regular`，并自动补 `check` 图标 |
| `normal` | `soft` + `neutral` + `regular` |

两种写法汇入同一份渲染实现，可以在同一页面里混用。需要自定义预设时，用 `EdsButtonAppearance` 组合三维后，通过 `EdsButton.label` 传自定义内容。

> 三维写法要求至少给出 `emphasis:`，与 Swift 版约束一致。

标题参数只接受 `String`（Swift 的 `LocalizedStringKey` 在 Dart 无对应物）。App 若自带本地化函数（返回 `String`），可以直接传入：

```dart
EdsButton(l('button.cancel'), role: EdsButtonRole.secondary, action: onCancel);
```

需要完全自定义按钮内容时可使用新的 `EdsButton.custom`：

```dart
EdsButton.custom(
  label: Row(
    children: const [
      Icon(Icons.download),
      SizedBox(width: 8),
      Text('下载全部'),
    ],
  ),
  role: EdsButtonRole.primary,
  action: downloadAll,
);
```

### 文本与行

```dart
const EdsPageTitle('设置', subtitle: '管理应用偏好')
const EdsSectionTitle('通用', subtitle: '基础设置')
const EdsLabelText('输出路径')
const EdsCaptionText('修改后会影响新文件。')
const EdsMonoText('/Users/name/Documents/Exports')

const EdsSettingRow(
  '图片格式',
  subtitle: '批量处理的默认格式。',
  trailing: EdsBadge('PNG', style: EdsBadgeStyle.brand),
)

const EdsValueRow('缓存占用', value: '240 MB')
const EdsValueRow('剩余空间', value: '仅剩 1 GB', tone: EdsValueTone.danger)
```

`EdsValueRow.tone` 接收语义 `EdsValueTone`，可选 `neutral / brand / information / success / warning / danger`；不允许通过单组件 Raw Color 绕过 Theme。行组件会跟随交互档案自动满足最小触控目标；无障碍大字号下 `EdsSettingRow` 自动切换为上下堆叠布局。

### 状态与特殊组件

```dart
EdsEmptyState(
  title: '暂无文件',
  message: '添加文件后会显示在这里。',
  actionTitle: '添加文件',
  action: addFiles,
)

EdsErrorState(
  title: '加载失败',
  message: '请检查网络后重试。',
  actionTitle: '重试',
  action: retry,
)

const EdsLoadingState(title: '正在处理', message: '这通常只需要几秒。')

EdsProgressPanel(
  '模型下载',
  subtitle: 'Model.zip',
  fractionCompleted: progress,
  statusText: '正在下载...',
)
```

其他可用组件还包括：

- `EdsHeroPanel`：关键信息或付费权益强调面板（主题渐变 + 阴影）。
- `EdsPill` / `EdsPillFlow<T>`：标签和泛型自动换行集合；`labelBuilder` 可把业务模型映射为显示文字。
- `EdsChoicePill`：筛选/选择语义的可选 Pill，与普通 Tag 型 `EdsPill` 分离。
- `EdsCollapsibleSection`：支持 `initiallyExpanded`，也支持 `isExpanded + onExpansionChanged` 受控模式。
- `EdsAlertDialog` / `EdsConfirmDialog`：统一 Dialog 视觉。
- `EdsMenuButton<T>`：泛型弹出菜单，复用 Flutter 桌面键盘和 Semantics 行为。
- `EdsComparisonSection`：Free/Pro 功能对比列表（窄屏自动切换单列布局）；标题和列标签可由宿主传入，便于多语言。
- `EdsSidebarGroupView` / `EdsSidebarIcon`：设置页式侧边栏分组与彩色图标。
- `EdsIconMark`：对比表里的 ✓/– 勾选标记，也可单独使用。

```dart
// 标签集合：自动换行 + 删除按钮
EdsPillFlow(
  const ['设计', '原型', '协作'],
  onRemove: (item) {},
)

// 侧边栏分组
final items = [
  EdsSidebarMenuItem(
    label: '收件箱',
    icon: Icons.inbox,
    tone: EdsSidebarIconTone.blue,
  ),
];

EdsSidebarGroupView(
  title: '工作区',
  items: items,
  selection: items.first.id,
  onSelectionChange: (id) {},
)
```

### 直接使用 Token

`EdsDesignTokens` 只包含非颜色 Design Tokens；颜色由 `EdsThemeData.seeds + semanticOverrides` 与运行时 `EdsColorScheme` 管理：

| Token | 用途 |
| --- | --- |
| `spacing` | `xxs` 到 `xxxl` 的间距尺度 |
| `radius` | `sm` 到 `xl` 的圆角尺度 |
| `typography` | Hero、页面标题、Section、正文、Caption、字体家族和等宽字体 |
| `controlSize` | 按钮、输入框和行高 |
| `adaptiveLayout` | 紧凑/常规页面边距、可读宽度和触控目标 |
| `stroke` | 边框粗细 |
| `shadow` | 阴影颜色（hex 字符串）、透明度、半径和偏移 |
| `heroGradient` | Hero 面板渐变 |

```dart
final customTypography = const EdsTypographyTokens().copyWith(
  fontFamily: 'Microsoft YaHei UI',
  fontFamilyFallback: const ['Segoe UI', 'sans-serif'],
  monoFontFamily: 'Cascadia Mono',
);

final customTokens = const EdsDesignTokens().copyWith(
  typography: customTypography,
);
```

`fontFamily` 等字段是 Flutter 侧扩展 token；旧的 Swift-compatible JSON 不包含它们时仍按默认值解析。

```dart
class FineGrainedPanel extends StatelessWidget {
  const FineGrainedPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.radius.lg),
      child: ColoredBox(
        color: scheme.surfaceRaised,
        child: Padding(
          padding: EdgeInsets.all(tokens.spacing.xxxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('自定义面板', style: tokens.typography.sectionTitle),
              Text(
                '这里使用完整 Token 进行精细控制。',
                style: tokens.typography.body
                    .copyWith(color: scheme.foregroundSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

需要自适应度量值（页面边距、触控目标、可读宽度）时：

```dart
final metrics = EdsResolvedMetrics.resolve(
  tokens: context.edsTokens,
  profile: context.edsInteractionProfile,
  horizontalSizeClass: context.edsSizeClass,
);

metrics.pagePadding;                 // 当前尺寸档的页面边距
metrics.minimumInteractiveDimension; // 最小触控目标（pointer 为 0）
metrics.interactiveHeight(34);       // max(视觉高度, 触控目标)
```

### JSON 主题

可以从 Asset 加载完整 Theme JSON。非颜色 Token 分组继续沿用原 schema；ColorScheme 2.0 的 `colors` 分支使用 `seeds + semanticOverrides`：

```dart
await EdsTheme.instance.configureJsonAsset('assets/theme.json');
```

从字符串加载：

```dart
EdsTheme.instance.configureJsonString(
  '{"colors":{"seeds":{"brand":"#FF6B00"}}}',
);
```

导出当前主题：

```dart
final json = EdsTheme.instance.exportJsonString();
```

加载本包内置的默认主题文件：

```dart
await EdsTheme.instance.applyDefaultThemeFromPackage();
```

## 7. 示例

仓库的 [`example/`](example/) 提供一个可直接运行的 Catalog App（对齐 Swift 版 `Examples/Catalog`），四个 Tab 全局可切换预览主题：

- **组件** — `EdsDesignSystemGallery`：精细 API 组件 Gallery，并包含 ColorScheme 2.0 校准页（Semantic Roles / Layer / Component Matrix / Preset / Light-Dark）
- **Easy API** — `EdsEasyApiDesignSystemGallery`：六种语义场景效果对照（含局部主题）
- **主题** — `EdsDesignSystemPreview`：Token 可视化编辑器，实时预览 + 预设切换 + 应用到 Runtime + JSON 导出
- **设置** — 设置页骨架演示：Hero 面板 + 标签流 + 功能对比表

### 运行组件预览

`example/` 下的 Catalog App 相当于本包的 Xcode Preview / 组件展厅。它通过本地路径直接依赖仓库根目录，因此修改 `lib/` 下的组件后，可以立即在 Catalog 中热重载查看效果。

推荐使用 Chrome，并固定端口，方便重复打开同一个预览地址：

```bash
cd example
flutter pub get
flutter run -d chrome --web-port 7357
```

启动后访问 <http://localhost:7357/>。运行过程中可在终端使用：

- `r`：Hot Reload，保留当前页面状态并刷新代码改动
- `R`：Hot Restart，重新启动 Catalog App
- `q`：停止预览服务

如果 `7357` 端口已被占用，可以移除 `--web-port 7357` 让 Flutter 自动分配端口，或者换用其他端口。新增组件时，建议同时在 `example/lib/catalog/` 中加入对应的展示案例。

```bash
cd example
flutter test
```

## 8. 与 Swift 版的 API 对照

| Swift | Dart | 说明 |
| --- | --- | --- |
| `EDSTheme.shared` | `EdsTheme.instance` | 单例 + `ValueListenable` |
| `tokens.colors.primary = .blue` | `EdsColorSeedOverrides(brand: ...)` | Flutter 2.0 使用 Brand Seed |
| `EDSPresetTheme.default` | `EdsPresetTheme.defaultTheme` | `default` 是 Dart 保留字 |
| `configure(jsonResource:)` | `configureJsonAsset(path)` | Dart 无重载，资产路径全名 |
| `Color(hexRGB:)` | `EdsColorHex.parseRgb` | 另有 `parseArgb` / `parseRgba` |
| `EDSButton.Role.primary` | `EdsButtonRole.primary` | 枚举置于顶层 |
| `EDSButton.Role.normal` | `EdsButtonRole.normal` | medium + neutral：常规灰底 |
| `EDSButton.Role.dangerSoft` | `EdsButtonRole.dangerSoft` | soft + danger：轻量危险操作 |
| `EDSButton(_:emphasis:tone:size:)` | `EdsButton.styled(...)` | 命名构造器 |
| `.easyDesign(_:theme:options:)` | `.easyDesignPreset(theme, ...)` | 避免扩展重名 |
| `.easyDesignTheme(_:)` | `.easyDesignTheme(tokens)` / `.easyDesignThemePreset(preset)` / `EdsThemeScope(seeds: ...)` | scope-only 修饰器 |
| `Image(systemName: "checkmark")` | `Icons.check` | SF Symbols → Material 图标 |
| `Binding<Bool>` | `isOn` + `onChanged` | 禁用态：`action` 传 `null` |

其余有意偏差（ColorScheme 2.0 使用 Seed → Tonal Palette → Semantic Role、SwiftUI 遗留 `ButtonStyle` 不移植、Flutter 桌面端补充 Focus / Keyboard / Tooltip / Semantics、文本截断用 `ellipsis` 等）以“体验对齐、平台实现合理”为原则。Sidebar 使用 `EdsSidebarIconTone`，不提供单实例 Raw Color override。

## 9. 开发与验证

```bash
flutter pub get
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

测试套件逐条移植自 Swift 包的 `EasyDesignSystemTests`，钉死相同的行为契约（hex 八位语义、fixture 回退、配方映射、自适应度量、按钮角色外观）。

## 10. License

MIT — 见 [`LICENSE`](LICENSE)。

### Command controls

Use `EdsCommandGroup(children: [...])` for related actions, `EdsSplitButton<T>` with typed `EdsMenuItem<T>` alternatives, and `EdsCommandPopover` for a host-controlled anchored panel. The popover requires `isPresented`, `onChanged`, and `content`; the host updates the boolean and owns all business actions. Both menu controls use Flutter MenuAnchor. The command group wraps in narrow layouts.

### Action bar

```dart
EdsActionBar([
  EdsActionItem(
    kind: EdsActionKind.save,
    id: 'save',
    shortcut: EdsActionShortcut.commandS,
    action: save,
  ),
]);
```

Semantic actions provide localized titles, icons and roles; custom items can override emphasis, tone and size. Automatic layout uses a synchronous label measurement and switches to a plain-button command group when needed. Horizontal layout scrolls if necessary; wrapping and compact layouts are also available. Shortcuts work when focus is within the bar, not globally in the host editor. Explicit IDs are recommended for reorderable items; duplicate shortcuts use the first enabled command.

### Breadcrumb and progress status

```dart
EdsBreadcrumb(items: [
  EdsBreadcrumbItem(id: 'home', title: 'Home', action: goHome),
  const EdsBreadcrumbItem(id: 'editor', title: 'Editor', isCurrent: true),
]);
const EdsProgressStatusBar('Exporting', fractionCompleted: 0.65);
```

Breadcrumb nodes wrap and current nodes are never actionable. Progress is host-owned: finite fractions clamp to 0–1, while null and non-finite values display an indeterminate spinner. The status message wraps without a fixed-height restriction.

### Circular progress

```dart
EdsCircularProgress(progress: 0.42);
EdsCircularProgressButton(
  progress: 0.42,
  state: EdsProgressButtonState.running,
  valuePlacement: EdsProgressValuePlacement.center,
  action: pauseExport,
);
```

Both widgets share EdsCircularProgressStyle. Angles use degrees; the default is -90 (12 o'clock). Progress is clamped to 0–1, non-finite progress becomes zero, and the host owns all state changes. A null action disables the center. Value text and center content are customizable.

### Value and duration pickers

```dart
EdsDurationPicker(
  value: pauseMilliseconds,
  min: 100,
  max: 500,
  step: 10,
  style: EdsValuePickerStyle.ruler,
  rulerConfiguration: EdsRulerConfiguration.compact,
  onChanged: updatePause,
);
```

Compact, inline ruler and anchored popover share EdsValueScale. Standard, compact and minimal ruler configurations expose independent layer visibility. Duration units are display metadata, never a conversion. Exact input currently accepts Dart decimal syntax (dot separator); localized number parsing is not yet implemented. Hosts should supply bounded width for inline controls.

### Zoomable text editor

```dart
final text = TextEditingController(text: 'Draft');
final zoom = EdsFontZoomController(fontSize: 16);
EdsTextEditor(controller: text, zoomController: zoom);
```

Dispose host-owned controllers when the host is disposed. The editor uses Flutter TextField, supports read-only mode, custom font/insets, and focused Command/Ctrl +/-/0 shortcuts. Font changes preserve the editing value and defer display updates during composition. Native macOS FindBar, native view attachment and rich-text attribute modification are intentionally not part of this Flutter plain-text API; hosts can use their own editor with EdsFontZoomController.

### SettingKit (experimental core)

Import `package:easy_design_system/eds_setting_kit.dart` separately. The synchronous core supports typed settings, immediate and staged sections, validation, reset/revert/apply and conflict handling. Use EdsInMemoryStore for previews and implement EdsSettingStore for durable persistence. The renderer and async extensions are not yet implemented. See the SettingKit design document in docs/.

SettingKit preview renderer: declare a typed `control` on each item (EdsSettingToggle, EdsSettingTextField, EdsSettingNumber, EdsSettingChoice or EdsSettingDisplay) and mount `EdsSettingPageView(session: session)` inside a host scroll view. The host owns session disposal and persistence. Text edits are sent on change; staged sections and pages display Apply/Revert. Errors are shown without discarding drafts; the host can receive the original exception through onError. Conflict resolution UI and conditional/custom controls remain pending.

SettingKit supports optional typed visibility conditions, metadata-only search, host-owned custom control registries and redacted diagnostics. Conditions prefer drafts within the same staged boundary; hidden items retain drafts. Use showsSearch/showsDiagnostics on EdsSettingPageView to enable the optional UI.

SettingKit async preview: EdsSettingActionController runs prepare/confirm/run with cooperative cancellation, and EdsSettingActionView provides an optional standalone action UI. EdsSettingAsyncStore and EdsSettingAsyncTransaction provide an independent serialized persistence foundation; they are not yet integrated into EdsSettingSession. A failed rollback requires host reconciliation and a new coordinator.

EdsSettingAsyncSession provides explicit reload, optimistic immediate writes, staged apply/revert/reset, validation and conflict resolution for stored sources. It currently rejects concurrent session mutations while busy rather than queueing UI edits; the transaction coordinator serializes its own writes. The existing PageView still accepts the synchronous session only. Async hosts must bind their own UI and await operations.

The shared EdsSettingPageView now accepts either synchronous or asynchronous sessions via EdsSettingSessionBinding. Async loading is explicit (a Load settings button or host reload); busy controls are disabled and errors are awaited. edsCanLeaveSettings provides host-driven stay/keep/discard/apply decisions; applying distinct section targets is sequential, not atomic. Keeping drafts requires retaining the session.

Schema migrations: run EdsSettingMigrationRunner before opening a session, with an explicit version address and an atomic batch backend. Contiguous transforms stage data and marker together. Non-atomic backends are deliberately rejected. Both sessions support updatePage(next, policy: ...) for same-ID, same-schema declaration replacement; dirty rows cannot be removed or change source/commit boundary. Revert or apply first. Hot update does not execute schema migrations.

See docs/20261204_Swift_Flutter同步验收报告.md for the parity audit and remaining platform/API limitations. SettingKit is experimental; onCommitted is a post-persistence observer and callback exceptions are reported to FlutterError rather than treated as persistence failures.
