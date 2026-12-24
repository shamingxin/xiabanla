# 下班啦 · Agent 规则

macOS 菜单栏下班倒计时 App（SwiftUI + AppKit），功能说明见 README.md。

## 运行

- 构建：`./build.sh` → `build/下班啦.app`；脚本会先正常停止运行中的旧版、完成后启动新版，不要在构建前手动删除运行中的 `.app`
- 没有 Xcode，只有 Command Line Tools：不能用 `#Preview`；build.sh 用 vfsoverlay 屏蔽 CLT 里重复的 module.modulemap
- 没有屏幕录制权限。界面自查可用临时 `main.swift` 和 SwiftUI `ImageRenderer` 或 `NSHostingView.cacheDisplay` 离屏渲染，用完清理临时脚本。模拟时间时隔离偏好和数据库，禁用登录项和系统通知监听。不要改系统时间、真实工时或给正式 App 加调试开关。
- `osascript` 被禁用；本机 Python 的 PIL 架构不匹配，读 PNG 像素用纯 Python zlib 解码

## 目录

- `Sources/下班啦/`：WorkTimerModel（工时、自动计时、加时和 CardScene）、ReminderModel（提醒调度）、BubbleController（思考泡）、CountdownReadout（卡片读数和预览时序）、CountdownCardView（卡片、数字样式和小恶魔交互）、WidgetContainer（背景）、InfernoPreview（设置内预览）、StageEffects（场景配色和特效）、ImpMotion（角色动作）、SettingsView（设置面板）、TodayPanel（「今日工作」点阵屏和逐位时间输入）、AppDelegate（窗口和菜单栏）
- `Assets/Inferno/` 存放场景插画。`build.sh` 只打包运行时使用的四张图，`day.png` 留作角色设计参考。替换 `night.png` 时核对 ImpMotion 的眼睑和尾巴坐标，替换 `celebration.png` 时核对 CelebrationLights 的烟花中心。
- `Tests/`：由 run.sh 运行自动计时、在岗记录、提醒、幸福指数、文案轮换等回归测试（无 XCTest，只用 swiftc 编译成可执行文件跑断言）
- `Assets/Videos/`：提醒动画与幸福指数封面，素材规格和压缩参数见 README「视频素材」
- `docs/project-context/`：跨对话任务接力（CURRENT.md / BACKLOG.md），新对话先读 CURRENT.md 再核对 git

## 约定

- 设置窗口两栏布局，宽度固定 678，高度可上下拖动 500–1000、默认 680、松手后记住（`settingsWindowHeight`）；高度限制必须放在 `SettingsResizeDelegate.windowWillResize`，`contentMinSize/contentMaxSize` 在窗口显示后会被 NSHostingView 清零（侧边栏浮起面板内缩 8 + 宽 190，右内容区 480 宽，尺寸常量在 `SettingsMetrics`），hosting 的 `sizingOptions = []`，不要改成随内容自适应（会布局循环闪退）；窗口 fullSizeContentView + 空 unified 工具栏，红黄绿按钮落在侧边栏面板内，右侧顶部 15pt 半粗标题和按钮同一行
- 「提醒」页以原生标题栏附件承载「喝水／休息／下班」分段 Tab，不能放进系统标题栏拖拽区；这样点击事件不会被窗口拖拽截走。Tab 保持深色毛玻璃胶囊、36pt 总高（单项 68×30、上下各 3pt），提醒页右侧预留 10pt；选中或悬停项相邻分隔线透明但保留占位，避免宽度跳动。
- 设置面板分七个侧边栏分区，顺序为：「工作时间」（今日工作+上班规则，默认选中）、「提醒」（喝水／休息／下班提醒）、「通用」（登录项）、「在岗记录」（公司电脑上的实际在岗片段）、「幸福指数」、「外观」（依次为深浅模式与主题色、炼狱模式预览、「倒计时样式」独立成组，墙纸式 3 列预览网格 `CountdownStylePreview`，新增样式加枚举项 + 补预览画法即可）、「关于」（直接在内容区显示，不弹窗）；侧边栏每项是彩色圆角方块图标（分类色固定），选中态主题色实底，文字黑/白按底色亮度自动取（`Color.contrastingText`）
- 配色走环境值：卡片用 `\.cardPalette`，设置面板用 `\.settingsPalette`，设置交互强调色用 `\.themeAccent`（在 SettingsView 根部注入 `model.accentColor`）；不要写死 `Color.white` 或十六进制强调色
- UserDefaults key 改名要兼容老用户（如 `defaultStartTime` 沿用）
- **产品文案（2026-11 改版后）**：原「主题色」（黑/白/图片背景）现在叫「深浅模式」，只剩「浅色」「深色」两态，样式是系统设置「外观」同款窗口缩略图（`AppearanceThumbnail`）+ 下方文字；「主题色」独立控制交互强调色，支持预设及自定义十六进制色值。上传图片功能已下线（代码保留注释，未删除，见 `WidgetContainer.customImage`）；「倒计时样式」控制主卡片数字呈现（翻页 `flip` / 灵动岛 `dynamicIsland` / 待机时钟），只影响 CountdownCardView，不影响「今日工作」点阵面板
- 设置窗口是透明窗口 + SwiftUI 自绘 28pt 圆角和背景模糊（15.x SDK 在 macOS 26 只给小圆角）；`.ignoresSafeArea()` 必须在 SettingsView 修饰链最外层，放里层会裁掉顶部、红黄绿按钮露到窗外
- 设置配色三层半透明：侧边栏最透（`sidebarTintOpacity`）、内容区较实（`windowTintOpacity`）、卡片只叠极淡白/黑，不要改回不透明色块
- 三种数字样式的卡片宽度保持一致。灵动岛数字和分隔符宽度要对齐翻页样式的 `Metrics.tileSize` 和 `tileGap`，不要让切换样式时卡片跳动。
- [炼狱模式](README.md#炼狱模式)由 `CardScene.at` 根据本地时间与工作状态推导，工时模式仍为弹性和固定。23 点只让卡片大数字临时归零，底栏和菜单栏保留实际加时。开启「减弱动态效果」时大数字也显示实际值。设置预览只传模拟读数，复用卡片渲染，独立轮换吐槽，不创建第二个 WorkTimerModel。
- 自动计时判定测试：`./Tests/run.sh`（纯函数测试，真实锁屏/解锁时序仍需真机验收）；改自动计时逻辑必须同步更新测试
- 自动计时安全原则：拿不准就不开始（fail-closed）。解锁证据只来自「登录项在登录后 5 分钟内拉起」或非公开通知 `com.apple.screenIsUnlocked`；未锁屏时系统不给 `CGSSessionScreenIsLocked` 键，「没有这个键」不能当成已解锁；每个工作日只检查一次（`autoStartCheckedDay`），不要恢复已删除的「离开满 4 小时」规则
- 趣味称号、评语、提醒配文及加时短句集中在 PlayfulCopy.swift；轮换只用于表达状态或反馈。设置项、操作名和功能说明保持稳定。
- 产品文案：设置里叫「自动计时」「到工位缓冲」「缓冲时间」「上班日」；通用里的开关叫「登录时打开」
- 提醒动画库：喝水、放松、下班各自持久化所选文件名（UserDefaults `reminder.{water,egg,offWork}.selectedVideos`）；新/旧用户未存选择时默认全选，随机轮换和预览只从已选项取；每类至少保留一项，最后一项再次点击在设置页显示 2 秒「至少保留一个动画。」toast。动画库默认收起，离开「提醒」页后再次进入仍收起；右侧为 22pt 的「选择动画 / 预览动画」按钮，点击选择后显示 5 列缩略图网格，按钮改为「收起」。
- 只在用户明确同意后提交；通常只暂存 Sources/、Assets/、Tests/、build.sh、.gitignore 和文档，推送 main；.project-handoff.json、release/ 默认忽略不提交。只有用户明确要求时，才可强制暂存指定的 release 安装包
- 发版前改 build.sh 里的 CFBundleShortVersionString / CFBundleVersion；完整安装包打到 `release/下班啦-vX.Y.zip`。GitHub 仓库单文件超过 100 MB 时，保留完整包在本地，并将低于限制的分卷及合并说明随用户明确授权发布。

## 当前状态

构建版本见 `build.sh`，交接和待验证项见 [CURRENT.md](docs/project-context/CURRENT.md) 与 [BACKLOG.md](docs/project-context/BACKLOG.md)。推送源码和[发布安装包](README.md#构建与发版)分开处理。
