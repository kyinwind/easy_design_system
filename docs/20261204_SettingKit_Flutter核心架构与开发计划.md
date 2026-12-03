# SettingKit Flutter 专项设计与开发计划

上游基线：Swift 19192f2da5e28f6ece6e73a308a8d146dc206289。普通 UI Phase 1–7 已通过 CI #231。

## 分批
- 8.1：独立入口、值/地址/来源、声明、同步 Store、Session、校验、草稿、提交/撤销/重置、冲突和补偿。
- 8.2：控件声明、页面渲染、错误态、提交条及 Catalog。
- 8.3：条件联动、搜索、自定义行、诊断。
- 8.4：异步存储/动作、迁移、热更新、离页策略与验收。

## 8.1 契约
- Dart 泛型约束配合运行时类型检查，支持 bool/int/double/String；拒绝非有限 double。数值无损转换标记 repaired；其他不匹配回默认值，不自动写盘。与 Swift 的 bool/数字转换策略不同，暂不隐式互转。
- 地址包含 store 域，存储路由由注入的 Store 自行处理；不强制插件。computed 只允许 immediate，宿主写入失败必须不修改系统状态。
- 声明列表不可变，拒绝重复地址/ID、混用 page 和 section 暂存边界。
- Session 同步初始化读取；读取失败直接抛出，后续增加逐行诊断。草稿中的 null 表示待移除。Reset 删除存储值，Revert 只清草稿，Apply 写入当前边界。
- Apply 检查校验和外部 raw 基线。其他提交边界的未提交草稿不参与当前校验。冲突必须显式 keepDraft/loadLatest。
- MemoryStore 原子批量写入；其他 store 默认逐项写入，单项失败必须无副作用，逆序补偿已成功项。补偿失败禁止继续修改并要求 reload。没有跨进程 CAS、数据库事务或跨 store 原子性保证。
- 一次成功提交更新镜像后发出一次 ChangeNotifier 和 change set 回调。onCommitted 为提交后通知，不是可回滚副作用钩子；宿主回调不得抛错。后续补充 onWillChange/补偿登记。
- 不包含 renderer、异步队列、secure storage、条件 DSL、迁移或热更新。当前 CI 未验证，不称完整移植。

## 验证
即时/暂存隔离、单次通知、校验失败、重置/撤销、外部冲突、顺序写补偿及补偿失败、声明非法、读取来源。后续补齐 page scope、computed、atomic batch failure 和异常诊断。

## 8.2 实施记录
CI #232 全部测试通过，analyze 一个 unused import，format 四个文件；本批按日志修复。新增 typed control 与 PageView，复用 EDS 控件、plain/carded、窄屏堆叠、即时/暂存提交、逐项 reset、页面级错误提示与 onError、回滚失败恢复入口。宿主提供滚动和 session 生命周期。数值类型不隐式转为 double 存储。当前文本逐次 onChanged，错误后重建文本控件；冲突解决 UI、逐行读失败、条件联动、搜索、注册表及异步仍未实现。未运行本批 CI。

## 8.3 实施记录
CI #234 analyze/test 通过，仅两个文件格式差异，本批按日志修复。实现 equals/contains/all/any/not、四种 visibility effect、同边界草稿优先、隐藏/禁用禁止直接修改但保留既有草稿；跨边界条件读取已提交值，声明拒绝未声明引用与跨存储域引用。搜索仅匹配可见行的文案，不搜索存储值；保留脏边界提交条。注册表按 ID 提供自定义控件及受控写入回调；诊断仅返回类型与 item ID，不暴露原始数据。冲突提供 keepDraft/loadLatest 按钮。当前仍无逐行读取失败容错、validator visibility snapshot、自定义注册缺失的结构化诊断、完整注册表 widget 测试及异步支持；CI 尚未验证。

## 8.4A 实施记录
新增独立异步动作控制器与 action view（prepare/confirm/run/progress/cooperative cancel），独立异步 store 协议、同步 store adapter、串行 transaction coordinator（基线检查、原子批量或逐项补偿、回滚失败锁定）。不声称已接入同步 Session；无跨进程锁、取消不撤销已执行副作用。动作行暂为独立 Widget，后续整合无值源声明。异步 Session、迁移、热更新、离页策略、回滚与 UI 测试仍待补充。CI #235 analyze 通过，format 失败，测试当时运行中且日志不可读取，本批未猜测修改格式。

## 8.4B 实施记录
CI #235 analyze/test 通过，#236 测试 const Map 自定义地址键编译失败；本批移除 const，应用实际 formatter diff。新增独立 EdsSettingAsyncSession：显式 reload、stored only、受控草稿、即时乐观更新及失败恢复、暂存成功后清草稿、校验、冲突解决和回滚失败保护。与 Swift 乐观排队不同，首版 busy 时拒绝并发编辑；底层协调器仍串行执行。现有 PageView 尚未适配异步 session，宿主需自行绑定及 await。异步 computed、逐行读取失败诊断、迁移/热更新/离页、UI 与真实后端验收仍待完成。未运行本批 CI。

## 8.4C1 实施记录
新增共同 SessionBinding，PageView 接入 async（显式 load、busy 禁用、await、异步冲突处理、session 替换后忽略旧结果），search/diagnostics 复用。新增宿主离页决策 stay/keep/discard/apply；多 section 逐边界提交，非页面事务，keep 依赖宿主保留 session。迁移、热更新、自动路由拦截、逐行读取失败仍未实施。CI #237 analyze 通过，format 失败，test 当时运行中，日志暂不可读取；本批待验证。

## 8.4C2 实施记录
CI #238 analyze/test 全通过，四个文件 format 差异按日志修复。Page 增加 schemaVersion；独立迁移 runner 由宿主在 session 初始化前调用，要求 atomic batch 后端、连续版本链、地址白名单、数据和版本标记同批提交；拒绝降级、非原子后端，避免崩溃后半迁移。同步/异步 updatePage 支持 displayOnly 和 structural，保持同 page ID/schema，兼容行保留镜像和草稿；拒绝脏行删除或变更源/提交边界，computed 需同源对象，新增行读完才替换声明。与 Swift 不完全同构，未实现迁移自动触发、非原子迁移、逐行读取错误恢复、运行中声明更新及动作状态迁移；CI 待验证。

## 8.4D 第一轮验收
CI #239 analyze/test 通过，两个 cascade 格式按日志修复。修复旧 action context、热更新删除冲突地址、同步回滚失败 reload 的显式丢弃保护、onCommitted 异常不误报提交失败。新增回归测试与专项验收报告。仍需本批 CI、真实设备、最低 SDK、剩余 SettingKit 差异和发布验收；不宣称完全等价。

## 发布收尾
逐行读取失败标记 unreadableItemIds，显示错误行、重试、条件依赖保守隐藏，禁止不完整快照提交，暂存草稿保留。热更新在读取失败时要求先恢复。增加同步/异步回归测试及最低 SDK CI；本批待验证。高级能力移出本次发布范围。
