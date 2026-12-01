import Foundation
import Combine
import AVFoundation
import ImageIO

/// 气泡提醒的两种类型，各自对应一个视频文件夹
enum ReminderKind: String, CaseIterable, Hashable {
    case water
    case egg
    case offWork

    var captions: CopyDeck<String> {
        switch self {
        case .water: return PlayfulCopy.waterReminder
        case .egg: return PlayfulCopy.restReminder
        case .offWork: return PlayfulCopy.offReminder
        }
    }

    var folderName: String {
        switch self {
        case .water: return "喝水"
        case .egg: return "彩蛋"
        case .offWork: return "下班"
        }
    }
}

/// 内置素材与当前用户导入的本地素材。
enum VideoLibrary {
    static let extensions: Set<String> = ["mp4", "mov", "m4v", "gif"]

    private static let bundledVideos: [ReminderKind: [URL]] = Dictionary(
        uniqueKeysWithValues: ReminderKind.allCases.map { ($0, loadVideos($0)) }
    )

    static func videos(_ kind: ReminderKind) -> [URL] {
        let imported = (try? FileManager.default.contentsOfDirectory(at: userFolder(kind),
            includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
        let hidden = Set(UserDefaults.standard.stringArray(forKey: "reminder.\(kind.rawValue).hiddenVideos") ?? [])
        return ((bundledVideos[kind] ?? []) + imported.filter { extensions.contains($0.pathExtension.lowercased()) })
            .filter { !hidden.contains(identifier($0, kind: kind)) }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    static func identifier(_ url: URL, kind: ReminderKind) -> String {
        let imported = url.deletingLastPathComponent().standardizedFileURL == userFolder(kind).standardizedFileURL
        return (imported ? "custom:" : "bundled:") + url.lastPathComponent
    }

    static func displayName(_ url: URL, kind: ReminderKind, defaults: UserDefaults = .standard) -> String {
        let names = defaults.dictionary(forKey: "reminder.\(kind.rawValue).videoNames") as? [String: String] ?? [:]
        return names[identifier(url, kind: kind)] ?? url.deletingPathExtension().lastPathComponent
    }

    static func rename(_ url: URL, kind: ReminderKind, name: String, defaults: UserDefaults = .standard) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let key = "reminder.\(kind.rawValue).videoNames"
        var names = defaults.dictionary(forKey: key) as? [String: String] ?? [:]
        names[identifier(url, kind: kind)] = name
        defaults.set(names, forKey: key)
    }

    static func delete(_ url: URL, kind: ReminderKind, defaults: UserDefaults = .standard) throws {
        let id = identifier(url, kind: kind)
        if id.hasPrefix("custom:") {
            try FileManager.default.trashItem(at: url, resultingItemURL: nil)
        } else {
            let key = "reminder.\(kind.rawValue).hiddenVideos"
            var hidden = Set(defaults.stringArray(forKey: key) ?? [])
            hidden.insert(id)
            defaults.set(Array(hidden), forKey: key)
        }
        let key = "reminder.\(kind.rawValue).videoNames"
        var names = defaults.dictionary(forKey: key) as? [String: String] ?? [:]
        names.removeValue(forKey: id)
        defaults.set(names, forKey: key)
    }

    static func userFolder(_ kind: ReminderKind) -> URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("下班啦/ImportedVideos/\(kind.rawValue)", isDirectory: true)
    }

    static func importFile(_ source: URL, for kind: ReminderKind) throws -> URL {
        let ext = source.pathExtension.lowercased()
        guard extensions.contains(ext) else { throw CocoaError(.fileReadCorruptFile) }
        if ext == "gif" {
            guard let image = CGImageSourceCreateWithURL(source as CFURL, nil),
                  CGImageSourceGetCount(image) > 1,
                  CGImageSourceCreateImageAtIndex(image, 0, nil) != nil else {
                throw CocoaError(.fileReadCorruptFile)
            }
        } else {
            let asset = AVURLAsset(url: source)
            guard asset.isPlayable, !asset.tracks(withMediaType: .video).isEmpty else {
                throw CocoaError(.fileReadCorruptFile)
            }
        }
        let folder = userFolder(kind)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let existing = Set((videos(kind) + (bundledVideos[kind] ?? [])).map { $0.lastPathComponent.lowercased() })
        let optimized = ext == "gif" ? nil : try compressedVideo(source, in: folder)
        defer { if let optimized { try? FileManager.default.removeItem(at: optimized) } }
        let storedSource = optimized ?? source
        let storedExtension = storedSource.pathExtension.lowercased()
        let stem = source.deletingPathExtension().lastPathComponent
        var name = "\(stem).\(storedExtension)"
        var suffix = 2
        while existing.contains(name.lowercased()) {
            name = "\(stem) (\(suffix)).\(storedExtension)"
            suffix += 1
        }
        let destination = folder.appendingPathComponent(name)
        try FileManager.default.copyItem(at: storedSource, to: destination)
        return destination
    }

    /// 在导入后台队列执行。仅保留更小的转码结果，临时文件不进入素材列表。
    private static func compressedVideo(_ source: URL, in folder: URL) throws -> URL? {
        let asset = AVURLAsset(url: source)
        let originalSize = try source.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard let track = asset.tracks(withMediaType: .video).first else { return nil }
        let size = track.naturalSize.applying(track.preferredTransform)
        guard originalSize > 5 * 1024 * 1024 || max(abs(size.width), abs(size.height)) > 640 else {
            return nil
        }
        let composition = AVMutableComposition()
        guard let video = composition.addMutableTrack(withMediaType: .video,
                                                      preferredTrackID: kCMPersistentTrackID_Invalid) else { return nil }
        try video.insertTimeRange(CMTimeRange(start: .zero, duration: asset.duration), of: track, at: .zero)
        video.preferredTransform = track.preferredTransform
        guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPreset640x480) else {
            return nil
        }
        let temporary = folder.appendingPathComponent(".compress-\(UUID().uuidString).mp4")
        exporter.outputURL = temporary
        exporter.outputFileType = .mp4
        exporter.shouldOptimizeForNetworkUse = false
        let completion = DispatchSemaphore(value: 0)
        exporter.exportAsynchronously { completion.signal() }
        completion.wait()
        let compressedSize = (try? temporary.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard exporter.status == .completed, compressedSize > 0, compressedSize < originalSize else {
            try? FileManager.default.removeItem(at: temporary)
            return nil
        }
        return temporary
    }

    private static func loadVideos(_ kind: ReminderKind) -> [URL] {
        guard let resources = Bundle.main.resourceURL else { return [] }
        let folder = resources.appendingPathComponent("Videos/\(kind.folderName)", isDirectory: true)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil,
                                                                  options: [.skipsHiddenFiles])) ?? []
        return files
            .filter { extensions.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }
}

/// 选择状态的纯计算：没有旧设置时全选；已被移除的素材不会留在选择中；最后一个选择不能取消。
enum VideoSelectionState {
    static func selectedNames(saved: [String]?, available: [URL]) -> Set<String> {
        let names = Set(available.map(\.lastPathComponent))
        guard let saved else { return names }
        let selected = Set(saved).intersection(names)
        return selected.isEmpty && !names.isEmpty ? names : selected
    }

    static func toggling(_ selected: Set<String>, name: String, available: [URL]) -> Set<String> {
        let availableNames = Set(available.map(\.lastPathComponent))
        guard availableNames.contains(name) else { return selected.intersection(availableNames) }
        var next = selected.intersection(availableNames)
        if next.contains(name) {
            if next.count > 1 { next.remove(name) }
        } else {
            next.insert(name)
        }
        return next
    }

    static func filtered(_ available: [URL], selected: Set<String>) -> [URL] {
        available.filter { selected.contains($0.lastPathComponent) }
    }
}

/// 设置页动画库的临时展开状态，不持久化，离开提醒动画分区后重置。
struct ReminderLibraryExpansionState {
    private var expandedKinds: Set<ReminderKind> = []

    func isExpanded(_ kind: ReminderKind) -> Bool {
        expandedKinds.contains(kind)
    }

    mutating func toggle(_ kind: ReminderKind) {
        if expandedKinds.contains(kind) {
            expandedKinds.remove(kind)
        } else {
            expandedKinds.insert(kind)
        }
    }

    mutating func collapseAll() {
        expandedKinds.removeAll()
    }
}

enum WaterTrackingState {
    static func isEnabled(waterEnabled: Bool, sticky: Bool) -> Bool {
        waterEnabled && sticky
    }
}

/// 喝水提醒 + 小彩蛋：保存设置，并每秒检查是否到了该弹气泡的时间
final class ReminderModel: ObservableObject {

    // MARK: - 选项

    static let waterIntervals = [5, 10, 15, 30, 45, 60, 90, 120]
    static let eggIntervals = [5, 10, 15, 20, 30, 45, 60, 90, 120]
    static let waterGoalOptions = [1200, 1500, 1800, 2000, 2500, 3000, 3500, 4000, 4500]
    static let waterServingOptions = [50, 100, 150, 200, 250, 330, 500]
    /// 触发点过了多久以内仍会补弹（例如正被另一个气泡占着）；超过就跳过，避免启动时补一堆旧提醒
    static let fireWindow: TimeInterval = 120

    // MARK: - 持久化设置

    @Published var waterEnabled: Bool { didSet { save(waterEnabled, Keys.waterEnabled) } }
    @Published var waterIntervalMinutes: Int { didSet { save(waterIntervalMinutes, Keys.waterInterval) } }
    /// 常驻提醒：喝水动画循环播放，点 × 才关闭；默认开启
    @Published var waterSticky: Bool { didSet { save(waterSticky, Keys.waterSticky) } }
    /// 仅强制提醒开启时使用；每次「我喝啦」都会按此值累加。
    @Published var dailyWaterGoalMilliliters: Int { didSet { save(dailyWaterGoalMilliliters, Keys.dailyWaterGoal) } }
    @Published var waterServingMilliliters: Int { didSet { save(waterServingMilliliters, Keys.waterServing) } }

    @Published var eggEnabled: Bool { didSet { save(eggEnabled, Keys.eggEnabled) } }
    @Published var eggIntervalMinutes: Int { didSet { save(eggIntervalMinutes, Keys.eggInterval) } }

    @Published var offWorkEnabled: Bool { didSet { save(offWorkEnabled, Keys.offWorkEnabled) } }

    /// 各类型当前可用的视频数量（设置面板显示用）
    @Published private(set) var videoCounts: [ReminderKind: Int] = [:]
    /// 各类型已选的视频文件名；仅内部修改，供设置界面自动刷新。
    @Published private(set) var selectedVideoNamesByKind: [ReminderKind: Set<String>] = [:]

    var waterTrackingEnabled: Bool {
        WaterTrackingState.isEnabled(waterEnabled: waterEnabled, sticky: waterSticky)
    }

    // MARK: - 外部依赖

    /// 弹出气泡：返回 false 表示当前忙（已有气泡在播），调度器下一秒再试
    /// - force：强制替换当前气泡（预览、下班动画顶替常驻喝水）
    /// - loop：常驻循环播放
    /// - onDismiss：气泡收回时回调
    var present: ((_ url: URL, _ kind: ReminderKind, _ force: Bool, _ loop: Bool, _ actions: BubbleActions?, _ onDismiss: (() -> Void)?) -> Bool)?
    /// 轮回随机挑一个视频，可替换以便测试
    lazy var videoProvider: (ReminderKind) -> URL? = { [weak self] kind in self?.pickVideo(kind) }

    private let work: WorkTimerModel
    let activityStore: ActivityStore
    private var timer: AnyCancellable?
    /// 常驻喝水气泡正挂着：期间喝水、彩蛋都不再弹，关闭后从关闭那一刻重新计时
    private var stickyWaterShowing = false
    /// 间隔计时的起点。存进 UserDefaults，重启 App（更新版本、开机）后接着算，不再从头等
    private var waterAnchor: Date? {
        didSet { saveAnchor(waterAnchor, Keys.waterAnchor) }
    }
    private var eggAnchor: Date? {
        didSet { saveAnchor(eggAnchor, Keys.eggAnchor) }
    }

    private enum Keys {
        static let waterEnabled = "reminder.water.enabled"
        static let waterInterval = "reminder.water.interval"
        static let waterSticky = "reminder.water.sticky"
        static let dailyWaterGoal = "reminder.water.dailyGoalMilliliters"
        static let waterServing = "reminder.water.servingMilliliters"
        static let eggEnabled = "reminder.egg.enabled"
        static let eggInterval = "reminder.egg.interval"
        static let offWorkEnabled = "reminder.offWork.enabled"
        /// 记录的是具体下班时刻（而不是日期），改了上班/下班设置算出新的下班时刻后会重新触发一次
        static let offWorkFiredEnd = "reminder.offWork.firedEnd"
        static let waterAnchor = "reminder.water.anchor"
        static let eggAnchor = "reminder.egg.anchor"
        static func selectedVideos(_ kind: ReminderKind) -> String { "reminder.\(kind.rawValue).selectedVideos" }
    }

    init(work: WorkTimerModel, activityStore: ActivityStore = ActivityStore()) {
        self.work = work
        self.activityStore = activityStore
        let d = UserDefaults.standard
        waterEnabled = d.bool(forKey: Keys.waterEnabled)
        waterIntervalMinutes = d.object(forKey: Keys.waterInterval) as? Int ?? 45
        waterSticky = d.object(forKey: Keys.waterSticky) as? Bool ?? true
        dailyWaterGoalMilliliters = d.object(forKey: Keys.dailyWaterGoal) as? Int ?? 1800
        waterServingMilliliters = d.object(forKey: Keys.waterServing) as? Int ?? 200
        eggEnabled = d.bool(forKey: Keys.eggEnabled)
        eggIntervalMinutes = d.object(forKey: Keys.eggInterval) as? Int ?? 30
        offWorkEnabled = d.object(forKey: Keys.offWorkEnabled) as? Bool ?? true
        waterAnchor = d.object(forKey: Keys.waterAnchor) as? Date
        eggAnchor = d.object(forKey: Keys.eggAnchor) as? Date
        refreshVideoLibrary()
    }

    private func saveAnchor(_ date: Date?, _ key: String) {
        if let date { UserDefaults.standard.set(date, forKey: key) }
        else { UserDefaults.standard.removeObject(forKey: key) }
    }

    /// 间隔提醒：到点就弹；App 关了很久（超过两个间隔）再打开时重新计时，不一启动就弹
    private func intervalDue(_ anchor: Date?, minutes: Int, now: Date) -> (due: Bool, reset: Bool) {
        guard let anchor else { return (false, true) }
        let elapsed = now.timeIntervalSince(anchor)
        let interval = Double(minutes) * 60
        if elapsed < 0 || elapsed > interval * 2 { return (false, true) }
        return (elapsed >= interval, false)
    }

    private func save(_ value: Any, _ key: String) {
        UserDefaults.standard.set(value, forKey: key)
    }

    func start() {
        timer = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] in self?.tick($0) }
    }

    private func refreshVideoLibrary() {
        var counts: [ReminderKind: Int] = [:]
        var selections: [ReminderKind: Set<String>] = [:]
        let defaults = UserDefaults.standard
        for kind in ReminderKind.allCases {
            let videos = VideoLibrary.videos(kind)
            counts[kind] = videos.count
            selections[kind] = VideoSelectionState.selectedNames(
                saved: defaults.stringArray(forKey: Keys.selectedVideos(kind)), available: videos)
        }
        if counts != videoCounts { videoCounts = counts }
        if selections != selectedVideoNamesByKind { selectedVideoNamesByKind = selections }
    }

    /// 当前类别的全部内置视频，按文件名稳定排序。
    func videos(_ kind: ReminderKind) -> [URL] { VideoLibrary.videos(kind) }

    func includeImportedVideos(_ urls: [URL], for kind: ReminderKind) {
        let selected = selectedVideoNames(kind).union(urls.map(\.lastPathComponent))
        UserDefaults.standard.set(Array(selected).sorted(), forKey: Keys.selectedVideos(kind))
        refreshVideoLibrary()
    }

    func renameVideo(_ url: URL, kind: ReminderKind, name: String) {
        objectWillChange.send()
        VideoLibrary.rename(url, kind: kind, name: name)
    }

    func deleteVideo(_ url: URL, kind: ReminderKind) throws {
        try VideoLibrary.delete(url, kind: kind)
        let remaining = videos(kind)
        let selected = VideoSelectionState.selectedNames(
            saved: Array(selectedVideoNames(kind).subtracting([url.lastPathComponent])), available: remaining)
        UserDefaults.standard.set(Array(selected).sorted(), forKey: Keys.selectedVideos(kind))
        refreshVideoLibrary()
    }

    func selectedVideoNames(_ kind: ReminderKind) -> Set<String> {
        selectedVideoNamesByKind[kind] ?? VideoSelectionState.selectedNames(saved: nil, available: videos(kind))
    }

    func isVideoSelected(_ url: URL, for kind: ReminderKind) -> Bool {
        selectedVideoNames(kind).contains(url.lastPathComponent)
    }

    /// 切换单个动画；一类只剩最后一个已选时，保持原状并返回 false。
    @discardableResult
    func toggleVideo(_ url: URL, for kind: ReminderKind) -> Bool {
        let library = videos(kind)
        let next = VideoSelectionState.toggling(selectedVideoNames(kind), name: url.lastPathComponent, available: library)
        guard next != selectedVideoNames(kind) else { return false }
        selectedVideoNamesByKind[kind] = next
        UserDefaults.standard.set(Array(next).sorted(), forKey: Keys.selectedVideos(kind))
        return true
    }

    /// 设置面板里的「预览」：立即播放一个，替换正在播的气泡
    func preview(_ kind: ReminderKind) {
        guard let url = videoProvider(kind) else { return }
        preview(url, kind: kind)
    }

    func preview(_ url: URL, kind: ReminderKind) {
        // 单项预览直接使用所点素材，也允许预览尚未勾选的动画。
        _ = present?(url, kind, true, false, nil, nil)
    }

    // MARK: - 调度

    func tick(_ now: Date) {
        var working = false
        if let start = work.progressStart, let end = work.endTime {
            working = now >= start && now < end
        }
        tickWater(now, working: working)
        tickEgg(now, working: working)
        tickOffWork(now)
    }

    /// 喝水：从开启（或开始上班）那一刻起，每隔 N 分钟提醒一次
    private func tickWater(_ now: Date, working: Bool) {
        guard waterEnabled, working else {
            waterAnchor = nil
            return
        }
        if stickyWaterShowing { return }
        let state = intervalDue(waterAnchor, minutes: waterIntervalMinutes, now: now)
        if state.reset { waterAnchor = now; return }
        if state.due, fireWater() { waterAnchor = now }
    }

    /// 小彩蛋：和喝水一样，上班期间每隔 N 分钟放一个
    private func tickEgg(_ now: Date, working: Bool) {
        guard eggEnabled, working else {
            eggAnchor = nil
            return
        }
        // 常驻喝水挂着时跳过，关闭后重新计时
        if stickyWaterShowing { return }
        let state = intervalDue(eggAnchor, minutes: eggIntervalMinutes, now: now)
        if state.reset { eggAnchor = now; return }
        if state.due, fire(.egg) { eggAnchor = now }
    }

    /// 下班提醒：倒计时结束（跨过下班时间）那一刻播放一次
    /// 按「具体下班时刻」而不是「日期」记重复，这样中途调整上班/固定时长等设置、算出新的下班时刻后，
    /// 会被当成一次新的下班时刻，重新播放一次（覆盖「一开始设置误触」导致漏播的情况）
    private func tickOffWork(_ now: Date) {
        guard offWorkEnabled, let end = work.endTime else { return }
        let key = Self.offWorkKey(for: end)
        guard UserDefaults.standard.string(forKey: Keys.offWorkFiredEnd) != key else { return }
        guard now >= end, now.timeIntervalSince(end) < Self.fireWindow else { return }
        // 常驻喝水挂着时直接顶替，不然下班动画会因为 2 分钟窗口过了而漏播
        guard fire(.offWork, force: stickyWaterShowing) else { return }
        UserDefaults.standard.set(key, forKey: Keys.offWorkFiredEnd)
    }

    /// 下班时刻的去重 key：精确到秒，避免浮点误差导致同一时刻被判定成两个不同 key
    private static func offWorkKey(for end: Date) -> String {
        String(Int(end.timeIntervalSinceReferenceDate.rounded()))
    }

    private func fire(_ kind: ReminderKind, force: Bool = false) -> Bool {
        // 没有视频就当作已提醒，避免每秒重试
        guard let url = videoProvider(kind) else { return true }
        return present?(url, kind, force, false, nil, nil) ?? false
    }

    /// 喝水：开了常驻就循环播放，并在关闭时重新计时
    private func fireWater() -> Bool {
        guard let url = videoProvider(.water) else { return true }
        guard waterSticky else { return present?(url, .water, false, false, nil, nil) ?? false }
        let actions = BubbleActions(primaryTitle: "我喝啦", secondaryTitle: "还不渴") { [weak self] accepted in
            self?.respondToWater(accepted ? .completed : .deferred)
        }
        let shown = present?(url, .water, false, true, actions, { [weak self] in self?.stickyWaterClosed() }) ?? false
        if shown {
            stickyWaterShowing = true
            activityStore.record(kind: .water, action: .prompted)
        }
        return shown
    }

    /// 强制喝水提醒的两个回应都会从当前时刻重新开始下一轮。
    func respondToWater(_ action: ActivityAction) {
        guard action == .completed || action == .deferred else { return }
        activityStore.record(kind: .water, action: action)
        if action == .completed { addWater() }
    }

    /// 强制提醒开启时才允许把喝水量写入统计；手动补记也共用此入口。
    func addWater(_ milliliters: Int? = nil, at date: Date = Date()) {
        guard waterTrackingEnabled else { return }
        let amount = milliliters ?? waterServingMilliliters
        activityStore.recordWater(milliliters: amount, workday: WorkTimerModel.workdayKey(for: date), at: date)
    }

    /// 常驻喝水被关掉（点 × 或被下班动画顶替）：喝水、彩蛋都从这一刻重新计时
    private func stickyWaterClosed() {
        stickyWaterShowing = false
        let now = Date()
        if waterAnchor != nil { waterAnchor = now }
        if eggAnchor != nil { eggAnchor = now }
    }

    /// 轮回随机：一轮里每个视频都播一次、顺序随机，播完一轮再开下一轮
    /// - 本轮已播的文件名存在 UserDefaults，重启 App 后接着这一轮
    /// - 新加的视频自动进入当前轮；新一轮的第一个不和上一轮最后一个重复
    private func pickVideo(_ kind: ReminderKind) -> URL? {
        let all = VideoSelectionState.filtered(videos(kind), selected: selectedVideoNames(kind))
        guard !all.isEmpty else { return nil }
        let defaults = UserDefaults.standard
        let playedKey = "reminder.\(kind.folderName).played"
        let lastKey = "reminder.\(kind.folderName).last"
        var played = Set(defaults.stringArray(forKey: playedKey) ?? [])
        let last = defaults.string(forKey: lastKey)

        var pool = all.filter { !played.contains($0.lastPathComponent) }
        if pool.isEmpty {
            played = []
            pool = all.count > 1 ? all.filter { $0.lastPathComponent != last } : all
        }
        guard let pick = pool.randomElement() else { return nil }
        played.insert(pick.lastPathComponent)
        defaults.set(Array(played), forKey: playedKey)
        defaults.set(pick.lastPathComponent, forKey: lastKey)
        return pick
    }

    // MARK: - 工具

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func dayKey(_ date: Date) -> String { dayFormatter.string(from: date) }
}
