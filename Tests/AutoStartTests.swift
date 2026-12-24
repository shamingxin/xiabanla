// 自动计时与卡片场景判定测试：./Tests/run.sh
// 用指定日期检查自动计时、每日检查机会 AutoStartGate 和 CardScene 的阶段边界。
// 真实锁屏/解锁通知时序仍需真机验收
import Foundation

var fails = 0
let cal = Calendar.current
func d(_ y: Int, _ m: Int, _ day: Int, _ h: Int, _ mi: Int) -> Date {
    cal.date(from: DateComponents(year: y, month: m, day: day, hour: h, minute: mi))!
}
func check(_ name: String, _ got: Bool, _ want: Bool) {
    print((got == want ? "✅" : "❌") + " " + name)
    if got != want { fails += 1 }
}
func auto(_ at: Date, enabled: Bool = true, mode: WorkMode = .flexible, arrived: Bool = false,
          days: Set<Int> = WorkTimerModel.defaultAutoStartWeekdays) -> Bool {
    WorkTimerModel.shouldAutoStart(at: at, enabled: enabled, mode: mode, hasArrived: arrived,
                                   weekdays: days, startText: "10:00", latestText: "12:00")
}

for (saved, expected) in [(nil, "007AFF"), ("0057ff", "007AFF"), ("FED501", "FED501"), ("ABCDEF", "ABCDEF")] as [(String?, String)] {
    let suite = "xiabanla.accent.tests." + UUID().uuidString
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    defaults.set(saved, forKey: "accentColorHex")
    check("载入主题色 \(saved ?? "默认")", WorkTimerModel.restoreAccentHex(defaults: defaults) == expected, true)
    defaults.set("0057FF", forKey: "accentColorHex")
    check("迁移后可自定义旧蓝色", WorkTimerModel.restoreAccentHex(defaults: defaults) == "0057FF", true)
}

print("— 倒计时样式 —")
check("待机时钟样式可选", CountdownStyle.allCases.contains(.standbyClock), true)
check("待机时钟持久化值", CountdownStyle.standbyClock.rawValue == "待机时钟", true)

// 2026-11-13 周五，11-14 周六，11-12 周四；上班区间 10:00–12:00
print("— 判定条件 —")
check("周五 09:50 → 开始", auto(d(2026,11,13,9,50)), true)
check("周五 10:25 → 开始", auto(d(2026,11,13,10,25)), true)
check("05:00 窗口起点 → 开始", auto(d(2026,11,13,5,0)), true)
check("04:59 仍属前一工作日 → 不开始", auto(d(2026,11,13,4,59)), false)
check("12:00 窗口终点 → 开始", auto(d(2026,11,13,12,0)), true)
check("08:30 已在 05:00 窗口内 → 开始", auto(d(2026,11,13,8,30)), true)
check("12:10 太晚 → 不开始", auto(d(2026,11,13,12,10)), false)
check("周四加班到周五 01:00 → 不开始", auto(d(2026,11,13,1,0)), false)
check("周六未勾选 → 不开始", auto(d(2026,11,14,10,0)), false)
check("周六已勾选 → 开始", auto(d(2026,11,14,10,0), days: [7]), true)
check("开关关闭 → 不开始", auto(d(2026,11,13,10,0), enabled: false), false)
check("固定模式 → 不开始", auto(d(2026,11,13,10,0), mode: .fixed), false)
check("今天已到岗 → 不改写", auto(d(2026,11,13,10,0), arrived: true), false)

print("— 炼狱自动触发 —")
let endOfShift = d(2026,11,13,19,0)
let ninePM = d(2026,11,13,21,0)
func inferno(_ at: Date, end: Date? = endOfShift, active: Bool = true) -> Bool {
    WorkTimerModel.shouldShowInferno(at: at, plannedEnd: end, active: active)
}
check("只保留弹性和固定工时规则", WorkMode.allCases == [.flexible, .fixed], true)
check("20:59:59 尚未出现小恶魔", inferno(ninePM.addingTimeInterval(-1)), false)
check("21:00 自动触发", inferno(ninePM), true)
check("夜间未到岗且没有下班时间", inferno(ninePM, end: nil), false)
check("夜间还没到计划下班时间", inferno(ninePM, end: d(2026,11,13,21,30)), false)
check("晚于九点下班时自动触发", inferno(d(2026,11,13,21,30), end: d(2026,11,13,21,30)), true)
check("锁屏、熄屏或休息不触发", inferno(ninePM, active: false), false)
check("23:00 不退出", inferno(d(2026,11,13,23,0)), true)
check("零点继续", inferno(d(2026,11,14,0,0)), true)
check("凌晨 04:59 继续", inferno(d(2026,11,14,4,59)), true)
check("凌晨 05:00 自动恢复", inferno(d(2026,11,14,5,0)), false)
check("九点使用晚间文案", InfernoShift.at(ninePM) == .late, true)
check("22 点使用地狱深处文案", InfernoShift.at(d(2026,11,13,22,59)) == .depths, true)
check("十一点换台词", InfernoShift.at(d(2026,11,13,23,0)) == .overtime, true)
func scene(_ h: Int, _ m: Int = 0, _ sec: Int = 0, active: Bool = true) -> CardScene {
    let time = d(2026,11,h < 5 ? 14 : 13,h,m).addingTimeInterval(Double(sec))
    return CardScene.at(time, start: d(2026,11,13,10,0), end: endOfShift, active: active)
}
check("到岗前不显示阶段", scene(8).phase == .idle, true)
check("正常上班只显示火苗", scene(17,59,59).phase == .day, true)
check("18 点日落", scene(18).phase == .sunset, true)
check("20 点岩浆，暂未出现小恶魔", scene(20).phase == .lava && !scene(20).imp, true)
check("21 点小恶魔", scene(21).phase == .lava && scene(21).imp, true)
check("22 点深处", scene(22).phase == .depths, true)
check("倒数只出现在 23 点前五秒", scene(22,59,54).beat == nil &&
      (1...5).allSatisfy { scene(22,59,60 - $0).beat == .countdown($0) }, true)
check("恭喜下班持续两秒", scene(23).beat == .celebrate && scene(23,0,1).beat == .celebrate, true)
check("庆祝期间保留菜单栏加时，隐藏常规小恶魔交互", (0...1).allSatisfy {
    let card = scene(23,0,$0)
    return card.imp && !card.showsImp
}, true)
check("第二秒错屏并恢复小恶魔交互", scene(23,0,2).beat == .glitch && scene(23,0,2).showsImp, true)
check("第四秒加载", scene(23,0,4).beat == .loading, true)
check("第六秒揭晓", scene(23,0,6).beat == .reveal, true)
check("第九秒恢复无尽炼狱短评", scene(23,0,9).beat == nil && scene(23,0,9).phase == .endless, true)
check("23 点休息不演出", scene(23,active:false) == CardScene(), true)
check("未到下班时间不假下班", CardScene.at(d(2026,11,13,23,0), start: ninePM,
      end: d(2026,11,13,23,30), active: true).beat == nil, true)
check("零点幽灵，五点收场", scene(0).phase == .spirit && scene(4,59).phase == .spirit && scene(5).phase == .idle, true)
var linesSeen = Set<String>()
for slot in 0..<16 {
    let time = ninePM.addingTimeInterval(Double(slot) * 1800)
    let base = WorkTimerModel.workdayBase(for: time)
    let caption = InfernoShift.caption(at: time, workday: base)
    precondition(linesSeen.insert(caption).inserted)
    precondition(InfernoShift.caption(at: time.addingTimeInterval(1799), workday: base) == caption)
}
check("整晚 16 个半小时时段无重复", linesSeen.count == 16, true)
check("零点换台词", InfernoShift.at(d(2026,11,14,0,0)) == .midnight, true)

print("— 炼狱模式预览 —")
var demo = InfernoPlayback()
check("默认可直接点小恶魔", demo.stage == .imp && demo.stage.readout(elapsed: 0).scene.showsImp, true)
let samples = InfernoPreviewStage.allCases.map { $0.readout(elapsed: 0) }
check("预览包含六个阶段、角色和整点演出", samples.map { $0.scene.phase } ==
      [.day, .sunset, .lava, .lava, .depths, .depths, .endless, .spirit], true)
check("预览在 21 点才出现小恶魔", samples.map { $0.scene.showsImp } ==
      [false, false, false, true, true, true, true, true], true)
check("模拟白班 10 到 19 点，跨午夜正常累计", samples.first?.seconds == 18000 &&
      samples.first?.isOffWork == false && samples.last?.seconds == 18000 &&
      samples.last?.isOffWork == true, true)
let show = (0...14).map { InfernoPreviewStage.falseFinish.readout(elapsed: $0) }
let beats: [CardScene.Beat?] = [.countdown(5), .countdown(4), .countdown(3), .countdown(2), .countdown(1),
                                .celebrate, .celebrate, .glitch, .glitch, .loading, .loading, .reveal, .reveal, .reveal, nil]
check("预览从五秒倒数演到隐藏关卡，绿卡两秒", show.map { $0.scene.beat } == beats, true)
check("彩蛋保留连续加时与进度", show.map { $0.seconds } == Array(14395...14409) &&
      show[5].progress > 1 && show[6].progress > show[5].progress, true)
demo.toggleTour()
var tour = [demo.stage]
var tourBeats: [CardScene.Beat?] = []
for _ in 0..<58 {
    if demo.stage == .falseFinish { tourBeats.append(demo.stage.readout(elapsed: demo.elapsed).scene.beat) }
    demo.tick()
    if tour.last != demo.stage { tour.append(demo.stage) }
}
check("连播遍历所有场景后停在午夜", tour == InfernoPreviewStage.allCases && !demo.continuous, true)
check("连播完整保留彩蛋", tourBeats == beats + [nil], true)
demo.toggleTour()
demo.tick()
demo.select(.falseFinish)
demo.tick()
demo.select(.falseFinish)
check("手选和重播中断连播并从第一秒开始", !demo.continuous && demo.elapsed == 0 && demo.stage == .falseFinish, true)
demo.toggleTour()
demo.tick()
demo.toggleTour()
check("停止连播保留当前画面", demo.stage == .day && !demo.continuous && demo.elapsed == 1, true)

print("— 启动是否算开机登录 —")
let login = d(2026,11,13,9,48)
check("登录时打开 + 登录后 1 分钟启动 → 算", WorkTimerModel.launchCountsAsLogin(
    launchAtLogin: true, loginTime: login, now: d(2026,11,13,9,49)), true)
check("未开登录时打开，手动启动 → 不算", WorkTimerModel.launchCountsAsLogin(
    launchAtLogin: false, loginTime: login, now: d(2026,11,13,9,49)), false)
check("登录 2 小时后才手动打开 → 不算", WorkTimerModel.launchCountsAsLogin(
    launchAtLogin: true, loginTime: login, now: d(2026,11,13,11,48)), false)
check("读不到登录时间 → 不算", WorkTimerModel.launchCountsAsLogin(
    launchAtLogin: true, loginTime: nil, now: d(2026,11,13,9,49)), false)

print("— 默认开机自动倒计时迁移 —")
let migrationSuite = "xiabanla.migration.tests.\(UUID().uuidString)"
let migrationDefaults = UserDefaults(suiteName: migrationSuite)!
defer { migrationDefaults.removePersistentDomain(forName: migrationSuite) }
var registrations: [Bool] = []
check("首次启动迁移会执行", WorkTimerModel.applyAutomaticStartupDefaultMigration(
    defaults: migrationDefaults,
    registerLoginItem: { registrations.append($0) }), true)
check("首次启动默认登录时打开", migrationDefaults.bool(forKey: "launchAtLogin"), true)
check("首次启动默认自动计时", migrationDefaults.bool(forKey: "autoStartEnabled"), true)
check("首次启动默认周一至周五", Set(migrationDefaults.array(forKey: "autoStartWeekdays") as? [Int] ?? [])
    == WorkTimerModel.defaultAutoStartWeekdays, true)
check("首次迁移注册登录项", registrations == [true], true)

migrationDefaults.set(false, forKey: "launchAtLogin")
migrationDefaults.set(false, forKey: "autoStartEnabled")
check("已迁移后不覆盖用户关闭选择", WorkTimerModel.applyAutomaticStartupDefaultMigration(
    defaults: migrationDefaults,
    registerLoginItem: { registrations.append($0) }), false)
check("已迁移后登录时打开仍关闭", migrationDefaults.bool(forKey: "launchAtLogin"), false)
check("已迁移后自动计时仍关闭", migrationDefaults.bool(forKey: "autoStartEnabled"), false)
check("已迁移后不重复注册", registrations == [true], true)

print("— 到工位缓冲 —")
func arrival(_ at: Date, on: Bool, _ minutes: Int = 5) -> Date {
    WorkTimerModel.autoStartArrival(at: at, bufferEnabled: on, bufferMinutes: minutes)
}
/// 和 WorkTimerModel.effectiveStart 相同的弹性钳制，用来核对下班时间
func offWork(_ arrival: Date, day: Int) -> Date {
    let s = d(2026,11,day,10,0), l = d(2026,11,day,12,0)
    return min(max(arrival, s), l).addingTimeInterval(9 * 3600)
}
func checkTime(_ name: String, _ got: Date, _ want: Date) {
    print((got == want ? "✅" : "❌") + " " + name)
    if got != want { fails += 1 }
}
checkTime("缓冲关闭：10:25 记录 10:25", arrival(d(2026,11,13,10,25), on: false), d(2026,11,13,10,25))
checkTime("缓冲 5 分钟：10:25 记录 10:20", arrival(d(2026,11,13,10,25), on: true), d(2026,11,13,10,20))
checkTime("缓冲 5 分钟：10:25 下班 19:20", offWork(arrival(d(2026,11,13,10,25), on: true), day: 13), d(2026,11,13,19,20))
checkTime("缓冲 5 分钟：09:50 记录 09:45", arrival(d(2026,11,13,9,50), on: true), d(2026,11,13,9,45))
checkTime("缓冲 5 分钟：09:50 下班仍 19:00", offWork(arrival(d(2026,11,13,9,50), on: true), day: 13), d(2026,11,13,19,0))
checkTime("缓冲 5 分钟：11:58 下班 20:53", offWork(arrival(d(2026,11,13,11,58), on: true), day: 13), d(2026,11,13,20,53))
checkTime("缓冲 15 分钟：10:25 记录 10:10", arrival(d(2026,11,13,10,25), on: true, 15), d(2026,11,13,10,10))
checkTime("回拨不越过凌晨 5 点分界", arrival(d(2026,11,13,5,5), on: true, 15), d(2026,11,13,5,0))
check("可选值为 1/3/5/10/15，默认 5", WorkTimerModel.commuteBufferOptions == [1,3,5,10,15]
      && WorkTimerModel.defaultCommuteBufferMinutes == 5, true)
// 缓冲不参与判定：shouldAutoStart 没有缓冲参数，08:30 / 12:10 仍不开始（见上方判定条件用例）

print("— 每个工作日只检查一次 —")
let suite = "xiabanla.tests.\(UUID().uuidString)"
let store = UserDefaults(suiteName: suite)!
defer { store.removePersistentDomain(forName: suite) }
let fri = WorkTimerModel.workdayKey(for: d(2026,11,13,10,0))
let sat = WorkTimerModel.workdayKey(for: d(2026,11,14,10,0))

var gate = AutoStartGate(defaults: store)
check("只亮锁屏（没有解锁证据）→ 不消耗检查机会", gate.takeCheck(workday: fri, active: true), false)
check("只亮锁屏后今天仍未检查", gate.hasChecked(workday: fri), false)
gate.confirmUnlock()
check("第一次有效解锁（离开仅几分钟也算）→ 检查", gate.takeCheck(workday: fri, active: true), true)
gate.confirmUnlock()
check("当天再次锁屏再解锁 → 不再检查（太早/太晚也不补触发）", gate.takeCheck(workday: fri, active: true), false)
gate = AutoStartGate(defaults: store)
gate.confirmUnlock()
check("重启 App 后同一天 → 检查机会不恢复", gate.takeCheck(workday: fri, active: true), false)
check("新工作日 → 检查机会重置", gate.takeCheck(workday: sat, active: true), false)
gate.confirmUnlock()
check("新工作日有效解锁 → 检查", gate.takeCheck(workday: sat, active: true), true)
let sun = WorkTimerModel.workdayKey(for: d(2026,11,15,10,0))
gate.confirmUnlock()
check("自动计时关闭时解锁 → 不检查", gate.takeCheck(workday: sun, active: false), false)
check("自动计时关闭时不占用当天检查机会", gate.hasChecked(workday: sun), false)
check("周五 04:59 仍属周四工作日", WorkTimerModel.workdayKey(for: d(2026,11,13,4,59)) == WorkTimerModel.workdayKey(for: d(2026,11,12,10,0)), true)
check("周五 05:00 起属周五工作日", WorkTimerModel.workdayKey(for: d(2026,11,13,5,0)) == fri, true)

print("— 实际在岗记录 —")
check("解锁在自动计时窗口内 → 记录在岗起点", WorkTimerModel.shouldRecordOfficePresence(
    at: d(2026, 11, 13, 9, 0), weekdays: WorkTimerModel.defaultAutoStartWeekdays,
    startText: "10:00", latestText: "12:00"), true)
check("解锁早于自动计时窗口 → 不记录在岗起点", WorkTimerModel.shouldRecordOfficePresence(
    at: d(2026, 11, 13, 4, 30), weekdays: WorkTimerModel.defaultAutoStartWeekdays,
    startText: "10:00", latestText: "12:00"), false)
check("下班前熄屏不结束在岗记录", WorkTimerModel.shouldEndOfficePresence(
    at: d(2026, 11, 13, 19, 20), plannedEnd: d(2026, 11, 13, 19, 21)), false)
check("下班后熄屏结束在岗记录", WorkTimerModel.shouldEndOfficePresence(
    at: d(2026, 11, 13, 20, 58), plannedEnd: d(2026, 11, 13, 19, 21)), true)
check("下班后已封存再解锁 → 续开加班片段", WorkTimerModel.shouldResumeOfficePresence(
    at: d(2026, 11, 13, 20, 30), plannedEnd: d(2026, 11, 13, 19, 21), hasCompletedSegment: true), true)
check("下班前解锁不新开加班片段", WorkTimerModel.shouldResumeOfficePresence(
    at: d(2026, 11, 13, 18, 30), plannedEnd: d(2026, 11, 13, 19, 21), hasCompletedSegment: true), false)
check("没有已封存片段不续开", WorkTimerModel.shouldResumeOfficePresence(
    at: d(2026, 11, 13, 20, 30), plannedEnd: d(2026, 11, 13, 19, 21), hasCompletedSegment: false), false)
check("异常关机后以上次心跳封存开放片段", WorkTimerModel.shouldRecoverOpenOfficePresence(
    lastAlive: d(2026, 11, 13, 20, 58), plannedEnd: d(2026, 11, 13, 19, 21)), true)
check("下班前异常退出不封存开放片段", WorkTimerModel.shouldRecoverOpenOfficePresence(
    lastAlive: d(2026, 11, 13, 18, 58), plannedEnd: d(2026, 11, 13, 19, 21)), false)
check("休息中且未携带解锁证据 → 等待解锁", WorkTimerModel.shouldWaitForUnlockAfterBoundary(
    wasResting: true, carriedIntoNewDay: false), true)
check("休息中且持续解锁跨 05:00 → 不等待", WorkTimerModel.shouldWaitForUnlockAfterBoundary(
    wasResting: true, carriedIntoNewDay: true), false)

print(fails == 0 ? "全部通过" : "失败 \(fails) 项")
exit(fails == 0 ? 0 : 1)
