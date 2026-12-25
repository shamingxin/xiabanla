import Foundation

var failures = 0

func check(_ name: String, _ condition: @autoclosure () -> Bool) {
    let passed = condition()
    print((passed ? "✅" : "❌") + " " + name)
    if !passed { failures += 1 }
}

var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
let monday = calendar.date(from: DateComponents(year: 2024, month: 12, day: 30))!
func date(_ offset: Int) -> Date {
    calendar.date(byAdding: .day, value: offset, to: monday)!
}
func session(_ offset: Int, _ minutes: Int) -> HappinessScore.Session {
    .init(workday: HappinessJournal.key(for: date(offset), calendar: calendar),
          plannedSeconds: 28800, presenceSeconds: 28800 + Double(minutes * 60))
}
func journal(_ sessions: [HappinessScore.Session], through last: Int = 4) -> HappinessJournal {
    HappinessJournal(workday: date(2), today: date(last), sessions: sessions, calendar: calendar)
}
let spike = [0, 0, 180, 0, 0].enumerated().map { session($0.offset, $0.element) }
let burst = journal(spike)
let even = journal((0..<5).map { session($0, 36) })
check("跨年仍从周一排到周日", burst.dates == (0..<7).map(date))
check("不同加时分布都为 82 分", burst.summary.score == 82 && even.summary.score == 82)
check("文案反映不同分布", burst.card?.title != even.card?.title && burst.insight != even.insight)
check("指出加时最多的星期三", burst.insight?.contains("周三") == true && burst.insight?.contains("3 小时") == true)
check("相同数据称号稳定", journal(Array(spike.reversed())).card?.title == burst.card?.title)
let partial = journal([session(0, 20), session(2, 30), session(4, 90), session(-7, 35), session(-6, 90)], through: 2)
check("缺失、未封存和未来工作日留空", partial.days.map { $0?.score } == [90, nil, 85, nil, nil, nil, nil])
let currentOnly = journal([session(0, 20), session(2, 30)], through: 2)
check("其他周的记录不影响当周发现", partial.insight == currentOnly.insight)
check("其他周的记录不影响当周称号", partial.card?.title == currentOnly.card?.title)
check("空周不生成称号或发现", journal([]).card == nil && journal([]).insight == nil)
let tie = journal([session(1, 50), session(3, 50)])
check("最多加时并列时标明两个星期", tie.insight?.contains("周二") == true && tie.insight?.contains("周四") == true)
check("分钟和小时格式", HappinessJournal.duration(0) == "0 分钟" && HappinessJournal.duration(4500) == "1 小时 15 分钟")
check("最长连续准时按实际相邻日期统计", burst.insight?.contains("连续 2 天准时") == true)
let gaps = journal([session(0, 0), session(2, 0), session(4, 60)])
check("缺失日中断连续准时", gaps.insight?.contains("连续") == false)
let steady = journal([29, 30, 33].enumerated().map { session($0.offset, $0.element) })
check("多天相近的加时按平均描述", steady.insight?.contains("平均") == true)
check("正数不足一分钟单独显示", HappinessJournal.duration(5) == "不足 1 分钟")
check("保留当天在岗、计划与加时明细", burst.days[2]?.session.presenceSeconds == 11 * 3600 &&
      burst.days[2]?.session.plannedSeconds == 8 * 3600 && burst.days[2]?.overtimeSeconds == 3 * 3600)
print(failures == 0 ? "全部通过" : "失败 \(failures) 项")
exit(failures == 0 ? 0 : 1)
