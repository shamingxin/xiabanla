import SwiftUI

/// 只在小动作发生时刷新，空闲时不跑逐帧计时器。
struct ImpMotion: View {
    let taps: Int
    @State private var playing: (gesture: ImpGesture, start: Date)?

    var body: some View {
        ZStack {
            if let playing {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { tick in
                    ImpFrame(gesture: playing.gesture, elapsed: tick.date.timeIntervalSince(playing.start))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: taps) {
            do {
                if taps > 0 {
                    try await perform(.doubleBlink)
                } else {
                    try await Task.sleep(for: .seconds(1.6))
                    try await perform(.blink)
                }
                var sequence: [ImpGesture] = [.tail, .blink, .sigh]
                while !Task.isCancelled {
                    try await Task.sleep(for: .seconds(Double.random(in: 3.0...5.5)))
                    if sequence.isEmpty {
                        sequence = [.blink, .tail, .doubleBlink, .blink, .tail, .sigh]
                        if Bool.random() { sequence.swapAt(2, 5) }
                    }
                    try await perform(sequence.removeFirst())
                }
            } catch { /* 切换模式或再次点击会取消旧任务。 */ }
        }
    }

    @MainActor private func perform(_ gesture: ImpGesture) async throws {
        playing = (gesture, Date())
        try await Task.sleep(for: .seconds(gesture.duration))
        playing = nil
    }
}

enum ImpGesture {
    case blink, doubleBlink, tail, sigh

    var duration: Double {
        switch self {
        case .blink: return 0.36
        case .doubleBlink: return 0.70
        case .tail: return 1.65
        case .sigh: return 2.05
        }
    }
}

/// 曲线坐标取自 night.png 原画。闭眼和呼气只覆盖眼睑与嘴部，保留原画的头发、手和泪光。
struct ImpFrame: View {
    let gesture: ImpGesture
    let elapsed: Double
    private let outline = Color(red: 0.18, green: 0.043, blue: 0.07)
    private let scarlet = Color(red: 0.89, green: 0.25, blue: 0.18)

    private func ease(_ t: Double) -> Double {
        let u = min(1, max(0, t))
        return u * u * (3 - 2 * u)
    }

    var body: some View {
        Canvas { ctx, size in
            guard elapsed > 0, elapsed < gesture.duration else { return }
            ctx.scaleBy(x: size.width / 1942, y: size.height / 809)
            switch gesture {
            case .blink, .doubleBlink:
                let t = gesture == .doubleBlink && elapsed >= 0.36 ? elapsed - 0.36 : elapsed
                eyelids(&ctx, ease(t / 0.095) * ease((0.34 - t) / 0.18))
            case .tail:
                tail(&ctx)
            case .sigh:
                eyelids(&ctx, ease(elapsed / 0.35) * ease((1.55 - elapsed) / 0.42))
                breath(&ctx)
            }
        }
    }

    private func eyelids(_ ctx: inout GraphicsContext, _ amount: Double) {
        guard amount > 0 else { return }
        // 远侧的眼睛只有鼻梁旁的一小条。
        let shadow = Color(red: 0.56, green: 0.10, blue: 0.11)
        let far = CGRect(x: 1316, y: 223, width: 18, height: 18 * amount)
        ctx.fill(Path(ellipseIn: far), with: .color(shadow))
        var farLash = Path()
        farLash.move(to: CGPoint(x: 1315, y: far.maxY - 3))
        farLash.addQuadCurve(to: CGPoint(x: 1333, y: far.maxY - 5),
                             control: CGPoint(x: 1323, y: far.maxY + 2))
        ctx.stroke(farLash, with: .color(outline), lineWidth: 4)

        let start = CGPoint(x: 1344, y: 224 + 10 * amount)
        let end = CGPoint(x: 1435, y: 253 + 12 * amount)
        let middle = CGPoint(x: 1380, y: 254 + 43 * amount)
        var lid = Path()
        lid.move(to: start)
        lid.addQuadCurve(to: end, control: middle)
        lid.addLine(to: CGPoint(x: 1437, y: 245))
        lid.addQuadCurve(to: CGPoint(x: 1340, y: 214), control: CGPoint(x: 1386, y: 236))
        lid.closeSubpath()
        // 眼睑上沿逐渐融入原画，下沿沿睫毛保留暖色投影。
        let lidColors = Gradient(stops: [
            .init(color: scarlet.opacity(0), location: 0),
            .init(color: scarlet, location: 0.30),
            .init(color: shadow, location: 1)
        ])
        ctx.fill(lid, with: .linearGradient(lidColors, startPoint: CGPoint(x: 1386, y: 227),
                                           endPoint: CGPoint(x: 1372, y: 272)))
        var lash = Path()
        lash.move(to: start)
        lash.addQuadCurve(to: end, control: middle)
        lash.addQuadCurve(to: start, control: CGPoint(x: middle.x, y: middle.y - 20))
        ctx.fill(lash, with: .color(outline))
    }

    private func breath(_ ctx: inout GraphicsContext) {
        let open = ease((elapsed - 0.24) / 0.17) * ease((1.26 - elapsed) / 0.34)
        guard elapsed > 0.24 else { return }
        let mouth = CGRect(x: 1297, y: 282 - 7 * open, width: 26, height: 21 * open)
        ctx.fill(Path(ellipseIn: mouth), with: .color(outline))
        // 一口气从嘴边散开，越往上越轻。
        let t = (elapsed - 0.34) / 1.71
        guard t > 0 else { return }
        let fade = ease(t / 0.16) * ease((1 - t) / 0.52)
        ctx.opacity = 0.84 * fade
        ctx.translateBy(x: 1282 - 190 * (1 - pow(1 - t, 2)), y: 286 - 92 * t * t)
        let scale = 0.18 + 1.1 * t
        ctx.scaleBy(x: scale, y: scale)
        var puff = Path()
        puff.move(to: CGPoint(x: 78, y: 15))
        puff.addQuadCurve(to: CGPoint(x: 26, y: 19), control: CGPoint(x: 49, y: 30))
        puff.addCurve(to: CGPoint(x: -29, y: 15), control1: CGPoint(x: 17, y: 44), control2: CGPoint(x: -24, y: 37))
        puff.addCurve(to: CGPoint(x: -18, y: -20), control1: CGPoint(x: -71, y: 23), control2: CGPoint(x: -65, y: -37))
        puff.addCurve(to: CGPoint(x: 28, y: -10), control1: CGPoint(x: -10, y: -55), control2: CGPoint(x: 26, y: -42))
        puff.addQuadCurve(to: CGPoint(x: 78, y: 15), control: CGPoint(x: 35, y: 14))
        ctx.fill(puff, with: .color(Color(red: 0.90, green: 0.95, blue: 1)))
    }

    private func tail(_ ctx: inout GraphicsContext) {
        // 根部藏在数字牌下。先抬起，再让尾尖顺着曲线切线摆动，最后垂下。
        let lift = ease(elapsed / 0.48) * ease((gesture.duration - elapsed) / 0.52)
        let swing = sin((elapsed - 0.42) * 8.8)
        let tip = CGPoint(x: 1137 + 48 * swing * lift, y: 544 - (219 + 15 * swing) * lift)
        let bend = CGPoint(x: 1078 + 64 * sin((elapsed - 0.32) * 8.8), y: tip.y + 73)
        var stem = Path()
        stem.move(to: CGPoint(x: 1260, y: 501))
        stem.addCurve(to: tip, control1: CGPoint(x: 1164, y: 469), control2: bend)
        ctx.stroke(stem, with: .color(outline), lineWidth: 23)
        ctx.stroke(stem, with: .linearGradient(Gradient(colors: [scarlet, Color(red: 0.42, green: 0.09, blue: 0.12)]),
                                               startPoint: tip, endPoint: CGPoint(x: 1200, y: 455)), lineWidth: 14)
        ctx.stroke(stem.offsetBy(dx: 5, dy: -2), with: .color(.orange.opacity(0.7)), lineWidth: 2.5)
        ctx.translateBy(x: tip.x, y: tip.y)
        ctx.rotate(by: .radians(atan2(tip.x - bend.x, bend.y - tip.y)))
        var spade = Path()
        spade.move(to: CGPoint(x: 0, y: -61))
        spade.addQuadCurve(to: CGPoint(x: 36, y: 13), control: CGPoint(x: 15, y: -40))
        spade.addQuadCurve(to: CGPoint(x: -36, y: 13), control: CGPoint(x: 0, y: -7))
        spade.addQuadCurve(to: CGPoint(x: 0, y: -61), control: CGPoint(x: -26, y: -30))
        ctx.fill(spade, with: .linearGradient(Gradient(colors: [.orange, scarlet]),
                                             startPoint: CGPoint(x: 0, y: -60), endPoint: .zero))
        var facet = Path()
        facet.move(to: CGPoint(x: 0, y: -60))
        facet.addLine(to: CGPoint(x: -5, y: -1))
        facet.addLine(to: CGPoint(x: -36, y: 13))
        facet.closeSubpath()
        ctx.fill(facet, with: .color(outline.opacity(0.33)))
        ctx.stroke(spade, with: .color(outline), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
    }
}
