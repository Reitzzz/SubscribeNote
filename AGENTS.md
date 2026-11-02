# AGENTS.md

适用于本目录及子目录。产品范围、技术选型和录屏索引见 [`README.md`](README.md)，本文件只保留执行约定。

## 开工

- 修改前检查实际工程与已有改动；保留他人修改，重叠冲突先协调。
- 改 UI 原型：读 [`README.md`](README.md)「当前 UI 原型」「录屏补齐与截帧」及目标截图/视频；改客户端：读「Android Demo」「架构与技术选型」及 [`app/README.md`](app/README.md)；改截帧：先读 `scripts/extract-frames.ps1` 和批次 `manifest.json`。
- HTML 是视觉标尺，正式客户端在 `app/` 下使用 Flutter 实现；文档、原型任务不自动扩展为安装、开发或部署。

## 双端客户端约定

- 沿用 `Flutter + Riverpod + go_router + Drift/SQLite`，单一工程共享业务领域层；Android 还原移动端视觉（核心本地闭环已在 `app/` 落地），Windows 采用桌面自适应布局，不做 HTML 套壳。
- 本地优先、离线可用，示例数据仅在首次启动空库时写入，绝不覆盖用户数据。
- 计费严格基于「订阅 + 事件」模型，首页、详情与统计页由同一套规则派生；验证金额精度、月末/闰年账期、优惠、立即升级与停订恢复，不复制 HTML 原型中互相独立的硬编码统计快照。
- 原型中的兑换码入口在客户端统一改为「汇率更新」（说明收进选项内），支持手动维护汇率并持久化；缺失汇率显示待换算，历史已入账账单与未来预测分开折算。
- 云同步与服务器部署属于后置阶段，不自动连接远端服务；密钥与签名文件一律留在仓库外。

## 工具位置

| 类别 | 下载与安装目录 |
| --- | --- |
| Android SDK、NDK、模拟器等专用工具 | `D:\DevTools\otherTools\Android_Tools` |
| Windows 新增非语言工具 | `D:\DevTools\otherTools` 下的具名子目录 |
| 语言工具链、运行时（含 JDK、Flutter/Dart） | `D:\DevTools\languages` 下的具名子目录 |

- 安装或清理前先读 [`README.md`](README.md)「本工程使用的工具与本次下载记录」，核对指定目录、PATH 和版本，优先复用已有工具；`flutter doctor -v` 只核对当前请求的目标平台，其他平台缺项不自动补装。
- 默认只安装当前目标构建必需的组件。模拟器、系统镜像、加速驱动等非必需工具，下载前须说明用途、大小和清理方式并取得用户确认；优先复用真机，无设备时如实记录运行验收缺口。
- 依赖插件要求额外 SDK 平台时，优先通过工程级 Gradle 配置统一复用现有编译 SDK，保持 Pub/Gradle 共享缓存中的依赖源码不变。
- 安装与构建验证成功后清理本次下载的安装包及临时测试环境，保留版本与校验记录，并在 [`README.md`](README.md) 同步保留/清理状态。
- 优先使用项目配置或进程级环境变量（`scripts/flutter-env.ps1`），不静默修改系统全局配置。

## 原型与录屏

- 用户修订优先；去掉微信右上角胶囊，桌面验收面板不属于产品 UI。
- 补全覆盖时先用 `video/frames/` 分镜定位，再核对清晰单帧的入口、滚动区、弹层与确认/返回状态；未录到或未接入的部分如实标注。
- 复用现有渲染、事件委托和弹窗；详情操作绑定当前订阅，保留输入校验、HTML 转义、焦点管理和 Escape 退出。
- HTML 保持无构建依赖、内存交互；源视频不改动，提取品牌图标前确认覆盖范围。

## 验收

- **HTML 原型**：运行 `node .\scripts\check-prototype.cjs`（依赖内联脚本中的 DOM 分界注释，切勿删除）；浏览器核对受影响流程及移动端/桌面端尺寸，结束后恢复测试状态。
- **Flutter 客户端**：加载 `scripts/flutter-env.ps1` 后按顺序执行 `dart format --output=none --set-exit-if-changed lib test`、`flutter analyze`、`flutter test` 及目标平台构建（不要并行运行 `flutter test` 与 `flutter build`）。
- **交付说明**：提供产物路径、架构、签名状态与安装方式，明确区分已自动验证通过项与待真机验证项。
