# Swift 0.6.3 → Flutter 同步验收报告（阶段性）

## 基线
Swift 19192f2da5e28f6ece6e73a308a8d146dc206289；Flutter 0.4.0，未发布新版本。CI #239 静态分析及全部测试通过，format 两文件 cascade 差异。本批应用实际 diff 并修复验收发现的问题；本批 CI 未验证。

## 功能对照
| 模块 | Flutter 实现 | 尚未完全对齐 |
|---|---|---|
| Button / ColorStyle / Typography | 角色、neutral、JSON 风格、缩放 | 实机视觉；保留 Flutter information 等差异 |
| CommandControls / ActionBar | Group、Split、Popover、四种布局、局部快捷键 | 菜单焦点、极窄与多平台实机 |
| Breadcrumb / ProgressStatusBar | 节点、确定/不确定进度 | 辅助技术及实机 |
| CircularProgress | 展示/中心按钮、样式/状态、值位置 | 圆形边缘命中、键盘和极小尺寸 |
| ValuePicker / DurationPicker | 三种样式、刻度配置、步进/精确输入 | 本地化数字解析、RTL、popover、触控/高倍率字号 |
| TextEditor | 字号策略、控制器、TextField、焦点快捷键、组合输入保护 | AppKit 查找栏、原生 view hook、富文本不移植；真实 IME |
| SettingKit | typed model、同步/异步存储会话、校验、草稿、提交、冲突、条件、搜索、注册表、诊断、迁移、热更新、离页 guard、独立 action view | 尚非 Swift 完整等价：逐行读失败容错、无值源声明动作、完整 hooks/补偿登记、连续乐观队列、异步 computed、警告展示、自定义诊断、条件校验快照、导航/搜索与选项页细节、secure storage adapter、真实后端/设备 |

## 本批修复
- 动作上下文绑定执行 generation，结束后/下次运行不能报告旧进度。
- 同步 reload 在回滚失败时要求显式 discard，与异步一致。
- 热更新删除冲突地址后，渲染器不会 firstWhere 抛异常。
- onCommitted 作为提交后观察者：异常报告到 FlutterError，不将已持久化成功误判为失败。
- 补充上述逻辑的回归测试（冲突行删除的 Widget 用例仍需补齐）。

## 发布门槛
1. 当前 HEAD format/analyze/test 全绿。
2. 最低声明 SDK（Flutter >=3.27 / Dart ^3.6）与当前 stable 的兼容核验，现有代码使用较新 Material 控件 API，不能仅凭 stable CI 保证最低版本。
3. Catalog 实机验证 macOS/Windows/鸿蒙（及计划支持的移动平台）。
4. SettingKit 标记 experimental，明确持久化契约：非原子后端补偿非跨进程事务，迁移只支持 atomic batch。
5. 普通组件可考虑独立发布 0.5.0；SettingKit 正式稳定版后续 0.6.0。版本/tag 需用户决定。

## 结论
主要功能已提交，不等于完全等价或生产验收通过。当前无实机/最低 SDK 验证；后续优先补齐数据一致性和真实 UI 行为，避免为了形式上的完成度新增大量未验证 API。

## 收尾批次
CI #240 analyze/test 全通过，仅 action callback 格式差异。按实际 diff 修复，加入 Flutter 3.27.0 独立 CI（依赖解析是否支持该版本尚待验证），逐行读失败隔离、重试及提交快照保护，整理 README/CHANGELOG 为统一发布说明。当前版本仍 0.4.0，本批 CI 尚未验证；最低 SDK 若依赖解析失败需明确调整兼容策略，不能直接宣称支持。SettingKit 保持 experimental。

## 0.5.0 GitHub 源码发布
用户明确仅发布 GitHub，不上传 pub.dev。CI #241 stable analyze/test 通过，按日志修正两个格式差异；最低 SDK job 因 flutter_lints 6 要求 Dart 3.8 而未完成依赖解析，实际最低版本尚未验证，本次不擅自调整 SDK 约束或依赖。SettingKit 保持 Experimental。版本号更新为 0.5.0，发布提交 CI 待验证。
