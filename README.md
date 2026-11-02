# 订小阅复刻版

一个面向 Android 与 Windows 的订阅管理应用。项目参考微信小程序「订小阅」的业务规则、信息结构与视觉语言，采用本地优先架构，使用 Flutter 构建原生客户端。

仓库根目录的 `Android-5.6_Sol.html` 是从录屏还原的交互式 UI 标尺，用于确认页面、状态和视觉细节；正式客户端工程位于 `app/`。

## 仓库说明

本仓库是个人练习与自用工程，与原产品作者及运营方无关联。GitHub 仓库名为 `SubscribeNote`（对应中文「订阅记」），工程内部标识保持现状，后续若改名需同步核对：

| 位置 | 当前值 | 备注 |
|---|---|---|
| 应用名称 | 订小阅 | Android 清单文件应用标签与 `app/lib/main.dart` 应用内标题 |
| Android 包名 | `cn.dingxiaoyue.dingxiaoyue` | 对外分发后无法原地变更，改名须在正式分发前完成 |
| Dart 包名 | `dingxiaoyue` | `app/pubspec.yaml` 包名；改动波及 `lib/`、`test/` 所有包导入 |
| APK 文件名 | `dingxiaoyue-demo-0.1.0-universal.apk` | 随包名调整一并处理 |

以下内容不纳入版本库，按需在本机生成：

- Android 与 Windows 交付产物（`*.apk`、`*.exe`、`*.msix`）——已构建 APK 的校验值保留在 `Android/dingxiaoyue-demo-0.1.0-universal.apk.sha256`；
- 录屏源视频与截帧（`video/*.mp4`、`video/frames/`）——截帧由 `scripts/extract-frames.ps1` 生成；
- 密钥与签名文件（`*.jks`、`*.keystore`、`key.properties`）——一律保留在仓库外；
- 构建缓存与本机配置（`app/build/`、`app/.dart_tool/`、`app/android/.gradle/`、`app/android/local.properties`）。

`app/assets/recording/` 的服务图标取自用户提供的录屏，仅用于本地还原，正式分发前需核对品牌资产授权。

## Android Demo（已落地）

Flutter 工程位于 `app/`（模块说明见 [`app/README.md`](app/README.md)），当前安装包为 `Android/dingxiaoyue-demo-0.1.0-universal.apk`（含 ARM64、ARMv7 和 x86_64，同目录提供 SHA-256）。签名读取 `app/android/key.properties`（文件不存在时回退 Android 本地 debug 签名；文件存在时必须提供完整非空的密钥库路径、口令与别名，且密钥文件存在，否则构建失败）。传到手机安装或执行：

```powershell
adb install -r .\Android\dingxiaoyue-demo-0.1.0-universal.apk
```

### 已接通能力与平台细节

- **页面与存储闭环**：首页、服务库/搜索/分类、添加表单、详情、续费、订阅更新、停止/取消停止、趋势/占比和设置均已接通。新增、事件、设置与手动汇率保存在应用私有目录的 SQLite 数据库中，关闭重开保留数据；首次启动空库写入八项示例，之后不再补回或覆盖。
- **Android 原生适配**：底部 Tab 为同级根路由，在统计/平替页按系统返回键先回到首页；启用全面屏沉浸式布局（edge-to-edge），无底部栏页面自动预留系统导航栏安全边距；系统字号缩放上限限制为 1.3 以防固定行高溢出；同时提供 API 24–25 传统图标与 API 26+ 自适应图标（含 Android 13 单色层与 Android 12+ 启动屏），由 [`scripts/make-launcher-icon.ps1`](scripts/make-launcher-icon.ps1) 生成；应用数据不参与系统云备份。
- **计费与汇率口径**：以订阅和事件为唯一依据，金额采用整数分存储，汇率采用六位定点数。「使用兑换码」入口按需求改为「汇率更新」（说明置于选项内部）。自动扣费按已到期账期记账（以订阅、排程起点与账期序号标识，兼容旧版日期式账单及月末截断）；手动续费按付款日入账；立即升级仅记录当日变更，不回写历史账单，且入账、未来预测与下次扣费日均排除已入账账期，防止升级后同一账期重复统计。更新汇率时保留历史账单原折算结果，仅未来预测使用新汇率，缺失汇率项显示待换算。
- **未接入范围**：系统到期通知、完整导入/导出、邮件发送、AI 识别、分享卡、账号云同步、联网汇率、Pro/支付和平替购买跳转尚未接入，对应入口明确展示说明，不伪装成已完成操作；Windows 桌面端待下一阶段推进。

### 本机复现与验证命令

`scripts/flutter-env.ps1` 仅设置当前 PowerShell 进程的环境变量，不修改系统全局 PATH。切勿并行运行 `flutter test` 与 `flutter build`：

```powershell
. .\scripts\flutter-env.ps1
Set-Location app
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --release
```

验证记录与界面截图见 [`Android/验收说明.md`](Android/验收说明.md)。可通过 `flutter test --dart-define=CAPTURE_UI=true --update-goldens` 更新截图，常规单测不将随日期变化的截图作为固定断言。

## 本工程使用的工具与下载记录

当前 Android SDK 根目录为 `D:\DevTools\otherTools\Android_Tools\android-sdk`：

| 工具 | 版本 / 位置 | 用途 |
|---|---|---|
| Flutter / Dart | Flutter 3.47.2 / Dart 3.13.2（`D:\DevTools\languages\Flutter\flutter`） | 客户端开发、格式化、静态分析、测试与 APK 构建（发布清单与 SHA-256 校验记录位于 `D:\DevTools\languages\Flutter\release.json`） |
| Oracle JDK | 21.0.8（`D:\Java`） | 运行 Android Gradle 构建，字节码目标为 17 |
| Gradle | 9.3.1（工程 Wrapper，缓存于 `D:\DevTools\otherTools\Android_Tools\gradle-cache`） | 解析 Android 构建依赖与打包（AGP 9.1.0、Kotlin 2.4.0） |
| Android SDK 组件 | Platform 36、Build-Tools 36.0.0、Command-line Tools 22.0、Platform-Tools 37.0.1 | 编译 Android 应用（compile/target SDK 36，min SDK 24，子模块编译 SDK 统一收敛为 36）、签名校验与 ADB 调试 |
| NDK / CMake | NDK `28.2.13676358`、CMake `3.22.1`（位于 Android SDK 根目录） | 原生插件编译依赖，保留 |
| Python / Node.js / FFmpeg | `D:\Python\python.exe`、`D:\NodeJS\node.exe`、`D:\DevTools\otherTools\video_tools\ffmpeg\bin` | 原型检查脚本（`scripts/check-prototype.cjs`）、图标生成与录屏抽帧 |

项目 Dart 依赖（`flutter_riverpod`、`go_router`、`drift`、`drift_flutter`、`flutter_svg` 等）精确版本锁死在 [`app/pubspec.lock`](app/pubspec.lock)。

## 架构与技术选型

| 层 | 选择 | 用途与取舍理由 |
|---|---|---|
| 客户端 | Flutter + Dart | 单一工程共享领域模型、计费引擎与存储逻辑，同时支持 Android 移动端还原与 Windows 原生桌面自适应布局（侧栏、主从分栏、快捷键），避免 WebView 套壳或维护多套前端 |
| 状态与路由 | Riverpod + go_router | 首页概览、详情时间线与统计图表从同一份领域数据派生，不在组件内重复计算；路由仅管理页面导航与返回栈 |
| 本地数据库 | Drift + SQLite | 本地优先事实源（断网、未登录或远端故障时完整可读写）；事务提交后立即刷新 UI，优于无模式键值存储 |
| 本地提醒 | flutter_local_notifications | 后续接入 Android 与 Windows 到期提醒 |
| 同步后端（后置） | Serverpod + PostgreSQL | 后续双设备同步阶段复用 Dart 语言栈与单体 API，通过 Docker Compose + TLS 反向代理部署于个人服务器 |

### 数据模型与同步预留

- **事件驱动计费模型**：订阅不靠单表覆盖价格和日期，而是由「订阅主体 + 计费事件（初始订阅、手动续费、套餐升级、价格调整、停订、恢复、到期）」派生时间线、累计消费、年度预测和占比统计，完整保留升级前后的历史账期。
- **同步元数据预留**：本地表自首版起预留全局唯一标识、最后修改时间、软删除时间、单调递增版本号与来源设备标识。后续接入云同步时采用本地待发队列与增量拉取，单用户冲突按最后修改覆盖并保留变更历史，删除采用软删除墓碑标记。
- **备份格式规划**：完整导入/导出采用带结构版本号的 JSON（含订阅、事件、设置与同步元数据），CSV 仅用于外部查看分析；导出前须提示包含价格与备注等敏感信息。

### 演进路线

1. **已完成**：录屏抽帧与 `Android-5.6_Sol.html` 交互标尺；Flutter 领域模型、Drift 存储、计费单测与 Android 本地闭环 Demo。
2. **下一阶段（P0 补齐）**：Windows 桌面自适应布局与键盘交互、本地到期通知、版本化 JSON 完整导入/导出。
3. **远期后置**：Serverpod/PostgreSQL 双设备增量同步、联网汇率更新、AI 截图识别、分享卡等。

## 当前 UI 原型与录屏截帧

无需安装额外依赖，在仓库根目录启动任意静态文件服务器即可预览原型：

```powershell
D:\Python\python.exe -m http.server 4173 --bind 127.0.0.1
```

- 移动端标尺：`http://127.0.0.1:4173/Android-5.6_Sol.html`
- Windows 桌面布局方案稿：`windows-ds.html`、`windows-opus.html`、`windows-gemini.html`、`windows-kimi.html`

### 录屏抽帧与原型检查命令

```powershell
# 默认每 2 秒采样五段视频，输出单帧、4×3 分镜图和 manifest.json
.\scripts\extract-frames.ps1

# 密集采样指定片段（单位：秒）
.\scripts\extract-frames.ps1 -InputPath .\video\1000087223.mp4 -Start 12 -Duration 10 -Interval 0.5

# 从核对过的时间与坐标提取界面图标至 assets/recording/
.\scripts\extract-frames.ps1 -ExtractLogos

# 检查 Android-5.6_Sol.html 的语法、统计快照、日期边界、输入转义与导航
node .\scripts\check-prototype.cjs
```

| 录屏来源 | 覆盖内容 |
| --- | --- |
| `1000087223.mp4`（8–34s） | 首页七项原始订阅、概览切换、WPS 手动续费、图标选择、订阅详情 |
| `1000087223.mp4`（38–59s） | 年份/分类切换、月度折线、Top 订阅、2025/2026 占比统计、平替列表与提示卡关闭 |
| `1000087223.mp4`（62–104s） | 服务库列表、搜索/分类、模板预填、分类/周期选择、自动/手动续费表单 |
| `1000087224.mp4` | 外币（日元）价格、更新弹层、币种选择与立即升级分支 |
| `Screenrecorder-…23-13-01-9.mp4` | 下期更新、立即生效、扣费日选项、同扣费日错误提示 |
| `Screenrecorder-…23-14-20-209.mp4` | 币种/排序选择、订单记录空态、首页概览说明、兑换优惠码 |
| `Screenrecorder-…23-14-52-497.mp4` | 停止日期校验、最后付费账期、停止/取消停止、删除确认 |

原型边界：HTML 原型仅作内存交互演示，刷新即恢复初始状态；其中首页与统计页取自不同录制时刻的静态快照（如 2026 年总额 ¥1027.96、9 月 ¥79.14，以及 ChatGPT 升级前后的不同展示值），仅用于还原录屏画面，不作为 Flutter 客户端的计费真值。
