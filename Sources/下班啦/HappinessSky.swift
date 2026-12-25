import SwiftUI
import AVFoundation
import AppKit

/// 左侧延展星空，右侧保留原视频的方形构图。用同一帧承接加载和减弱动态效果。
struct HappinessSky: View {
    let score: Int?
    let title: String?
    let current: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var poster: CGImage?
    private static let url = Bundle.main.url(forResource: "幸福指数", withExtension: "mp4",
                                             subdirectory: "Videos/幸福指数")

    static func emblem(for score: Int) -> String {
        switch score {
        case 95...: return "star.fill"
        case 80...: return "sparkles"
        case 60...: return "moon.stars.fill"
        case 40...: return "cloud.moon.fill"
        default: return "moon.zzz.fill"
        }
    }

    var body: some View {
        ZStack(alignment: .leading) {
            backdrop.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(current ? "本周幸福指数" : "当周幸福指数")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary.opacity(0.86))
                if let score, let title {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(score)")
                            .font(.system(size: 64, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text("分").font(.system(size: 16, weight: .semibold))
                    }
                    Label(title, systemImage: Self.emblem(for: score))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(red: 1, green: 0.91, blue: 0.66))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(.primary.opacity(0.11)))
                        .overlay(Capsule(style: .circular).strokeBorder(.primary.opacity(0.15), lineWidth: 0.8))
                } else {
                    Text("还没有\n可测量的幸福记录")
                        .font(.system(size: 21, weight: .bold))
                        .lineSpacing(3)
                        .padding(.top, 7)
                }
            }
            .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
            .padding(.leading, 26)
            .accessibilityElement(children: .combine)
        }
        .frame(height: 194)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .strokeBorder(.primary.opacity(0.13), lineWidth: 1))
        .environment(\.colorScheme, .dark)
        .task {
            guard poster == nil, let url = Self.url else { return }
            let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
            generator.appliesPreferredTrackTransform = true
            poster = try? await generator.image(at: .zero).image
        }
    }

    private var backdrop: some View {
        let value = score ?? 80
        let night = Color(red: 0.035, green: 0.105, blue: 0.25)
        let blue = Color(red: 0.10, green: 0.29, blue: 0.51)
        let fog = Color(red: 0.52, green: 0.62, blue: 0.82)
        return ZStack(alignment: .trailing) {
            night
            ZStack {
                if let poster {
                    Image(decorative: poster, scale: 1)
                        .resizable().scaledToFill()
                }
                if !reduceMotion, let url = Self.url {
                    HappinessVideo(url: url)
                }
            }
            .frame(width: 244, height: 194)
            .clipped()
            // 只在视频左缘叠加渐变，给小猫和它的星星留出完整亮度。
            .overlay(LinearGradient(stops: [.init(color: night, location: 0),
                                            .init(color: night.opacity(0.42), location: 0.12),
                                            .init(color: .clear, location: 0.27)],
                                    startPoint: .leading, endPoint: .trailing))
            RadialGradient(colors: [blue.opacity(0.84), .clear], center: .bottomLeading,
                           startRadius: 0, endRadius: 290)
            if value < 80 {
                RadialGradient(colors: [fog.opacity(0.52), .clear], center: UnitPoint(x: 0.46, y: 1.14),
                               startRadius: 20, endRadius: 186)
                night.opacity(value < 40 ? 0.44 : (value < 60 ? 0.29 : 0.12))
            }
            JournalStars(score: value, reduced: reduceMotion)
        }
        .allowsHitTesting(false)
    }
}

private struct JournalStars: View {
    let score: Int
    let reduced: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 18, paused: reduced)) { frame in
            Canvas { context, size in
                drawStars(in: &context, time: reduced ? 0 : frame.date.timeIntervalSinceReferenceDate)
            }
        }
    }

    private func drawStars(in context: inout GraphicsContext, time t: Double) {
        let glow = Color(red: 0.82, green: 0.91, blue: 1)
        for n in 0..<(14 + score / 2) {
            let seed: Int = n * 113 + 7 * n * n + 23
            let x = CGFloat(seed % 251)
            let y = CGFloat((n * 53 + 11) % 193)
            if x < 153 && y > 20 && y < 171 { continue }
            let radius: CGFloat = n.isMultiple(of: 6) ? 1.35 : 0.75
            let light = glow.opacity(0.62 + 0.34 * sin(t * 1.55 + Double(n) * 1.4))
            let spot = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: spot), with: .color(light))
            if radius > 1 {
                context.fill(Path(ellipseIn: spot.insetBy(dx: -3, dy: -3)),
                             with: .radialGradient(Gradient(colors: [light.opacity(0.7), .clear]),
                                                  center: CGPoint(x: x, y: y), startRadius: 0, endRadius: 4))
            }
        }
        let phase = t.truncatingRemainder(dividingBy: 7)
        guard score >= 95, !reduced, phase < 1 else { return }
        let head = CGPoint(x: 320 - 168 * phase, y: 6 + 82 * phase)
        let tail = CGPoint(x: head.x + 65, y: head.y - 32)
        var path = Path()
        path.move(to: head)
        path.addLine(to: tail)
        context.stroke(path, with: .linearGradient(Gradient(colors: [glow.opacity(sin(.pi * phase)), .clear]),
                                                  startPoint: head, endPoint: tail), lineWidth: 1.4)
    }
}

private struct HappinessVideo: NSViewRepresentable {
    let url: URL
    func makeNSView(context: Context) -> HappinessVideoHost { HappinessVideoHost(url: url) }
    func updateNSView(_ view: HappinessVideoHost, context: Context) {}
}

private final class HappinessVideoHost: NSView {
    private let player = AVQueuePlayer()
    private let looper: AVPlayerLooper

    init(url: URL) {
        player.isMuted = true
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        super.init(frame: .zero)
        let video = AVPlayerLayer(player: player)
        video.videoGravity = .resizeAspectFill
        video.cornerRadius = 20
        video.cornerCurve = .continuous
        video.maskedCorners = [.layerMaxXMaxYCorner, .layerMaxXMinYCorner]
        video.masksToBounds = true
        layer = video
        wantsLayer = true
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        let name = NSWindow.didChangeOcclusionStateNotification
        NotificationCenter.default.removeObserver(self, name: name, object: nil)
        if let window {
            NotificationCenter.default.addObserver(self, selector: #selector(syncPlayback), name: name, object: window)
        }
        syncPlayback()
    }

    @objc private func syncPlayback() {
        if window?.occlusionState.contains(.visible) == true { player.play() } else { player.pause() }
    }

    deinit { player.pause() }
}
