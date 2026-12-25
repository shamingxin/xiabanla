import Foundation

struct HappinessJournal {
    let dates: [Date]
    let days: [HappinessScore.Day?]
    let summary: HappinessScore.WeeklySummary
    let card: HappinessCardCopy?
    let insight: String?

    static func monday(for workday: Date, calendar: Calendar = .current) -> Date {
        let day = calendar.startOfDay(for: workday)
        let offset = (calendar.component(.weekday, from: day) + 5) % 7
        return calendar.date(byAdding: .day, value: -offset, to: day)!
    }

    static func key(for day: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        if seconds > 0 && seconds < 60 { return "不足 1 分钟" }
        let minutes = Int(max(seconds, 0) / 60)
        if minutes < 60 { return "\(minutes) 分钟" }
        let hours = "\(minutes / 60) 小时"
        return minutes % 60 == 0 ? hours : "\(hours) \(minutes % 60) 分钟"
    }

    init(workday: Date, today: Date, sessions: [HappinessScore.Session], calendar: Calendar = .current) {
        let start = Self.monday(for: workday, calendar: calendar)
        dates = (0..<7).map { calendar.date(byAdding: .day, value: $0, to: start)! }
        let byKey = Dictionary(sessions.map { ($0.workday, $0) }, uniquingKeysWith: { first, _ in first })
        let current = dates.map { day in
            day <= today ? byKey[Self.key(for: day, calendar: calendar)] : nil
        }
        summary = HappinessScore.weeklySummary(sessions: current.compactMap { $0 })
        let scored = Dictionary(uniqueKeysWithValues: summary.days.map { ($0.id, $0) })
        days = current.map { $0.flatMap { scored[$0.workday] } }
        insight = Self.observation(days)
        card = Self.personality(summary, week: calendar.component(.weekOfYear, from: start))
    }

    private static func observation(_ days: [HappinessScore.Day?]) -> String? {
        let overtime = days.compactMap { $0?.overtimeSeconds }
        guard let peak = overtime.max(), let least = overtime.min() else { return nil }
        let labels = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
        if overtime.count == 1, let index = days.firstIndex(where: { $0 != nil }) {
            let status = peak == 0 ? "准时下班" : "加时 \(duration(peak))"
            return "\(labels[index])\(status)，目前共记录 1 天。"
        }
        var streak = 0
        var longest = 0
        var start = 0
        for (index, day) in days.enumerated() {
            streak = day?.overtimeSeconds == 0 ? streak + 1 : 0
            if streak >= longest && streak >= 2 {
                longest = streak
                start = index - streak + 1
            }
        }
        let onTime = longest >= 2 ? "\(labels[start])起连续 \(longest) 天准时下班" : ""
        if peak == 0 {
            if longest == overtime.count { return onTime + "。" }
            let fact = "有记录的 \(overtime.count) 天都准时下班了"
            return onTime.isEmpty ? fact + "。" : fact + "，其中" + onTime + "。"
        }
        // 三天起才概括趋势，少量并列记录则直接指明具体星期。
        if overtime.count >= 3 && least > 0 && peak - least <= min(600, peak * 0.2) {
            let mean = overtime.reduce(0, +) / Double(overtime.count)
            return "有记录的 \(overtime.count) 天，平均每天加时 \(duration(mean))。"
        }
        let names = zip(labels, days).compactMap { name, day in day?.overtimeSeconds == peak ? name : nil }
        let fact = "\(names.joined(separator: "、"))加时最多，\(names.count > 1 ? "各" : "共") \(duration(peak))"
        return onTime.isEmpty ? fact + "。" : fact + "。" + onTime + "。"
    }

    private static func personality(_ summary: HappinessScore.WeeklySummary, week: Int) -> HappinessCardCopy? {
        guard let score = summary.score else { return nil }
        let deck = PlayfulCopy.cards(for: score).items
        let peak = summary.days.map(\.overtimeSeconds).max() ?? 0
        // 同样的周均分可能来自某一晚的长加时。这时选本档中描述整周的文案。
        let concentrated = (80..<100).contains(score) && peak >= 3600 && peak * 2 >= summary.overtimeSeconds
        let weeklyTitles = ["好球重播", "还算有盼头", "橘子汽水"]
        let candidates = deck.filter { weeklyTitles.contains($0.title) == concentrated }
        let pool = candidates.isEmpty ? deck : candidates
        let index = summary.days.reduce(week) { index, day in
            (index * 31 + day.score) % pool.count
        }
        return pool[index]
    }
}
