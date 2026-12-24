---
schema_version: 2
updated_at: "2026-12-24T14:30:34+08:00"
workspace: "."
branch: "main"
---

# 当前任务接力

## 当前状态

- 版本号以 `build.sh` 为准。安装包通过 GitHub Releases 分发，步骤见[构建与发版](../../README.md#构建与发版)。
- [炼狱模式](../../README.md#炼狱模式)从 v2.2 起提供。v2.3 加入[设置内预览](../../README.md#随时预览)，InfernoPlayback 控制手选、连播和重播，模拟读数与真实计时共用 CountdownFace 和 WidgetContainer。
- `WorkTimerModel.swift` 中的 `CardScene.at` 决定六个场景和 23 点彩蛋的进度。弹性和固定工时共用这套逻辑。旧预览版的 `workMode = inferno` 会迁回弹性工时，保留时段和时长。
- `PlayfulCopy.swift` 中的 `InfernoShift` 提供 50 条夜间短评与分时段的点击回复。菜单栏和卡片按同一个工作日选词，彩蛋期间卡片标题有独立文案。
- `WidgetContainer.swift` 在庆祝和故障时直接切换插画，避免两张脸重叠。烟花和角色的定位依赖原画，换图时见 [AGENTS.md](../../AGENTS.md)。
- 固定计时或手动补填若没有已封存的在岗片段，下班后再次有效解锁时只恢复显示，不补造片段。

## 验证

- `./Tests/run.sh` 覆盖场景切换、预览连播和重播、整晚 16 个半小时时段的短评轮换，以及自动计时、在岗记录和提醒等回归检查。
- 已离屏检查三种数字样式在桌面小窗和菜单栏浮层中的尺寸，并回读烟花版模拟动图，确认绿卡持续两秒。已在本机设置中验证小恶魔互动、整点彩蛋和连播至午夜。自然加时等真机验证项见 [BACKLOG.md](BACKLOG.md)。
