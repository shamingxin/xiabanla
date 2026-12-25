# 星空手账 Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal** 让用户打开幸福指数就能读懂本周、点开某天、回看往周的人格卡。

**Architecture** Swift 纯值类型生成一个工作周的分数和观察。SwiftUI 负责周与日期选择，星空封面独立封装视频生命周期。沿用本地 ActivityStore 和 PlayfulCopy。

**Tech Stack** Swift、SwiftUI、AppKit、AVFoundation、macOS 13、swiftc。

## Global Constraints

- 保留原有计分、封存规则、称号和短评原文。凌晨 5 点划分工作日，周一起算。
- 使用设置现有宽度、强调色与深浅模式。减弱动态时使用静态封面。
- 只读已有记录。测试使用临时库，不改真实工时、版本号和发布资产。未获明确要求不提交。

### Task 1. 周数据

在 `Tests/HappinessResultPresentationTests.swift` 替换旧重测流程断言，在 `Tests/run.sh` 加入纯值层与文案依赖。
- [x] 先跑 `./Tests/run.sh` 确认新测试因缺少 HappinessJournal 失败。测试核心样例为 `[0, 0, 180, 0, 0]` 与 `[36, 36, 36, 36, 36]`，两者均 82 分，观察和人格应不同。
- [x] 在 `Sources/下班啦/HappinessJournal.swift` 中按传入的工作日求周一。分数与发现只使用所选周的完整记录。复用 `HappinessScore.weeklySummary(sessions:)` 与 `PlayfulCopy.cards(for:)`。用周序号与加时分布稳定选取成对称号和短评。
- [x] 重跑 `./Tests/run.sh`，确认缺失、未结束、未来日期、跨年、同分与并列时长断言通过。

### Task 2. 手账与跳转

- [x] 在 `Tests/ActivityStoreTests.swift` 验证 `ScreenTimeState.showWeek(containing:)` 能选历史周和恢复当前周。先运行在岗测试确认缺少接口。
- [x] 在 `Sources/下班啦/ScreenTimeSupport.swift` 新增 `func showWeek(containing day: Date?) { pinnedDay = day; period = .week }`，在 `Sources/下班啦/SettingsView.swift` 把当前工作日、在岗状态和跳转闭包交给手账。
- [x] 重写 `Sources/下班啦/HappinessIndexView.swift`，只在进入、切周、工作日或在岗状态变化时读取 `activity.completedOfficeSessions(from:through:)`。显示七天轨迹、可点击的明细、所选周的发现与来信。无数据保留往周入口。
- [x] 在 `Sources/下班啦/HappinessSky.swift` 用静音循环视频和星光叠层构成封面。窗口隐藏即暂停，减弱动态显示静帧。运行 `./Tests/run.sh` 和 `./build.sh` 检查退出码为 0。

### Task 3. 交付检查

- [x] 在临时目录用模拟会话和 NSHostingView 或 ImageRenderer 检查 440pt 内容宽度的深浅色、三位数、空态、切周及点选日期，清除临时脚本。
- [x] 更新 `README.md` 与 `docs/project-context/CURRENT.md`。复查 `git diff --check` 无输出，`git status --short` 仅含任务文件。
