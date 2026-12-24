import Foundation

/// 卡片只接收这一秒的显示值。预览无需创建计时器模型、数据库或系统监听。
struct CountdownReadout {
    let now: Date
    let scene: CardScene
    let isOffWork: Bool
    let seconds: Int
    let progress: Double
    let schedule: String
    var hasStarted = true
    var isResting = false
    var isWaitingForUnlock = false
    var overtimeLabel = ""
}

extension WorkTimerModel {
    var cardReadout: CountdownReadout {
        let start = hasArrived ? "\(startTimeText) 到" : "\(ruleStartText) 上班"
        return CountdownReadout(now: now, scene: cardScene, isOffWork: isOffWork,
                                seconds: isOffWork ? overtimeSeconds : remainingSeconds,
                                progress: progress, schedule: "\(start) · \(endTimeText) 下班",
                                hasStarted: hasStarted, isResting: isResting,
                                isWaitingForUnlock: isWaitingForUnlock,
                                overtimeLabel: isOffWork ? overtimeLabel : "")
    }
}

/// 六个场景外单列角色登场和整点演出，方便直接跳到只持续几秒的彩蛋。
enum InfernoPreviewStage: CaseIterable {
    case day, sunset, lava, imp, depths, falseFinish, endless, spirit

    var time: String {
        switch self {
        case .day: return "14:00"
        case .sunset: return "18:00"
        case .lava: return "20:00"
        case .imp: return "21:00"
        case .depths: return "22:00"
        case .falseFinish: return "23:00"
        case .endless: return "23:30"
        case .spirit: return "00:00"
        }
    }

    // 固定一个普通工作日，避免用户所在时区当天切换夏令时导致演出错位。
    private static let base = Calendar.current.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))

    func readout(elapsed: Int) -> CountdownReadout {
        let start = WorkTimerModel.time("10:00", on: Self.base)
        let end = WorkTimerModel.time("19:00", on: Self.base)
        let offset = self == .spirit ? 86400 : (self == .falseFinish ? -5 : 0)
        // 单独停留时保持在所选场景，不会因久置越过下一个时间段。
        let now = WorkTimerModel.time(time, on: Self.base)
            .addingTimeInterval(Double(offset + elapsed % 1800))
        let scene = CardScene.at(now, start: start, end: end, active: true)
        return CountdownReadout(now: now, scene: scene, isOffWork: now >= end,
                                seconds: Int(abs(now.timeIntervalSince(end))),
                                progress: now.timeIntervalSince(start) / end.timeIntervalSince(start),
                                schedule: "10:00 到 · 19:00 下班")
    }
}

struct InfernoPlayback {
    private(set) var stage: InfernoPreviewStage = .imp
    private(set) var elapsed = 0
    private(set) var continuous = false

    mutating func select(_ stage: InfernoPreviewStage) {
        self.stage = stage
        elapsed = 0
        continuous = false
    }

    mutating func toggleTour() {
        if continuous {
            continuous = false
        } else {
            select(.day)
            continuous = true
        }
    }

    mutating func tick() {
        elapsed += 1
        guard continuous, elapsed >= (stage == .falseFinish ? 16 : 6) else { return }
        let stages = InfernoPreviewStage.allCases
        guard let next = stages.drop(while: { $0 != stage }).dropFirst().first else {
            continuous = false
            return
        }
        stage = next
        elapsed = 0
    }
}
