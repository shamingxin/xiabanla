import SwiftUI

/// 从设置页传入工作日与计时状态。每秒的倒计时刷新不触发数据库查询。
struct HappinessIndexView: View {
    let activity: ActivityStore
    let today: Date
    let startedAt: Date?
    let isResting: Bool
    let showScreenTime: (Date?) -> Void

    @Environment(\.settingsPalette) private var palette
    @State private var pinnedDay: Date?
    @State private var journal: HappinessJournal?
    @State private var inProgress = false
    @State private var collection: CollectionSnapshot?
    @State private var previous: HappinessJournal?

    private struct CollectionSnapshot: Identifiable {
        let id = UUID()
        let weeks: [HappinessJournal]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: SettingsMetrics.sectionSpacing) {
            if let journal {
                weekPicker(journal)
                HappinessWeekView(journal: journal, today: today, inProgress: inProgress,
                                  current: pinnedDay == nil) {
                    showScreenTime(pinnedDay)
                }
                if journal.card == nil, let previous, let card = previous.card, let score = previous.summary.score {
                    Button { select(previous.dates[0]) } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "rectangle.stack")
                            Text("回看\(pinnedDay == nil ? "上" : "前一")周")
                            Spacer()
                            Text("\(card.title) · \(score) 分").foregroundStyle(.secondary)
                            Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        }
                        .font(.system(size: 13, weight: .medium))
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 16).fill(palette.card))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .settingsHoverFeedback(cornerRadius: 16)
                }
            }
        }
        .onAppear(perform: refresh)
        .onChange(of: today) { _ in refresh() }
        .onChange(of: startedAt) { _ in refresh() }
        .onChange(of: isResting) { _ in refresh() }
    }

    private func weekPicker(_ journal: HappinessJournal) -> some View {
        HStack(spacing: 4) {
            arrow(-1)
            Text(journal.dateRange)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .monospacedDigit()
            arrow(1)
            if pinnedDay != nil {
                Button("本周") { select(nil) }
                    .buttonStyle(GlassActionButtonStyle())
                    .settingsHoverFeedback(cornerRadius: 14)
            }
            Spacer(minLength: 2)
            Button {
                collection = CollectionSnapshot(weeks: recentWeeks())
            } label: {
                Label("人格图鉴", systemImage: "rectangle.stack")
            }
            .buttonStyle(GlassActionButtonStyle())
            .settingsHoverFeedback(cornerRadius: 14)
            .popover(item: $collection, arrowEdge: .bottom) { snapshot in
                HappinessCollection(weeks: snapshot.weeks, selected: journal.dates[0]) { week in
                    collection = nil
                    select(week)
                }
            }
        }
    }

    private func arrow(_ direction: Int) -> some View {
        Button {
            select(Calendar.current.date(byAdding: .day, value: direction * 7, to: pinnedDay ?? today))
        } label: {
            Image(systemName: direction < 0 ? "chevron.left" : "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .frame(width: 26, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .settingsHoverFeedback()
        .disabled(direction > 0 && pinnedDay == nil)
        .accessibilityLabel(direction < 0 ? "上一周" : "下一周")
    }

    private func select(_ date: Date?) {
        // 图鉴以周一索引。保留与今天相同的星期，以便在岗页向前翻周后恢复跟随今天。
        let monday = HappinessJournal.monday(for: today)
        if let date, date < monday {
            let start = HappinessJournal.monday(for: date)
            let days = Calendar.current.dateComponents([.day], from: monday, to: today).day ?? 0
            pinnedDay = Calendar.current.date(byAdding: .day, value: days, to: start)
        } else {
            pinnedDay = nil
        }
        refresh()
    }

    private func refresh() {
        if let pinnedDay, pinnedDay >= HappinessJournal.monday(for: today) { self.pinnedDay = nil }
        let day = pinnedDay ?? today
        let start = HappinessJournal.monday(for: day)
        let calendar = Calendar.current
        let first = calendar.date(byAdding: .day, value: -7, to: start)!
        let last = min(today, calendar.date(byAdding: .day, value: 6, to: start)!)
        let sessions = activity.completedOfficeSessions(from: HappinessJournal.key(for: first),
                                                        through: HappinessJournal.key(for: last))
        journal = HappinessJournal(workday: day, today: today, sessions: sessions)
        inProgress = activity.hasOpenOfficePresenceSegment(workday: HappinessJournal.key(for: today))
        previous = journal?.card == nil ? HappinessJournal(workday: first, today: today, sessions: sessions) : nil
        if collection != nil { collection = CollectionSnapshot(weeks: recentWeeks()) }
    }

    /// 只在打开图鉴时读取近十二周。早于此范围的周仍可以逐周翻看。
    private func recentWeeks() -> [HappinessJournal] {
        let calendar = Calendar.current
        let start = HappinessJournal.monday(for: today)
        let first = calendar.date(byAdding: .day, value: -11 * 7, to: start)!
        let sessions = activity.completedOfficeSessions(from: HappinessJournal.key(for: first),
                                                        through: HappinessJournal.key(for: today))
        return (0..<12).compactMap { offset in
            let day = calendar.date(byAdding: .day, value: -7 * offset, to: today)!
            let week = HappinessJournal(workday: day, today: today, sessions: sessions)
            return week.card == nil ? nil : week
        }
    }
}

private extension HappinessJournal {
    var dateRange: String {
        let calendar = Calendar.current
        func label(_ date: Date) -> String {
            "\(calendar.component(.month, from: date)) 月 \(calendar.component(.day, from: date)) 日"
        }
        let year = calendar.component(.year, from: dates[0])
        let prefix = year == calendar.component(.year, from: Date()) ? "" : "\(year) 年 "
        return "\(prefix)\(label(dates[0])) – \(label(dates[6]))"
    }
}

private struct HappinessCollection: View {
    let weeks: [HappinessJournal]
    let selected: Date
    let select: (Date) -> Void
    @Environment(\.themeAccent) private var accent
    @Environment(\.settingsPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("人格图鉴").font(.headline)
                Spacer()
                Text("近 12 周 · \(weeks.count) 张").foregroundStyle(.secondary)
            }
            .padding(.horizontal, 6)
            if weeks.isEmpty {
                Text("等一个工作日结束并记录完成后，再来看看。")
                    .foregroundStyle(.secondary).padding(6)
            } else {
                let listHeight = CGFloat(weeks.count * 54 - 4)
                let maxHeight: CGFloat = 313
                let scrolls = listHeight > maxHeight
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(weeks, id: \.dates) { week in
                            let active = week.dates[0] == selected
                            if let card = week.card, let score = week.summary.score {
                                Button { select(week.dates[0]) } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: HappinessSky.emblem(for: score))
                                            .font(.system(size: 16))
                                            .frame(width: 28, height: 28)
                                            .background(Circle().fill(.primary.opacity(0.07)))
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(card.title).font(.system(size: 13, weight: .semibold))
                                            Text(week.dateRange).font(.system(size: 11)).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Text("\(score) 分").font(.system(size: 13, weight: .medium, design: .rounded))
                                    }
                                    .padding(.horizontal, 10)
                                    .frame(height: 50)
                                    .background(RoundedRectangle(cornerRadius: 11)
                                        .fill(active ? accent.opacity(0.16) : palette.card))
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .settingsHoverFeedback(cornerRadius: 11)
                                .accessibilityAddTraits(active ? .isSelected : [])
                            }
                        }
                    }
                    // 滚动条展开时也留在卡片外，短列表仍保留原宽。
                    .padding(.trailing, scrolls ? 18 : 0)
                }
                .frame(height: min(listHeight, maxHeight))
                .padding(.trailing, scrolls ? -12 : 0)
            }
        }
        .font(.system(size: 12))
        .padding(14)
        .frame(width: 312)
        .background(palette.window.opacity(palette.windowTintOpacity))
    }
}

/// 展示层只消费已读取的快照。点选一天不会改变封面和整周统计。
private struct HappinessWeekView: View {
    let journal: HappinessJournal
    let today: Date
    let inProgress: Bool
    let current: Bool
    let showScreenTime: () -> Void
    @State private var selection: Int?
    @Environment(\.settingsPalette) private var palette
    @Environment(\.themeAccent) private var accent

    private var summary: HappinessScore.WeeklySummary { journal.summary }
    private var selected: Int? {
        guard let selection, journal.days[selection] != nil else { return nil }
        return selection
    }

    var body: some View {
        VStack(alignment: .leading, spacing: SettingsMetrics.sectionSpacing) {
            HappinessSky(score: summary.score, title: journal.card?.title, current: current)
            trajectory
            if let card = journal.card {
                findings(card)
            } else {
                Text(current ? "等一个工作日结束并记录完成后，再来看看。" : "这一周还没有可测量的幸福记录。")
                    .font(.system(size: 13)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
            }
        }
        .onChange(of: journal.dates) { _ in selection = nil }
    }

    private var trajectory: some View {
        SettingsCard {
            VStack(spacing: 10) {
                HStack {
                    Text("一周轨迹").font(.system(size: 13, weight: .semibold))
                    Spacer()
                    if summary.score == nil { recordsButton }
                }
                .padding(.horizontal, 6)
                HStack(spacing: 4) {
                    ForEach(0..<7, id: \.self) { index in
                        dayButton(index)
                    }
                }
                if let selected, let day = journal.days[selected] {
                    Rectangle().fill(palette.separator).frame(height: 1)
                    HStack(spacing: 0) {
                        detail("在岗", day.session.presenceSeconds)
                        detail("计划", day.session.plannedSeconds)
                        detail("加时", day.overtimeSeconds)
                    }
                    .padding(.horizontal, 6)
                }
            }
            .padding(.horizontal, 10).padding(.vertical, 14)
        }
    }

    private func detail(_ label: String, _ seconds: TimeInterval) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 11)).foregroundStyle(.secondary)
            Text(HappinessJournal.duration(seconds)).font(.system(size: 13, weight: .medium, design: .rounded))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func dayButton(_ index: Int) -> some View {
        let day = journal.days[index]
        let date = journal.dates[index]
        let weekday = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"][index]
        let running = date == today && inProgress
        let active = selected == index
        let emptyLabel = running ? "进行中" : (date <= today ? "未记录" : "—")
        let status = day.map { $0.overtimeSeconds == 0 ? "准时下班" : "加时 \(HappinessJournal.duration($0.overtimeSeconds))" }
        let hint = "\(weekday) · \(status ?? emptyLabel)"
        let content = VStack(spacing: 6) {
            Text(weekday).font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
            if let day {
                DaySymbol(onTime: day.overtimeSeconds == 0)
                Text("\(day.score)").font(.system(size: 13, weight: .semibold, design: .rounded))
            } else {
                Image(systemName: running ? "clock" : "star")
                    .font(.system(size: 19, weight: .regular))
                    .frame(width: 24, height: 24)
                    .foregroundStyle(running ? Color.primary : Color.secondary.opacity(0.5))
                Text(emptyLabel)
                    .font(.system(size: 10)).frame(height: 16).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 78)
        .background(RoundedRectangle(cornerRadius: 11).fill(active ? accent.opacity(0.17) : .clear))
        .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(active ? accent.opacity(0.55) : .clear))
        .contentShape(Rectangle())
        return Group {
            if let day {
                Button { selection = active ? nil : index } label: { content }
                    .buttonStyle(.plain)
                    .settingsHoverFeedback(cornerRadius: 11)
                    .help(hint)
                    .accessibilityLabel("\(weekday)，\(day.score) 分，\(status ?? "")")
                    .accessibilityAddTraits(active ? .isSelected : [])
            } else {
                content.accessibilityElement(children: .ignore).accessibilityLabel(hint)
            }
        }
    }

    private var recordsButton: some View {
        Button(action: showScreenTime) {
            HStack(spacing: 3) {
                Text("查看在岗记录")
                Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 5).frame(height: 23).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .settingsHoverFeedback(cornerRadius: 7)
    }

    private func findings(_ card: HappinessCardCopy) -> some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(current ? "本周发现" : "当周发现", systemImage: "sparkle.magnifyingglass")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    recordsButton
                }
                if let insight = journal.insight { Text(insight).lineSpacing(2) }
                Rectangle().fill(palette.separator).frame(height: 1).padding(.vertical, 5)
                Label("小猫来信", systemImage: "envelope.open")
                    .font(.system(size: 13, weight: .semibold))
                Text(card.comment).lineSpacing(3)
            }
            .font(.system(size: 13))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16).padding(.top, 11).padding(.bottom, 15)
        }
    }
}

private struct DaySymbol: View {
    let onTime: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Group {
            if onTime {
                SketchStar(tilt: -0.05)
                    .fill(LinearGradient(colors: [Color(red: 1, green: 0.89, blue: 0.46), .orange],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay(SketchStar(tilt: -0.05).stroke(.orange.opacity(0.68), lineWidth: 1))
            } else {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(scheme == .dark ? Color(red: 0.75, green: 0.75, blue: 1) : .indigo)
            }
        }.frame(width: 24, height: 24)
    }
}

private struct SketchStar: Shape {
    let tilt: CGFloat

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerRadius = min(rect.width, rect.height) * 0.46
        let innerRadius = outerRadius * 0.44
        let wobble: [CGFloat] = [1.0, 0.96, 1.06, 0.91, 0.98, 1.04, 0.94, 1.02, 0.92, 1.0]
        var path = Path()

        for point in 0..<10 {
            let radius = (point.isMultiple(of: 2) ? outerRadius : innerRadius) * wobble[point]
            let angle = -.pi / 2 + CGFloat(point) * .pi / 5 + tilt * (point.isMultiple(of: 2) ? 1 : 0.45)
            let location = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            point == 0 ? path.move(to: location) : path.addLine(to: location)
        }
        path.closeSubpath()
        return path
    }
}
