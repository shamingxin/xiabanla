import SwiftUI
import AppKit
import UniformTypeIdentifiers
import AVFoundation

/// 设置面板：参考 macOS 系统设置（菜单栏页）的分组样式
/// - 组标题：13pt 半粗，与行内文字左对齐
/// - 分组卡片：半透明浅色底、12pt 圆角、无描边，行间细分隔线
/// - 说明文字：次级色、11pt、左对齐，放在卡片下方
/// 设置面板侧边栏分区：对应系统设置左侧列表
enum SettingsSidebarItem: String, CaseIterable, Identifiable {
    case workHours = "工作时间"
    case reminderAnimations = "提醒"
    case general = "通用"
    case screenTime = "在岗记录"
    case happinessIndex = "幸福指数"
    case appearance = "外观"
    case about = "关于"

    var id: String { rawValue }

    /// 实心图标，放在彩色圆角方块里（系统设置左栏同款）
    var icon: String {
        switch self {
        case .workHours: return "clock.fill"
        case .screenTime: return "hourglass"
        case .happinessIndex: return "face.smiling.fill"
        case .reminderAnimations: return "bell.fill"
        case .general: return "gearshape.fill"
        case .appearance: return "circle.lefthalf.filled"
        case .about: return "info.circle.fill"
        }
    }

    /// 图标底色：分类色，固定不随主题色变化（和系统设置一样，每个分区一种颜色）
    var tint: Color {
        switch self {
        case .workHours: return Color(red: 1.0, green: 0.584, blue: 0.0)      // 橙
        case .screenTime: return Color(red: 0.38, green: 0.31, blue: 0.95)    // 紫
        case .happinessIndex: return Color(red: 1.0, green: 0.64, blue: 0.0)  // 暖黄
        case .reminderAnimations: return Color(red: 1.0, green: 0.231, blue: 0.188) // 红
        case .general: return Color(red: 0.557, green: 0.557, blue: 0.576)    // 灰
        case .appearance: return Color(red: 0.11, green: 0.11, blue: 0.118)    // 黑（系统设置「外观」同款）
        case .about: return Color(red: 0.0, green: 0.478, blue: 1.0)          // 蓝
        }
    }
}

/// 左侧分区列表：参考 macOS 26 系统设置
/// - 整块是内缩的浮起圆角面板（细描边），窗口红黄绿按钮落在面板顶部
/// - 每行：20pt 彩色圆角方块图标 + 13pt 文字，行高 32
/// - 选中态：主题色实底，文字按底色亮度自动取黑/白
struct SettingsSidebar: View {
    @Binding var selection: SettingsSidebarItem
    @Environment(\.settingsPalette) private var palette
    @Environment(\.themeAccent) private var accent
    @State private var hoveredItem: SettingsSidebarItem?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(SettingsSidebarItem.allCases) { item in
                row(item)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        // 顶部留出红黄绿按钮的位置（标题栏 52pt 高，面板从 8pt 开始）
        .padding(.top, SettingsMetrics.toolbarHeight - SettingsMetrics.sidebarInset + 4)
        .padding(.bottom, 10)
        .frame(width: SettingsMetrics.sidebarWidth)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: SettingsMetrics.sidebarRadius, style: .continuous)
                .fill(palette.sidebar.opacity(palette.sidebarTintOpacity))
        )
        .overlay(
            RoundedRectangle(cornerRadius: SettingsMetrics.sidebarRadius, style: .continuous)
                .strokeBorder(palette.sidebarStroke, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.12), radius: 6, y: 1)
        .padding([.leading, .top, .bottom], SettingsMetrics.sidebarInset)
    }

    private func row(_ item: SettingsSidebarItem) -> some View {
        let selected = selection == item
        return Button(action: { selection = item }) {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(item.tint.gradient)
                    .frame(width: 20, height: 20)
                    .overlay(
                        Image(systemName: item.icon)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Color.white.opacity(selected ? 0.35 : 0), lineWidth: 0.5)
                    )
                Text(item.rawValue)
                    .font(.system(size: 13))
                Spacer(minLength: 0)
            }
            .foregroundStyle(selected ? accent.contrastingText : Color.primary)
            .padding(.horizontal, 6)
            .frame(height: 32)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? accent : (hoveredItem == item ? accent.opacity(0.14) : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(selected ? Color.white.opacity(0.22) : .clear, lineWidth: 0.8)
            )
            .shadow(color: selected ? accent.opacity(0.18) : .clear, radius: 5, y: 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hoveredItem = hovering ? item : (hoveredItem == item ? nil : hoveredItem)
        }
        .accessibilityLabel(item.rawValue)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

extension Color {
    /// 放在这个颜色上的文字该用黑还是白：按 sRGB 相对亮度判断（黄、荧光绿用黑字，蓝、红用白字）
    var contrastingText: Color {
        guard let c = NSColor(self).usingColorSpace(.sRGB) else { return .white }
        func lin(_ v: CGFloat) -> CGFloat { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        let l = 0.2126 * lin(c.redComponent) + 0.7152 * lin(c.greenComponent) + 0.0722 * lin(c.blueComponent)
        return l > 0.4 ? Color.black.opacity(0.85) : .white
    }
}

struct SettingsView: View {
    @ObservedObject var model: WorkTimerModel
    @ObservedObject var reminders: ReminderModel
    @ObservedObject var navigation: SettingsNavigationState
    @ObservedObject var screenTimeState: ScreenTimeState
    @Environment(\.settingsPalette) private var palette
    @State private var showingInfernoPreview = false
    /// 顶部 toast 文案，nil 时隐藏
    @State private var toast: String?
    @State private var toastToken = 0
    /// 当前选中的侧边栏分区，默认「工作时间」
    /// 动画库仅在当前提醒页会话中展开；离开该分区即恢复收起。
    @State private var libraryExpansion = ReminderLibraryExpansionState()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 在岗时间的筛选状态由内容区与日期控制组共享。

    var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar(selection: $navigation.selectedSection)
            VStack(spacing: 0) {
                // 工具栏行：标题和窗口红黄绿按钮同一水平线，参考系统设置「外观」页顶部。
                // 可交互控件不能放在这个系统标题栏拖拽区域，否则鼠标事件会被窗口拖动手势吞掉。
                HStack(spacing: 12) {
                    Text(navigation.selectedSection.rawValue)
                        .font(.system(size: 15, weight: .semibold))
                    Spacer()
                }
                    .padding(.horizontal, SettingsMetrics.contentPadding)
                    .frame(height: SettingsMetrics.toolbarHeight)
                    .accessibilityAddTraits(.isHeader)

                ScrollView {
                    VStack(alignment: .leading, spacing: SettingsMetrics.sectionSpacing) {
                        switch navigation.selectedSection {
                        case .workHours:
                            todaySection
                            workSection
                        case .screenTime:
                            ScreenTimeView(model: model, state: screenTimeState, activity: reminders.activityStore, reminders: reminders)
                        case .happinessIndex:
                            HappinessIndexView(activity: reminders.activityStore,
                                               today: WorkTimerModel.workdayBase(for: model.now),
                                               startedAt: model.todayStartTime,
                                               isResting: model.isResting) { day in
                                screenTimeState.showWeek(containing: day)
                                navigation.selectedSection = .screenTime
                            }
                        case .reminderAnimations:
                            reminderSections
                        case .general:
                            SettingsCard {
                                SettingsRow("登录时打开") {
                                    SettingsSwitch(isOn: $model.launchAtLogin)
                                }
                            }
                            // 固定模式按设定时间倒计时，不需要自动开始
                            if model.workMode == .flexible { autoStartSection }
                            commuteBufferSection
                        case .appearance:
                            // 页面标题已经是「外观」，卡片上方不再重复小标题
                            SettingsCard {
                                // 参考系统设置「外观」行：标签左上，右侧窗口缩略图 + 下方文字
                                HStack(alignment: .top, spacing: 12) {
                                    Text("深浅模式").font(.system(size: 13))
                                        .padding(.top, 2)
                                    Spacer(minLength: 8)
                                    BackgroundPicker(model: model)
                                }
                                .padding(.horizontal, SettingsMetrics.inset)
                                .padding(.vertical, 12)
                                SettingsDivider()
                                SettingsRow("主题色") {
                                    AccentColorPicker(model: model)
                                }
                            }
                            SettingsCard {
                                SettingsRow("炼狱模式") {
                                    Button { showingInfernoPreview = true } label: {
                                        Label("预览玩法", systemImage: "play.fill")
                                    }
                                    .buttonStyle(GlassActionButtonStyle())
                                    .settingsHoverFeedback(cornerRadius: 14)
                                    .accessibilityLabel("预览炼狱模式")
                                }
                            }
                            .sheet(isPresented: $showingInfernoPreview) {
                                InfernoPreview(background: model.background, style: model.countdownStyle)
                            }
                            // 倒计时样式单独成组：可视化预览网格，参考系统设置「墙纸」，后续加样式直接往枚举里加
                            VStack(alignment: .leading, spacing: 0) {
                                SettingsHeader("倒计时样式")
                                CountdownStylePicker(model: model)
                            }
                        case .about:
                            AboutView()
                        }
                    }
                    .padding(.horizontal, SettingsMetrics.contentPadding)
                    .padding(.top, 4)
                    .padding(.bottom, 24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(width: SettingsMetrics.contentWidth)
        }
        // 宽度固定；高度跟随窗口（用户可上下拖动），由 AppDelegate 限制最小/最大高度
        .frame(width: SettingsMetrics.windowWidth)
        .frame(minHeight: SettingsMetrics.minWindowHeight, maxHeight: .infinity)
        .onChange(of: navigation.selectedSection) { section in
            if section != .reminderAnimations {
                libraryExpansion.collapseAll()
                navigation.selectedReminderTab = .water
            }
        }
        // 窗口外框圆角自己画：用 15.x SDK 编译时系统只给小圆角，和 macOS 26 系统设置对不上
        // 窗口本身是透明的（见 AppDelegate.applySettingsAppearance），可见形状完全由这里决定
        .background(
            ZStack {
                // 透出窗口后方桌面的模糊，参考系统设置
                SettingsBlurBackground(light: model.background == .light,
                                       cornerRadius: SettingsMetrics.windowRadius)
                // 内容区压一层较实的底色；侧边栏区域挖空，侧边栏自己铺更透的底，所以左边透出更多壁纸色
                WindowTintShape()
                    .fill(SettingsPalette.of(model.background).window
                            .opacity(SettingsPalette.of(model.background).windowTintOpacity),
                          style: FillStyle(eoFill: true))
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: SettingsMetrics.windowRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SettingsMetrics.windowRadius, style: .continuous)
                .strokeBorder(SettingsPalette.of(model.background).windowStroke, lineWidth: 1)
                .allowsHitTesting(false)
        )
        .environment(\.settingsPalette, SettingsPalette.of(model.background))
        .environment(\.colorScheme, model.background == .light ? .light : .dark)
        .environment(\.themeAccent, model.accentColor)
        .overlay(alignment: .top) {
            if let toast {
                ToastView(text: toast)
                    .padding(.top, SettingsMetrics.toolbarHeight)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.2), value: toast)
        // 必须放在最外层：整块（含圆角背景和裁切）铺到标题栏下面（窗口是 fullSizeContentView）
        // 放在里层的话，外层圆角背景仍按安全区排版，会把顶部 52pt 裁掉、红黄绿按钮露在窗口外
        .ignoresSafeArea()
    }

    /// 显示指定时长的 toast，并让读屏读出来。
    private func showToast(_ text: String, duration: TimeInterval = 2.5) {
        toastToken += 1
        let token = toastToken
        toast = text
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            if toastToken == token { toast = nil }
        }
    }

    private static let rangeResetToast = "上班时间的结束时间不能早于开始时间，已恢复默认设置。"

    // MARK: - 今日工作

    /// 改得最频繁的一块，用设备面板样式（见 TodayPanel.swift）和下面的列表区分开
    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsHeader("今日工作")
            TodayPanel(model: model, arrivalGuess: { defaultArrivalGuess })
        }
    }

    /// 点「补填」时先填一个规则里的上班时间（不晚于现在），再用上下箭头微调
    private var defaultArrivalGuess: Date {
        let base = WorkTimerModel.workdayBase(for: Date())
        return min(WorkTimerModel.time(model.ruleStartText, on: base), Date())
    }

    // MARK: - 上班规则

    /// 工时模式、工作时长、上班时间变化时，下班时间由模型自动重算
    private var workSection: some View {
        SettingsSection("上班规则") {
            SettingsRow("工时模式") {
                SettingsPicker("工时模式", selection: $model.workMode, options: WorkMode.allCases) { $0.title }
            }
            SettingsDivider()
            SettingsRow("工作时长") {
                SettingsPicker("工作时长", selection: $model.workHours,
                               options: Array(stride(from: 6.0, through: 12.0, by: 0.5))) { Self.hoursText($0) }
            }
            SettingsDivider()
            SettingsRow("上班时间") {
                if model.workMode == .fixed {
                    TimeField(date: ruleStartBinding, accessibilityLabel: "上班时间")
                } else {
                    HStack(spacing: 6) {
                        TimeField(date: ruleStartBinding, accessibilityLabel: "上班区间开始")
                        Text("–").foregroundStyle(.secondary).accessibilityHidden(true)
                        TimeField(date: ruleLatestBinding, accessibilityLabel: "上班区间结束")
                    }
                }
            }
            SettingsDivider()
            SettingsRow("下班时间") {
                ValueText(model.ruleEndText)
            }
        }
    }

    // MARK: - 自动开始上班

    /// 一个开关 + 开启后的上班日；开机自动开始依赖「登录时打开」，没开时给一条提示
    private var autoStartSection: some View {
        SettingsCard {
            SettingsRow("自动计时", subtitle: "上班日登录或解锁后，符合时间条件时自动开始。") {
                SettingsSwitch(isOn: $model.autoStartEnabled)
                    .accessibilityLabel("自动计时")
            }
            if model.autoStartEnabled {
                SettingsDivider()
                SettingsRow("上班日") {
                    WeekdayPicker(selection: $model.autoStartWeekdays)
                }
                if !model.launchAtLogin {
                    SettingsDivider()
                    HStack(spacing: 8) {
                        Text("启用「登录时打开」后，可随开机自动开始。")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 8)
                        Button("前往通用") { navigation.selectedSection = .general }
                            .buttonStyle(.plain)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.primary)
                            .settingsHoverFeedback(cornerRadius: 7)
                    }
                    .padding(.horizontal, SettingsMetrics.inset)
                    .padding(.vertical, 10)
                }
            }
        }
    }

    /// 独立于自动计时：不管自动开始还是手动点「开始上班」，到岗时间都按此回拨
    private var commuteBufferSection: some View {
        SettingsCard {
            SettingsRow("到工位缓冲", subtitle: "开始计时时，往前计入一段到工位的时间。") {
                SettingsSwitch(isOn: $model.commuteBufferEnabled)
                    .accessibilityLabel("到工位缓冲")
            }
            if model.commuteBufferEnabled {
                SettingsDivider()
                SettingsRow("缓冲时间") {
                    SettingsPicker("缓冲时间", selection: $model.commuteBufferMinutes,
                                   options: WorkTimerModel.commuteBufferOptions) { "\($0) 分钟" }
                }
            }
        }
    }

    // MARK: - 喝水提醒

    private var reminderSections: some View {
        VStack(alignment: .leading, spacing: SettingsMetrics.sectionSpacing) {
            selectedReminderContent
        }
    }

    @ViewBuilder
    private var selectedReminderContent: some View {
        switch navigation.selectedReminderTab {
        case .water:
            waterReminderSection
        case .rest:
            SettingsCard { eggRows }
        case .offWork:
            SettingsCard { offWorkRows }
        }
    }

    private var waterReminderSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: SettingsMetrics.sectionSpacing) {
                SettingsCard { waterRegularRows }
                if reminders.waterEnabled {
                    SettingsCard { waterStickyRows }
                }
            }
        }
    }

    @ViewBuilder
    private var waterRegularRows: some View {
        SettingsRow("喝水提醒") { SettingsSwitch(isOn: $reminders.waterEnabled) }
        if reminders.waterEnabled {
            SettingsDivider()
            SettingsRow("提醒间隔") {
                SettingsPicker("提醒间隔", selection: $reminders.waterIntervalMinutes,
                               options: ReminderModel.waterIntervals) { Self.minutesText($0) }
            }
            SettingsDivider()
            animationLibrary(.water)
        }
    }

    @ViewBuilder
    private var waterStickyRows: some View {
        SettingsRow("手动关闭提醒", subtitle: "提醒会持续显示，直到你手动关闭。") {
            SettingsSwitch(isOn: $reminders.waterSticky)
        }
        if reminders.waterSticky {
            SettingsDivider()
            SettingsRow("每日饮水目标") {
                SettingsPicker("每日饮水目标", selection: $reminders.dailyWaterGoalMilliliters,
                               options: ReminderModel.waterGoalOptions) { "\($0) ml" }
            }
            SettingsDivider()
            SettingsRow("单次饮水量") {
                SettingsPicker("单次饮水量", selection: $reminders.waterServingMilliliters,
                               options: ReminderModel.waterServingOptions) { "\($0) ml" }
            }
        }
    }

    // MARK: - 放松提醒

    @ViewBuilder
    private var eggRows: some View {
            SettingsRow("休息提醒") { SettingsSwitch(isOn: $reminders.eggEnabled) }
            if reminders.eggEnabled {
                SettingsDivider()
                SettingsRow("提醒间隔") {
                    SettingsPicker("提醒间隔", selection: $reminders.eggIntervalMinutes,
                                   options: ReminderModel.eggIntervals) { Self.minutesText($0) }
                }
                SettingsDivider()
                animationLibrary(.egg)
            }
    }

    // MARK: - 下班提醒

    @ViewBuilder
    private var offWorkRows: some View {
        SettingsRow("下班提醒") { SettingsSwitch(isOn: $reminders.offWorkEnabled) }
        if reminders.offWorkEnabled {
            SettingsDivider()
            animationLibrary(.offWork)
        }
    }

    /// 紧凑动画库：已选动画才进入提醒和预览的随机池。
    @State private var importingAnimations = false

    private func animationLibrary(_ kind: ReminderKind) -> some View {
        let videos = reminders.videos(kind)
        let selectedCount = reminders.selectedVideoNames(kind).count
        let accent = model.accentColor
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("播放动画").font(.system(size: 13))
                        Text("\(selectedCount) 个已选")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(accent)
                    }
                }
                Spacer(minLength: 8)
                Button(libraryExpansion.isExpanded(kind) ? "收起" : "选择动画") {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                        libraryExpansion.toggle(kind)
                    }
                }
                .controlSize(.regular)
                .buttonStyle(GlassActionButtonStyle())
                .settingsHoverFeedback(cornerRadius: 14)
                Button("预览动画") { reminders.preview(kind) }
                    .controlSize(.regular)
                    .disabled(videos.isEmpty)
                    .buttonStyle(GlassActionButtonStyle())
                    .settingsHoverFeedback(cornerRadius: 14)
            }

            if libraryExpansion.isExpanded(kind) {
                Group {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 5), spacing: 7) {
                        ForEach(videos, id: \.self) { url in
                            ReminderAnimationThumbnail(
                                url: url,
                                displayName: VideoLibrary.displayName(url, kind: kind),
                                selected: reminders.isVideoSelected(url, for: kind),
                                accent: accent,
                                palette: palette
                            ) {
                                if !reminders.toggleVideo(url, for: kind) {
                                    showToast("至少保留一个动画。", duration: 2)
                                }
                            }
                            .contextMenu {
                                Button("预览") { reminders.preview(url, kind: kind) }
                                Button("重命名") { renameAnimation(url, kind: kind) }
                                Divider()
                                Button("删除", role: .destructive) {
                                    do { try reminders.deleteVideo(url, kind: kind) }
                                    catch { showToast("删除失败，请稍后重试。") }
                                }
                            }
                        }
                        Button { importAnimations(kind) } label: {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(palette.card)
                                .aspectRatio(1, contentMode: .fit)
                                .overlay {
                                    Image(systemName: importingAnimations ? "hourglass" : "plus")
                                        .font(.system(size: 22, weight: .light))
                                        .foregroundStyle(.secondary)
                                }
                                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.separator, lineWidth: 1))
                                .contentShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                        .settingsHoverFeedback(cornerRadius: 8)
                        .disabled(importingAnimations)
                        .help("添加 GIF 或视频")
                        .accessibilityLabel("添加提醒动画")
                    }
                }
                Text("建议尺寸 1:1，动画修改仅在本电脑生效。")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, SettingsMetrics.inset)
        .padding(.vertical, 12)
    }


    private func renameAnimation(_ url: URL, kind: ReminderKind) {
        let alert = NSAlert()
        alert.messageText = "重命名动画"
        alert.addButton(withTitle: "保存")
        alert.addButton(withTitle: "取消")
        let field = NSTextField(string: VideoLibrary.displayName(url, kind: kind))
        field.frame = NSRect(x: 0, y: 0, width: 260, height: 24)
        alert.accessoryView = field
        alert.window.initialFirstResponder = field
        let completion: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .alertFirstButtonReturn else { return }
            let name = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else {
                showToast("名称不能为空。")
                return
            }
            reminders.renameVideo(url, kind: kind, name: name)
        }
        if let window = NSApp.keyWindow {
            alert.beginSheetModal(for: window, completionHandler: completion)
        } else {
            completion(alert.runModal())
        }
    }

    private func importAnimations(_ kind: ReminderKind) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.mpeg4Movie, .quickTimeMovie, .gif, UTType(filenameExtension: "m4v")!]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.prompt = "添加"
        panel.message = "添加 GIF、MP4、MOV 或 M4V，导入后自动选中。"
        panel.begin { response in
            guard response == .OK else { return }
            importingAnimations = true
            let sources = panel.urls
            DispatchQueue.global(qos: .userInitiated).async {
                var imported: [URL] = []
                var failed: [String] = []
                for source in sources {
                    let access = source.startAccessingSecurityScopedResource()
                    defer { if access { source.stopAccessingSecurityScopedResource() } }
                    do { imported.append(try VideoLibrary.importFile(source, for: kind)) }
                    catch { failed.append(source.lastPathComponent) }
                }
                DispatchQueue.main.async {
                    reminders.includeImportedVideos(imported, for: kind)
                    importingAnimations = false
                    if !failed.isEmpty {
                        showToast("无法导入 " + failed.joined(separator: "、") + "，请检查文件是否可播放。", duration: 5)
                    }
                }
            }
        }
    }

    private static func minutesText(_ m: Int) -> String {
        m >= 60 && m % 60 == 0 ? "每 \(m / 60) 小时" : (m > 60 ? "每 \(m / 60) 小时 \(m % 60) 分" : "每 \(m) 分钟")
    }

    // MARK: - 绑定

    private var ruleStartBinding: Binding<Date> {
        timeBinding(get: { model.ruleStartText }, set: { text in
            if !model.setStartText(text) { showToast(Self.rangeResetToast) }
        })
    }

    private var ruleLatestBinding: Binding<Date> {
        timeBinding(get: { model.latestTextForUI }, set: { text in
            if !model.setLatestText(text) { showToast(Self.rangeResetToast) }
        })
    }

    /// 把 "HH:mm" 字符串绑定成 Date，供时间选择器使用
    private func timeBinding(get: @escaping () -> String, set: @escaping (String) -> Void) -> Binding<Date> {
        Binding(
            get: {
                let m = WorkTimerModel.minutes(get())
                return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                set(String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0))
            }
        )
    }

    private static func hoursText(_ h: Double) -> String {
        h == h.rounded() ? "\(Int(h)) 小时" : String(format: "%.1f 小时", h)
    }
}

/// 缓存已解码的首帧，避免反复展开时重新读取视频。
private enum ReminderThumbnailCache {
    static let images = NSCache<NSURL, NSImage>()
    static let queue = DispatchQueue(label: "com.xiabanla.thumbnail", qos: .userInitiated)
}

/// 内置提醒视频的紧凑缩略图。首帧异步解码，解码失败时保持中性占位图。
private struct ReminderAnimationThumbnail: View {
    let url: URL
    let displayName: String
    let selected: Bool
    let accent: Color
    let palette: SettingsPalette
    let action: () -> Void

    @State private var thumbnail: NSImage?


    var body: some View {
        Button(action: action) {
            Rectangle()
                .fill(palette.card)
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    GeometryReader { geometry in
                        thumbnailContent(size: geometry.size)
                    }
                }
                .overlay(alignment: .topTrailing) {
                Image(systemName: selected ? "checkmark" : "plus")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(selected ? accent.contrastingText : .secondary)
                    .frame(width: 19, height: 19)
                    .background(Circle().fill(selected ? accent : palette.chevronBase))
                    .padding(5)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(selected ? accent : palette.separator, lineWidth: selected ? 2 : 1)
            )
            .opacity(selected ? 1 : 0.56)
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .settingsHoverFeedback(cornerRadius: 8)
        .onAppear(perform: loadThumbnail)
        .accessibilityLabel("\(displayName)，\(selected ? "已选中" : "未选中")")
        .accessibilityHint(selected ? "取消后至少需保留一个动画" : "加入随机播放")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder
    private func thumbnailContent(size: CGSize) -> some View {
        if let thumbnail {
            Image(nsImage: thumbnail)
                .resizable()
                .scaledToFill()
                .frame(width: size.width, height: size.height)
                .clipped()
                .overlay(alignment: .bottomLeading) {
                    Text(displayName)
                        .font(.system(size: 9, weight: .semibold))
                        .lineLimit(1)
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.85), radius: 2)
                        .padding(5)
                }
        } else {
            LinearGradient(colors: [palette.chevronBase, palette.separator], startPoint: .topLeading, endPoint: .bottomTrailing)
                .overlay {
                    Image(systemName: "play.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .overlay(alignment: .bottomLeading) {
                    Text(displayName)
                        .font(.system(size: 9, weight: .semibold))
                        .lineLimit(1)
                        .foregroundStyle(.secondary)
                        .padding(5)
                }
        }
    }

    private func loadThumbnail() {
        guard thumbnail == nil else { return }
        if url.pathExtension.lowercased() == "gif" {
            thumbnail = NSImage(contentsOf: url)
            return
        }
        let videoURL = url
        if let cached = ReminderThumbnailCache.images.object(forKey: videoURL as NSURL) {
            thumbnail = cached
            return
        }
        ReminderThumbnailCache.queue.async {
            if let cached = ReminderThumbnailCache.images.object(forKey: videoURL as NSURL) {
                DispatchQueue.main.async { thumbnail = cached }
                return
            }
            let generator = AVAssetImageGenerator(asset: AVAsset(url: videoURL))
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 240, height: 160)
            let image = try? generator.copyCGImage(at: .zero, actualTime: nil)
            guard let image else { return }
            let result = NSImage(cgImage: image, size: .zero)
            ReminderThumbnailCache.images.setObject(result, forKey: videoURL as NSURL)
            DispatchQueue.main.async { thumbnail = result }
        }
    }
}

/// 参考 macOS 日历的分段控件：深色毛玻璃底、选中时浮起，激活项旁不保留分隔线。
// MARK: - 系统设置风格的基础组件

/// 一个设置分组：标题 + 卡片 + 可选说明
struct SettingsSection<Content: View>: View {
    let title: String
    let footer: String?
    @ViewBuilder let content: Content

    init(_ title: String, footer: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.footer = footer
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsHeader(title)
            SettingsCard { content }

            if let footer {
                Text(footer)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, SettingsMetrics.inset)
                    .padding(.top, 8)
            }
        }
    }
}

/// 一个标题下放多张卡片，卡片之间留 10pt 间距
struct SettingsGroup<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsHeader(title)
            VStack(spacing: 10) { content }
        }
    }
}

/// 组标题：13pt 半粗，与卡片内文字左对齐
struct SettingsHeader: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, SettingsMetrics.inset)
            .padding(.bottom, 8)
            .accessibilityAddTraits(.isHeader)
    }
}

/// 圆角卡片容器
struct SettingsCard<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.settingsPalette) private var palette

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) { content }
            .background(
                RoundedRectangle(cornerRadius: SettingsMetrics.cardRadius, style: .continuous)
                    .fill(palette.card)
            )
            .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
    }
}

/// 设置面板的轻量悬停反馈：仅提示可点击，不改变布局或主题层级。
private struct SettingsHoverFeedback: ViewModifier {
    @Environment(\.settingsPalette) private var palette
    @Environment(\.isEnabled) private var isEnabled
    let cornerRadius: CGFloat
    @State private var hovering = false

    func body(content: Content) -> some View {
        content
            // 放在内容上层：此前极淡的背景被玻璃按钮自己的底色覆盖，视觉上等于没有悬停态。
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(isEnabled && hovering ? palette.hoverSurface : .clear)
                    .allowsHitTesting(false)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(isEnabled && hovering ? palette.hoverStroke : .clear, lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .onHover {
                hovering = isEnabled && $0
            }
            .animation(.easeOut(duration: 0.12), value: hovering)
    }
}

/// 次要操作按钮：圆角玻璃底、双层细描边和按下时的轻微压入感。
struct GlassActionButtonStyle: ButtonStyle {
    @Environment(\.settingsPalette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(
                Capsule()
                    .fill(configuration.isPressed ? palette.chevronBase.opacity(0.72) : palette.chevronBase)
            )
            .overlay(
                Capsule().strokeBorder(Color.white.opacity(0.20), lineWidth: 0.8)
            )
            .overlay(
                Capsule().inset(by: 1).strokeBorder(Color.black.opacity(0.13), lineWidth: 0.5)
            )
            .shadow(color: .black.opacity(configuration.isPressed ? 0.04 : 0.14), radius: 3, y: 1)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

extension View {
    func settingsHoverFeedback(cornerRadius: CGFloat = 8) -> some View {
        modifier(SettingsHoverFeedback(cornerRadius: cornerRadius))
    }
}

/// 一行：左侧标签，右侧控件
/// 可选副标题：标签下方一行次级色说明，参考系统设置「接入电源时启动」
struct SettingsRow<Trailing: View>: View {
    let label: String
    let subtitle: String?
    @ViewBuilder let trailing: Trailing

    init(_ label: String, subtitle: String? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.label = label
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(label).font(.system(size: 13))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, SettingsMetrics.inset)
        .padding(.vertical, subtitle == nil ? 0 : 8)
        .frame(maxWidth: .infinity, minHeight: 40)
        .contentShape(Rectangle())
    }
}

/// 系统设置风格的下拉（参考「能耗 › 接入电源时启动」）
/// - 默认：文字 + 右侧小圆底上下箭头
/// - 悬停：整块浅色圆角底，圆底隐去
/// - 按下：底色再亮一档，弹出系统原生菜单（选中项打勾，菜单对齐当前项）
struct SettingsPicker<Value: Hashable>: View {
    @Environment(\.settingsPalette) private var palette
    let label: String
    @Binding var selection: Value
    let options: [Value]
    let title: (Value) -> String

    @State private var hovering = false
    @State private var pressed = false

    init(_ label: String, selection: Binding<Value>, options: [Value], title: @escaping (Value) -> String) {
        self.label = label
        self._selection = selection
        self.options = options
        self.title = title
    }

    private var active: Bool { hovering || pressed }

    var body: some View {
        HStack(spacing: 14) {
            Text(title(selection))
                .font(.system(size: 13))
                .monospacedDigit()
            UpDownChevron()
                .stroke(Color.primary.opacity(0.85),
                        style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
                .frame(width: 12, height: 12)
                .frame(width: 22, height: 22)
                .background(Circle().fill(active ? Color.clear : palette.chevronBase))
        }
        .padding(.leading, 10)
        .padding(.trailing, 3)
        .frame(height: 28)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(active ? palette.hoverSurface.opacity(pressed ? 1.28 : 1) : .clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(hovering ? palette.hoverStroke : .clear, lineWidth: 1)
        )
        .animation(.easeOut(duration: 0.12), value: hovering)
        .animation(.easeOut(duration: 0.08), value: pressed)
        .accessibilityHidden(true)
        // 点击交给透明的系统弹出按钮处理：菜单位置、键盘、读屏都是原生的
        .overlay(
            PopUpOverlay(titles: options.map(title),
                         selectedIndex: options.firstIndex(of: selection) ?? 0,
                         label: label,
                         onSelect: { index in
                             if options.indices.contains(index) { selection = options[index] }
                         },
                         onHover: { hovering = $0 },
                         onPress: { pressed = $0 })
        )
    }
}

/// 系统设置下拉用的箭头：设计稿 Assets/Icons/updown-chevron.svg（12×12 画板，线宽 1.2）
/// 按 12×12 坐标描点，再缩放到实际尺寸，保证和设计稿一致
private struct UpDownChevron: Shape {
    func path(in r: CGRect) -> Path {
        let sx = r.width / 12, sy = r.height / 12
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * sx, y: r.minY + y * sy) }
        var p = Path()
        // 下箭头 ∨
        p.move(to: pt(9.95262, 7.31759))
        p.addLine(to: pt(8.63503, 8.63518))
        p.addLine(to: pt(6.6323, 10.6379))
        p.addCurve(to: pt(5.36741, 10.6379), control1: pt(6.28301, 10.9872), control2: pt(5.7167, 10.9872))
        p.addLine(to: pt(3.36467, 8.63518))
        p.addLine(to: pt(2.04708, 7.31759))
        // 上箭头 ∧
        p.move(to: pt(9.95262, 4.68241))
        p.addLine(to: pt(8.63503, 3.36482))
        p.addLine(to: pt(6.6323, 1.36208))
        p.addCurve(to: pt(5.36741, 1.36208), control1: pt(6.28301, 1.01279), control2: pt(5.7167, 1.01279))
        p.addLine(to: pt(3.36467, 3.36482))
        p.addLine(to: pt(2.04708, 4.68241))
        return p
    }
}

/// 透明的 NSPopUpButton，只负责响应点击、弹菜单，外观由 SwiftUI 绘制
private struct PopUpOverlay: NSViewRepresentable {
    @Environment(\.colorScheme) private var colorScheme
    let titles: [String]
    let selectedIndex: Int
    let label: String
    let onSelect: (Int) -> Void
    let onHover: (Bool) -> Void
    let onPress: (Bool) -> Void

    func makeNSView(context: Context) -> HoverPopUpControl {
        let control = HoverPopUpControl(frame: .zero)
        let button = control.button
        button.isTransparent = true
        button.isBordered = false
        // 不画系统自带的上下箭头，箭头由 SwiftUI 按设计稿绘制，避免重影
        (button.cell as? NSPopUpButtonCell)?.arrowPosition = .noArrow
        button.font = .systemFont(ofSize: 13)
        button.target = context.coordinator
        button.action = #selector(Coordinator.changed(_:))
        return control
    }

    func updateNSView(_ control: HoverPopUpControl, context: Context) {
        let button = control.button
        context.coordinator.parent = self
        control.hoverFill = colorScheme == .dark
            ? NSColor.white.withAlphaComponent(0.04)
            : NSColor.black.withAlphaComponent(0.035)
        control.hoverStroke = colorScheme == .dark
            ? NSColor.white.withAlphaComponent(0.025)
            : NSColor.black.withAlphaComponent(0.025)
        if button.itemTitles != titles {
            button.removeAllItems()
            button.addItems(withTitles: titles)
        }
        if button.indexOfSelectedItem != selectedIndex { button.selectItem(at: selectedIndex) }
        button.setAccessibilityLabel(label)
        control.onHover = onHover
        button.onPress = {
            control.pressed = $0
            onPress($0)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject {
        var parent: PopUpOverlay
        init(_ parent: PopUpOverlay) { self.parent = parent }
        @objc func changed(_ sender: NSPopUpButton) { parent.onSelect(sender.indexOfSelectedItem) }
    }
}

/// 透明的原生菜单按钮不绘制自身；由同一 AppKit 容器在其下方直接绘制可见 hover，
/// 避免 SwiftUI 与 NSView 覆盖层之间的状态／合成边界吞掉反馈。
final class HoverPopUpControl: NSView {
    let button = HoverPopUpButton(frame: .zero, pullsDown: false)
    var onHover: ((Bool) -> Void)?
    var hoverFill: NSColor = .clear { didSet { needsDisplay = true } }
    var hoverStroke: NSColor = .clear { didSet { needsDisplay = true } }
    var hovered = false { didSet { needsDisplay = true } }
    var pressed = false { didSet { needsDisplay = true } }
    private var mouseMonitor: Any?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = false
        addSubview(button)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let mouseMonitor { NSEvent.removeMonitor(mouseMonitor); self.mouseMonitor = nil }
        guard window != nil else { setHovered(false); return }
        mouseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged, .leftMouseUp]) { [weak self] event in
            guard let self, let window = self.window else { return event }
            let point = self.convert(event.locationInWindow, from: nil)
            let inside = event.window === window && !self.isHiddenOrHasHiddenAncestor && self.bounds.contains(point) && self.visibleRect.contains(point)
            if inside != self.hovered { self.setHovered(inside) }
            return event
        }
    }

    deinit {
        if let mouseMonitor { NSEvent.removeMonitor(mouseMonitor) }
    }

    override var isOpaque: Bool { false }

    override func layout() {
        super.layout()
        button.frame = bounds
    }

    private func setHovered(_ isHovered: Bool) {
        hovered = isHovered
        onHover?(isHovered)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 7, yRadius: 7)
        let fill = hovered ? hoverFill : .clear
        fill.setFill()
        path.fill()
        if hovered {
            hoverStroke.setStroke()
            path.lineWidth = 1
            path.stroke()
        }
    }
}

/// 带悬停 / 按下回调的弹出按钮
final class HoverPopUpButton: NSPopUpButton {
    var onPress: ((Bool) -> Void)?

    /// 菜单弹出期间 super.mouseDown 会阻塞，返回即表示菜单已关闭
    override func mouseDown(with event: NSEvent) {
        onPress?(true)
        super.mouseDown(with: event)
        onPress?(false)
    }
}

/// 顶部轻提示
struct ToastView: View {
    @Environment(\.settingsPalette) private var palette
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(Color(red: 1.0, green: 0.74, blue: 0.18))
            Text(text)
        }
        .font(.system(size: 12, weight: .medium))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Capsule().fill(palette.toast))
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.25), radius: 8, y: 2)
        .accessibilityElement(children: .combine)
    }
}

/// 系统设置风格的小开关
struct SettingsSwitch: View {
    @Binding var isOn: Bool

    var body: some View {
        Toggle("", isOn: $isOn)
            .labelsHidden()
            .toggleStyle(AccentSwitchStyle())
    }
}

/// 自绘开关：开启时用「今日工作」面板的强调色
/// 系统开关跟随系统强调色，窗口失焦还会变灰，所以自己画，保证颜色稳定
struct AccentSwitchStyle: ToggleStyle {
    @Environment(\.settingsPalette) private var palette
    @Environment(\.colorScheme) private var scheme
    @Environment(\.themeAccent) private var accent

    func makeBody(configuration: Configuration) -> some View {
        let on = configuration.isOn
        let offTrack = scheme == .light ? Color.black.opacity(0.12) : Color.white.opacity(0.16)
        return Button { configuration.isOn.toggle() } label: {
            ZStack(alignment: on ? .trailing : .leading) {
                Capsule()
                    .fill(on ? accent : offTrack)
                    .overlay(Capsule().strokeBorder(Color.black.opacity(0.08), lineWidth: 0.5))
                Circle()
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.25), radius: 1, y: 0.5)
                    .padding(2)
            }
            .frame(width: 32, height: 18)
            .animation(.easeOut(duration: 0.15), value: on)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .settingsHoverFeedback(cornerRadius: 10)
        .accessibilityElement()
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(on ? "开" : "关")
        .accessibilityAction { configuration.isOn.toggle() }
    }
}

/// 上班日选择：一到日 7 个圆形按钮，选中用主题色实底
/// selection 存 Calendar weekday（1 = 周日 … 7 = 周六），界面按周一开头排列
struct WeekdayPicker: View {
    @Binding var selection: Set<Int>
    @Environment(\.themeAccent) private var accent

    private static let days: [(weekday: Int, title: String)] =
        [(2, "一"), (3, "二"), (4, "三"), (5, "四"), (6, "五"), (7, "六"), (1, "日")]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Self.days, id: \.weekday) { day in
                let on = selection.contains(day.weekday)
                Button {
                    if on { selection.remove(day.weekday) } else { selection.insert(day.weekday) }
                } label: {
                    Text(day.title)
                        .font(.system(size: 11, weight: on ? .semibold : .regular))
                        .foregroundStyle(on ? accent.contrastingText : Color.primary.opacity(0.75))
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(on ? accent : Color.primary.opacity(0.08)))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .settingsHoverFeedback(cornerRadius: 12)
                .accessibilityLabel("周" + day.title)
                .accessibilityValue(on ? "已选" : "未选")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

/// 只读数值（自动计算的时间），次级色等宽数字
struct ValueText: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .monospacedDigit()
            .foregroundStyle(.secondary)
    }
}

/// 行间分隔线：左右与文字对齐内缩
struct SettingsDivider: View {
    @Environment(\.settingsPalette) private var palette
    var body: some View {
        Rectangle()
            .fill(palette.separator)
            .frame(height: 0.5)
            .padding(.horizontal, SettingsMetrics.inset)
    }
}

/// 设置面板配色：中性 Apple 灰白 / 深石墨底上的三层玻璃材质。
struct SettingsPalette {
    var window: Color
    var card: Color
    var separator: Color
    /// 下拉箭头的小圆底
    var chevronBase: Color
    /// 所有可点击控件共用的前置悬停材质。
    var hoverSurface: Color
    var hoverStroke: Color
    var toast: Color
    /// 侧边栏浮起面板底色与描边
    var sidebar: Color
    var sidebarStroke: Color
    /// 自绘窗口外框描边（代替系统窗口边缘的细高光线）
    var windowStroke: Color
    /// 背景模糊上压的底色不透明度：内容区较实、侧边栏较透
    var windowTintOpacity: Double
    var sidebarTintOpacity: Double
    var nsWindow: NSColor

    // 参考 macOS 26 系统设置：三层都是半透明，叠在窗口底部的背景模糊上
    // - 侧边栏：底色最透，壁纸颜色透出最明显
    // - 内容区：底色较实，只隐约透一点
    // - 卡片：在内容区上再叠一层很淡的白（深色）/ 黑（浅色），本身不遮挡模糊
    // 底色用中性冷灰，不再用偏暖的 #222120，避免和壁纸色调打架
    static let dark = SettingsPalette(
        window: Color(red: 0.075, green: 0.082, blue: 0.095),
        card: Color.white.opacity(0.10),
        separator: Color.white.opacity(0.10),
        chevronBase: Color.white.opacity(0.12),
        hoverSurface: Color.white.opacity(0.04),
        hoverStroke: Color.white.opacity(0.025),
        toast: Color(red: 0.13, green: 0.14, blue: 0.16),
        sidebar: Color(red: 0.075, green: 0.082, blue: 0.095),
        sidebarStroke: Color.white.opacity(0.14),
        windowStroke: Color.white.opacity(0.18),
        windowTintOpacity: 0.54,
        sidebarTintOpacity: 0.20,
        nsWindow: NSColor(srgbRed: 0.075, green: 0.082, blue: 0.095, alpha: 1))

    static let light = SettingsPalette(
        window: Color(red: 0.96, green: 0.955, blue: 0.94),
        card: Color.white.opacity(0.62),
        separator: Color.black.opacity(0.08),
        chevronBase: Color.black.opacity(0.08),
        hoverSurface: Color.black.opacity(0.035),
        hoverStroke: Color.black.opacity(0.025),
        toast: Color(red: 0.96, green: 0.955, blue: 0.94),
        sidebar: Color(red: 0.96, green: 0.955, blue: 0.94),
        sidebarStroke: Color.white.opacity(0.58),
        windowStroke: Color.white.opacity(0.62),
        windowTintOpacity: 0.58,
        sidebarTintOpacity: 0.24,
        nsWindow: NSColor(srgbRed: 0.96, green: 0.955, blue: 0.94, alpha: 1))

    static func of(_ background: AppBackground) -> SettingsPalette {
        background == .light ? .light : .dark
    }
}

private struct SettingsPaletteKey: EnvironmentKey {
    static let defaultValue = SettingsPalette.dark
}

extension EnvironmentValues {
    var settingsPalette: SettingsPalette {
        get { self[SettingsPaletteKey.self] }
        set { self[SettingsPaletteKey.self] = newValue }
    }
}

/// 设置内的强调色环境值，由外观设置中的主题色决定。
private struct ThemeAccentKey: EnvironmentKey {
    static let defaultValue = AccentPreset.systemBlue
}

extension EnvironmentValues {
    var themeAccent: Color {
        get { self[ThemeAccentKey.self] }
        set { self[ThemeAccentKey.self] = newValue }
    }
}

/// 无边框时间选择器：只显示数字和右侧上下箭头，数字底下没有输入框
/// SwiftUI 的 DatePicker 去不掉边框，所以直接包一层 NSDatePicker
struct TimeField: View {
    @Binding var date: Date
    var minDate: Date? = nil
    var maxDate: Date? = nil
    var accessibilityLabel: String = "时间"
    @Environment(\.settingsPalette) private var palette
    @State private var hovering = false

    var body: some View {
        NativeTimeField(date: $date,
                        minDate: minDate,
                        maxDate: maxDate,
                        accessibilityLabel: accessibilityLabel,
                        onHover: { hovering = $0 })
            .padding(.horizontal, 6)
            .frame(height: 28)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(hovering ? palette.hoverSurface : .clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(hovering ? palette.hoverStroke : .clear, lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .animation(.easeOut(duration: 0.12), value: hovering)
    }
}

private struct NativeTimeField: NSViewRepresentable {
    @Binding var date: Date
    var minDate: Date? = nil
    var maxDate: Date? = nil
    var accessibilityLabel: String = "时间"
    let onHover: (Bool) -> Void

    func makeNSView(context: Context) -> HoverDatePicker {
        let picker = HoverDatePicker()
        picker.datePickerStyle = .textFieldAndStepper
        picker.datePickerElements = .hourMinute
        picker.isBezeled = false
        picker.isBordered = false
        picker.drawsBackground = false
        picker.focusRingType = .none
        picker.wantsLayer = true
        picker.layer?.cornerRadius = 6
        picker.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
        picker.target = context.coordinator
        picker.action = #selector(Coordinator.changed(_:))
        picker.setContentHuggingPriority(.required, for: .horizontal)
        picker.setAccessibilityLabel(accessibilityLabel)
        picker.onHover = onHover
        return picker
    }

    func updateNSView(_ picker: HoverDatePicker, context: Context) {
        context.coordinator.parent = self
        picker.minDate = minDate
        picker.maxDate = maxDate
        if picker.dateValue != date { picker.dateValue = date }
        picker.onHover = onHover
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject {
        var parent: NativeTimeField
        init(_ parent: NativeTimeField) { self.parent = parent }
        @objc func changed(_ sender: NSDatePicker) { parent.date = sender.dateValue }
    }
}

/// 无边框时间字段仍保留明确的悬停面，和下拉、开关的可交互提示保持一致。
final class HoverDatePicker: NSDatePicker {
    var onHover: ((Bool) -> Void)?
    private var trackingArea: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea { removeTrackingArea(trackingArea) }
        let area = NSTrackingArea(rect: .zero,
                                  options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                  owner: self)
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        onHover?(true)
    }

    override func mouseExited(with event: NSEvent) {
        onHover?(false)
    }
}

/// 设置窗口的背景模糊：透出窗口后方的桌面（behindWindow），随深浅模式切换外观
/// 用遮罩图做圆角，SwiftUI 的 clipShape 裁不到 NSVisualEffectView 的模糊层
struct SettingsBlurBackground: NSViewRepresentable {
    var light: Bool
    var cornerRadius: CGFloat

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.state = .active
        view.material = .underWindowBackground
        view.maskImage = Self.maskImage(cornerRadius: cornerRadius)
        update(view)
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) { update(view) }

    private func update(_ view: NSVisualEffectView) {
        view.appearance = NSAppearance(named: light ? .aqua : .darkAqua)
    }

    private static func maskImage(cornerRadius r: CGFloat) -> NSImage {
        let edge = r * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: r, yRadius: r).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: r, left: r, bottom: r, right: r)
        image.resizingMode = .stretch
        return image
    }
}

/// 整个窗口减去侧边栏面板的形状（配合 eoFill 使用），让内容区和侧边栏各自控制透明度
struct WindowTintShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addRect(rect)
        let m = SettingsMetrics.self
        let sidebar = CGRect(x: rect.minX + m.sidebarInset, y: rect.minY + m.sidebarInset,
                             width: m.sidebarWidth, height: rect.height - m.sidebarInset * 2)
        p.addRoundedRect(in: sidebar, cornerSize: CGSize(width: m.sidebarRadius, height: m.sidebarRadius),
                         style: .continuous)
        return p
    }
}

enum SettingsMetrics {
    /// 卡片内左右边距，标题和说明文字也与之对齐
    static let inset: CGFloat = 12
    /// 窗口标题栏（带空工具栏）高度，红黄绿按钮垂直居中在这一行
    static let toolbarHeight: CGFloat = 52
    /// 侧边栏浮起面板：距窗口边缘内缩、宽度、圆角
    static let sidebarInset: CGFloat = 8
    static let sidebarWidth: CGFloat = 190
    static let sidebarRadius: CGFloat = 20
    /// 内容卡片圆角
    static let cardRadius: CGFloat = 16
    /// 所有设置页相邻卡片或内容组的垂直间距；卡片内部行距不使用此值。
    static let sectionSpacing: CGFloat = 16
    /// 右侧内容区宽度（「今日工作」面板按这个宽度设计，不要改）与左右留白
    static let contentWidth: CGFloat = 480
    static let contentPadding: CGFloat = 20
    /// 窗口固定尺寸：不随内容自适应，避免布局循环
    static let windowWidth: CGFloat = sidebarInset + sidebarWidth + contentWidth
    /// 设置窗口默认高度（首次打开、没有拖动记录时）
    static let windowHeight: CGFloat = 680
    /// 用户拖动高度的范围
    static let minWindowHeight: CGFloat = 500
    static let maxWindowHeight: CGFloat = 1000
    /// 窗口外框圆角：和侧边栏面板同心（内缩 8 + 面板圆角 20）
    static let windowRadius: CGFloat = sidebarInset + sidebarRadius
}

/// 深浅模式选择：参考系统设置「外观」，窗口缩略图 + 下方文字，选中态主题色描边
/// 顺序和系统一致：浅色在前、深色在后
/// 曾有「上传图片」第三态，已下线（代码见 WidgetContainer.customImage 注释，未删除）
struct BackgroundPicker: View {
    @ObservedObject var model: WorkTimerModel
    @Environment(\.themeAccent) private var accent

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            option(.light, title: "浅色")
            option(.dark, title: "深色")
        }
    }

    private func option(_ value: AppBackground, title: String) -> some View {
        let selected = model.background == value
        return Button(action: { model.background = value }) {
            VStack(spacing: 6) {
                AppearanceThumbnail(light: value == .light)
                    .padding(3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(selected ? accent : Color.clear, lineWidth: 3)
                    )
                Text(title)
                    .font(.system(size: 12, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? Color.primary : Color.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .settingsHoverFeedback(cornerRadius: 10)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// 深浅模式缩略图：蓝色渐变壁纸上叠两扇小窗（后窗带蓝色条，前窗带红黄绿三点）
/// 浅色是白窗，深色是深灰窗，和系统设置「外观」缩略图同一画法
struct AppearanceThumbnail: View {
    let light: Bool

    var body: some View {
        let wallpaper: [Color] = light
            ? [Color(red: 0.62, green: 0.78, blue: 1.0), Color(red: 0.18, green: 0.42, blue: 0.95)]
            : [Color(red: 0.22, green: 0.20, blue: 0.62), Color(red: 0.06, green: 0.08, blue: 0.28)]
        let backWindow = light ? Color(white: 0.94) : Color(red: 0.16, green: 0.16, blue: 0.22)
        let frontWindow = light ? Color.white : Color(red: 0.11, green: 0.11, blue: 0.13)
        let windowBlue = Color(red: 0.25, green: 0.47, blue: 1.0)

        return ZStack(alignment: .topLeading) {
            LinearGradient(colors: wallpaper, startPoint: .topLeading, endPoint: .bottomTrailing)

            // 后窗：顶部一条蓝色高亮
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(backWindow)
                .frame(width: 58, height: 26)
                .overlay(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(windowBlue)
                        .frame(width: 40, height: 5)
                        .padding(.top, 5)
                        .padding(.leading, 5)
                }
                .offset(x: 5, y: 5)

            // 前窗：红黄绿三点
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(frontWindow)
                .frame(width: 40, height: 20)
                .overlay {
                    HStack(spacing: 3) {
                        Circle().fill(Color(red: 1.0, green: 0.37, blue: 0.34))
                        Circle().fill(Color(red: 1.0, green: 0.74, blue: 0.18))
                        Circle().fill(Color(red: 0.16, green: 0.79, blue: 0.25))
                    }
                    .frame(height: 5)
                }
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                .offset(x: 24, y: 24)
        }
        .frame(width: 68, height: 46, alignment: .topLeading)
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
        )
        .accessibilityHidden(true)
    }
}

/// 主题色选择：5 个预设色块 + 自定义十六进制输入
/// 选中态用一个细描边圈标出，和深浅模式的按钮高亮区分开（这里本身就是在挑颜色，不需要再用主题色描边）
struct AccentColorPicker: View {
    @ObservedObject var model: WorkTimerModel
    @State private var customHex: String = ""
    @State private var customInvalid = false

    private var selectedPreset: AccentPreset? {
        AccentPreset.allCases.first { $0.hex.caseInsensitiveCompare(model.accentColorHex) == .orderedSame }
    }

    var body: some View {
        HStack(spacing: 10) {
            ForEach(AccentPreset.allCases) { preset in
                swatch(color: WorkTimerModel.color(fromHex: preset.hex) ?? .clear,
                       selected: selectedPreset == preset) {
                    model.accentColorHex = preset.hex
                }
                .help(preset.rawValue)
                .accessibilityLabel(preset.rawValue)
            }
            customField
        }
        .onAppear { syncCustomField() }
        .onChange(of: model.accentColorHex) { _ in syncCustomField() }
    }

    private func swatch(color: Color, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: 20, height: 20)
                .overlay(Circle().strokeBorder(Color.primary.opacity(0.15), lineWidth: 0.5))
                .overlay(Circle().strokeBorder(selected ? Color.primary.opacity(0.8) : .clear, lineWidth: 2)
                    .padding(-2.5))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .settingsHoverFeedback(cornerRadius: 12)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// 自定义十六进制输入：回车时校验，格式不对标红且不生效
    /// 当前颜色不是任何预设（即用户在用自定义色）时，描边高亮，和预设色块的选中态呼应
    private var customField: some View {
        let isCustomSelected = selectedPreset == nil
        return HStack(spacing: 6) {
            Text("#").font(.system(size: 12, design: .monospaced)).foregroundStyle(.secondary)
            TextField("自定义", text: $customHex)
                .textFieldStyle(.plain)
                .font(.system(size: 12, design: .monospaced))
                .frame(width: 64)
                .onSubmit(applyCustomHex)
                .onChange(of: customHex) { _ in customInvalid = false }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(customInvalid ? Color.red.opacity(0.6)
                              : (isCustomSelected ? Color.primary.opacity(0.8) : Color.clear),
                              lineWidth: customInvalid || isCustomSelected ? 1.5 : 1)
        )
        .accessibilityAddTraits(isCustomSelected ? .isSelected : [])
    }

    private func applyCustomHex() {
        guard WorkTimerModel.color(fromHex: customHex) != nil else {
            customInvalid = true
            return
        }
        var h = customHex.trimmingCharacters(in: .whitespacesAndNewlines)
        if h.hasPrefix("#") { h.removeFirst() }
        model.accentColorHex = h.uppercased()
        customInvalid = false
    }

    /// 当前颜色不是预设时，自定义框显示当前 hex；是预设时自定义框留空
    private func syncCustomField() {
        customHex = selectedPreset == nil ? model.accentColorHex : ""
    }
}

/// 倒计时样式选择：参考系统设置「墙纸」，每个样式一张预览缩略图 + 下方名称，选中态主题色描边
/// 3 列网格，遍历 CountdownStyle.allCases：以后新增样式只需在枚举里加一项、在 CountdownStylePreview 里画出预览
/// 只影响主卡片（CountdownCardView），不影响「今日工作」点阵面板
struct CountdownStylePicker: View {
    @ObservedObject var model: WorkTimerModel
    @Environment(\.themeAccent) private var accent

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
            ForEach(CountdownStyle.allCases) { style in
                option(style)
            }
        }
    }

    private func option(_ style: CountdownStyle) -> some View {
        let selected = model.countdownStyle == style
        return Button(action: { model.countdownStyle = style }) {
            VStack(spacing: 7) {
                CountdownStylePreview(style: style, light: model.background == .light)
                    .padding(3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(selected ? accent : Color.clear, lineWidth: 3)
                    )
                Text(style.rawValue)
                    .font(.system(size: 12, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? Color.primary : Color.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .settingsHoverFeedback(cornerRadius: 10)
        .accessibilityLabel("倒计时样式：\(style.rawValue)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// 倒计时样式预览：主卡片数字区的缩小版（固定显示 08:42:16），跟随深浅模式
/// 画法和 CountdownCardView 对应样式保持一致：翻页 = 半透明数字牌 + 中缝，灵动岛 = 圆体粗数字 + 冒号点
struct CountdownStylePreview: View {
    let style: CountdownStyle
    let light: Bool

    private let digits = ["08", "42", "16"]

    var body: some View {
        let palette = light ? CardPalette.light : CardPalette.dark
        let background: [Color] = light
            ? [Color(white: 0.97), Color(white: 0.88)]
            : [Color(red: 0.24, green: 0.23, blue: 0.24), Color(red: 0.12, green: 0.12, blue: 0.13)]

        return ZStack {
            LinearGradient(colors: background, startPoint: .topLeading, endPoint: .bottomTrailing)
            content(palette)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 78)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
        )
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func content(_ palette: CardPalette) -> some View {
        switch style {
        case .flip:
            HStack(spacing: 4) {
                ForEach(digits, id: \.self) { d in
                    ZStack {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(palette.tile)
                        Text(d)
                            .font(Font(NSFont(name: "DINCondensed-Bold", size: 26)
                                       ?? .monospacedDigitSystemFont(ofSize: 21, weight: .bold)))
                            .foregroundStyle(palette.digit)
                            .offset(y: 2)
                        // 翻页牌中缝
                        Rectangle()
                            .fill(light ? Color.white.opacity(0.9) : Color.black.opacity(0.45))
                            .frame(height: 1)
                    }
                    .frame(width: 30, height: 30)
                }
            }
        case .dynamicIsland:
            HStack(spacing: 0) {
                ForEach(Array(digits.enumerated()), id: \.offset) { i, d in
                    if i > 0 {
                        VStack(spacing: 6) {
                            Circle().frame(width: 3, height: 3)
                            Circle().frame(width: 3, height: 3)
                        }
                        .foregroundStyle(palette.digit.opacity(0.8))
                        .frame(width: 8)
                    }
                    // 两位数字必须在一行：30pt 宽放不下 23pt 圆体粗字，会被折成上下两行
                    Text(d)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(palette.digit)
                        .lineLimit(1)
                        .fixedSize()
                        .frame(width: 32)
                }
            }
        case .standbyClock:
            HStack(spacing: 0) {
                standbyDigits("08", groupIndex: 0)
                standbyColon.zIndex(10)
                standbyDigits("42", groupIndex: 1)
                standbyColon.zIndex(10)
                standbyDigits("16", groupIndex: 2)
            }
        }
    }

    /// 待机时钟缩略图：十位深蓝、个位浅蓝，靠负间距形成双色大字，和主卡片的 StandbyDigitGroup 保持同一视觉语言。
    private func standbyDigits(_ digits: String, groupIndex: Int) -> some View {
        let characters = Array(digits)
        let tens = characters.indices.contains(0) ? String(characters[0]) : "–"
        let ones = characters.indices.contains(1) ? String(characters[1]) : "–"
        return ZStack {
            HStack(spacing: -10) {
                Text(tens)
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color(red: 0.00, green: 0.33, blue: 0.73).opacity(0.86))
                    .scaleEffect(x: 1.08, y: 1.09)
                    .rotationEffect(.degrees(previewTilt(at: groupIndex * 2)))
                Text(ones)
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color(red: 0.34, green: 0.66, blue: 0.94).opacity(0.86))
                    .scaleEffect(x: 1.08, y: 1.09)
                    .rotationEffect(.degrees(previewTilt(at: groupIndex * 2 + 1)))
            }
        }
        .lineLimit(1)
        .fixedSize()
        .frame(width: 30)
    }

    private func previewTilt(at position: Int) -> Double {
        let tilts: [Double] = [4.2, -6.4, 1.3, -2.5, 5.1, -3.6]
        return tilts[position % tilts.count]
    }

    private var standbyColon: some View {
        VStack(spacing: 4) {
            Circle()
                .fill(LinearGradient(colors: [.white.opacity(0.96), Color(white: 0.62)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 6, height: 6)
            Circle()
                .fill(LinearGradient(colors: [.white.opacity(0.96), Color(white: 0.62)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 6, height: 6)
        }
        .frame(width: 12)
    }
}

// MARK: - 关于下班啦

/// 「关于下班啦」分区：直接显示在设置右侧内容区，不再弹窗
/// 参考系统「关于本机」：图标 + 名称居中，下面一张信息卡片，底部小字版权
struct AboutView: View {
    @Environment(\.settingsPalette) private var palette
    /// Info.plist 里的版本号（CFBundleShortVersionString / CFBundleVersion）
    private var version: String {
        let shortVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "版本 \(shortVersion) (\(build))"
    }
    private let repoURL = URL(string: "https://github.com/shamingxin/xiabanla")!

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                Image(nsImage: NSImage(named: "AppIcon") ?? NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 96, height: 96)

                VStack(spacing: 4) {
                    Text("下班啦")
                        .font(.system(size: 22, weight: .semibold))
                    Text("把时间留给生活。")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 24)
            .padding(.bottom, 28)

            VStack(spacing: 0) {
                aboutRow("版本", version)
                SettingsDivider()
                aboutRow("开发者", "沙沙")
                SettingsDivider()
                aboutRow("宝贵意见共创人", "PJ")
                SettingsDivider()
                HStack(spacing: 12) {
                    Text("项目地址").font(.system(size: 13))
                    Spacer(minLength: 8)
                    Link("GitHub", destination: repoURL)
                        .font(.system(size: 13))
                }
                .padding(.horizontal, SettingsMetrics.inset)
                .frame(minHeight: 40)
            }
            .background(RoundedRectangle(cornerRadius: SettingsMetrics.cardRadius, style: .continuous).fill(palette.card))

            VStack(spacing: 4) {
                Text("由沙沙制作")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Text("© 2026 沙沙. 保留所有权利。")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary.opacity(0.7))
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 20)
        }
    }

    private func aboutRow(_ label: String, _ value: String) -> some View {
        HStack(spacing: 12) {
            Text(label).font(.system(size: 13))
            Spacer(minLength: 8)
            Text(value).font(.system(size: 13)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, SettingsMetrics.inset)
        .frame(minHeight: 40)
    }
}
