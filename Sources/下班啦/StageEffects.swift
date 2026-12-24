import SwiftUI

private struct SceneKey: EnvironmentKey { static let defaultValue = CardScene() }
extension EnvironmentValues {
    var cardScene: CardScene {
        get { self[SceneKey.self] }
        set { self[SceneKey.self] = newValue }
    }
}

extension CardScene {
    var palette: CardPalette {
        var p = CardPalette.dark
        let tone: Color
        if beat == .celebrate {
            tone = p.overtime
        } else {
            switch phase {
            case .sunset: tone = Color(red: 1, green: 0.88, blue: 0.67)
            case .lava: tone = Color(red: 1, green: 0.72, blue: 0.43)
            case .depths: tone = Color(red: 1, green: 0.45, blue: 0.30)
            case .endless: tone = Color(red: 1, green: 0.79, blue: 0.39)
            case .spirit: tone = Color(red: 0.66, green: 0.85, blue: 1)
            default: return p
            }
        }
        p.digit = tone
        p.overtime = tone
        p.label = Color(white: 1).opacity(0.92)
        p.faint = Color(white: 1).opacity(0.78)
        p.tile = tone.opacity(phase == .depths ? 0.14 : 0.105)
        return p
    }

    var glow: Color {
        if beat == .celebrate { return .clear }
        switch phase {
        case .lava: return .orange.opacity(0.27)
        case .depths: return .red.opacity(0.68)
        case .endless: return .orange.opacity(0.55)
        case .spirit: return .cyan.opacity(0.32)
        default: return .clear
        }
    }
}

/// 只画在底部和边缘。岩浆的细亮线和暗色岩壳以不同速度移动。
struct Caldera: View {
    let phase: CardScene.Phase
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: reduced)) { frame in
            Canvas { ctx, size in
                let t = reduced ? 0 : frame.date.timeIntervalSinceReferenceDate
                let w = size.width, h = size.height
                let deep = phase != .lava
                let gold = Color(red: 1, green: 0.66, blue: 0.12)
                let fire = Color(red: 1, green: 0.20, blue: 0.035)
                let height: CGFloat = phase == .endless ? 14 : deep ? 10 : 6
                var river = Path()
                for i in 0...112 {
                    let x = w * CGFloat(i) / 112
                    let y = h - height + 3 * sin(x * 0.063 - t * 0.95) + 1.8 * sin(x * 0.17 + t * 1.4)
                    let pt = CGPoint(x: x, y: y)
                    if i == 0 { river.move(to: pt) } else { river.addLine(to: pt) }
                }
                river.addLine(to: CGPoint(x: w, y: h))
                river.addLine(to: CGPoint(x: 0, y: h))
                river.closeSubpath()
                ctx.drawLayer { layer in
                    layer.addFilter(.shadow(color: fire, radius: 6))
                    layer.fill(river, with: .linearGradient(Gradient(colors: [gold, fire, .red.opacity(0.25)]),
                        startPoint: CGPoint(x: 0, y: h - height - 3), endPoint: CGPoint(x: 0, y: h)))
                    layer.stroke(river, with: .color(gold.opacity(0.82)), lineWidth: 0.85)
                }
                ctx.drawLayer { layer in
                    layer.clip(to: river)
                    for i in 0..<20 {
                        let x = (t * 9 + Double(i) * 31).truncatingRemainder(dividingBy: w + 44) - 22
                        let y = h - height * (0.42 + 0.3 * sin(Double(i) * 5 + t))
                        var streak = Path()
                        streak.move(to: .init(x: x - 14, y: y))
                        streak.addQuadCurve(to: .init(x: x + 15, y: y - 1), control: .init(x: x + 2, y: y + 3))
                        layer.stroke(streak, with: .color(i % 3 == 0 ? gold : .red.opacity(0.54)), lineWidth: 1.4)
                    }
                }
                // 暗色岩石前景将最底下的亮边隔成几股熔流。
                var basalt = Path()
                basalt.move(to: .init(x: 0, y: h))
                for x in stride(from: 0, through: Int(w), by: 7) {
                    let u = CGFloat(x)
                    let rise = height * (0.36 + 0.23 * sin(u * 0.10) + 0.12 * sin(u * 1.35))
                    basalt.addLine(to: .init(x: u, y: h - rise))
                }
                basalt.addLine(to: .init(x: w, y: h))
                ctx.fill(basalt, with: .color(Color(red: 0.12, green: 0.025, blue: 0.04)))
                guard deep else { return }
                // 两边的裂纹避开时间和按钮。
                for side in 0...1 {
                    let y = side == 0 ? h * 0.41 : h * 0.60
                    var crack = Path()
                    let points: [(CGFloat,CGFloat)] = [(0,0),(8,-8),(6,-14),(16,-21),(12,-32),(21,-44)]
                    for (i,p) in points.enumerated() {
                        let pt = CGPoint(x: side == 0 ? p.0 : w - p.0, y: y + p.1)
                        if i == 0 { crack.move(to: pt) } else { crack.addLine(to: pt) }
                    }
                    ctx.drawLayer { layer in
                        layer.opacity = 0.68 + 0.21 * sin(t * 2 + Double(side))
                        layer.addFilter(.shadow(color: fire, radius: 3))
                        layer.stroke(crack, with: .color(fire), lineWidth: 1.5)
                        layer.stroke(crack, with: .color(gold), lineWidth: 0.45)
                    }
                }
                for i in 0..<16 {
                    let k = Double(i)
                    let u = (t / (3.1 + k * 0.12) + k * 0.618).truncatingRemainder(dividingBy: 1)
                    let x = 4 + 13 * abs(sin(k * 9 + u * 4))
                    let y = h - 12 - u * h * 0.80
                    let rect = CGRect(x: i % 2 == 0 ? x : w - x, y: y, width: 1.5, height: 2.8)
                    ctx.fill(Path(ellipseIn: rect), with: .color(gold.opacity(sin(u * .pi))))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

struct StageProgress: View {
    let fraction: Double
    @Environment(\.cardScene) private var scene
    @Environment(\.cardPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let burning = scene.phase == .depths || scene.phase == .endless
        let quiet = scene.phase == .spirit || scene.beat == .celebrate
        GeometryReader { geo in
            let end = max(4, min(fraction, 1) * geo.size.width)
            ZStack(alignment: .leading) {
                Capsule().fill(palette.tile)
                Capsule().fill(LinearGradient(colors: quiet ? [palette.digit, palette.digit] :
                    [burning ? .red : .orange, palette.digit], startPoint: .leading, endPoint: .trailing))
                    .frame(width: end)
                if !quiet {
                    TimelineView(.animation(minimumInterval: 1.0 / 24, paused: reduced)) { frame in
                        Canvas { ctx, size in
                            let t = reduced ? 0.0 : frame.date.timeIntervalSinceReferenceDate
                            if burning {
                                for i in stride(from: 2, to: Int(end) - 3, by: 5) {
                                    var braid = Path()
                                    braid.move(to: CGPoint(x: i, y: 0))
                                    braid.addLine(to: CGPoint(x: i + 3, y: 4))
                                    ctx.stroke(braid, with: .color(.black.opacity(0.38)), lineWidth: 1.35)
                                }
                            }
                            let gold = Color(red: 1, green: 0.91, blue: 0.56)
                            ctx.addFilter(.shadow(color: .orange, radius: burning ? 4 : 2))
                            ctx.fill(Path(ellipseIn: CGRect(x: end - 3, y: -1, width: 6, height: 6)), with: .color(gold))
                            for i in 0..<(burning ? 11 : 5) {
                                let k = Double(i)
                                let p = (t * (1.25 + 0.18 * sin(k)) + k * 0.37).truncatingRemainder(dividingBy: 1)
                                let x = end + sin(k * 7.5) * p * (burning ? 18 : 10)
                                let y = 1 - (burning ? 18 : 12) * p * (1.0 - 0.25 * cos(k))
                                let particle = Path(ellipseIn: .init(x: x, y: y, width: 1.7, height: 2.2))
                                ctx.fill(particle, with: .color(gold.opacity(1 - p)))
                            }
                        }
                    }
                }
            }
        }
    }
}

/// 幽灵从小恶魔身旁浮起，随后只在卡片留白处缓慢漂浮。
struct WanderingSpirit: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var emerged = false
    @State private var floating = false

    var body: some View {
        Canvas { ctx, _ in
            var ghost = Path()
            ghost.move(to: .init(x: 5, y: 18))
            ghost.addCurve(to: .init(x: 32, y: 16), control1: .init(x: 3, y: 1), control2: .init(x: 31, y: -2))
            ghost.addQuadCurve(to: .init(x: 37, y: 30), control: .init(x: 32, y: 27))
            ghost.addQuadCurve(to: .init(x: 23, y: 29), control: .init(x: 30, y: 35))
            ghost.addQuadCurve(to: .init(x: 13, y: 30), control: .init(x: 18, y: 39))
            ghost.addQuadCurve(to: .init(x: 2, y: 28), control: .init(x: 6, y: 34))
            ghost.closeSubpath()
            let moon = Color(red: 0.76, green: 0.91, blue: 1)
            ctx.fill(ghost, with: .linearGradient(Gradient(colors: [moon, moon.opacity(0.25)]),
                                                 startPoint: .init(x: 18, y: 8), endPoint: .init(x: 18, y: 35)))
            ctx.stroke(ghost, with: .color(moon), lineWidth: 1)
            for x in [10, 19] {
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: 15, width: 3, height: 5)), with: .color(InfernoBackdrop.ink))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: 14, y: 21, width: 3, height: 3)), with: .color(InfernoBackdrop.ink))
        }
        .frame(width: 39, height: 38)
        .shadow(color: .cyan.opacity(0.40), radius: 6)
        .opacity(0.84)
        .offset(x: floating ? -3 : 2, y: floating ? -4 : 3)
        .animation(reduced ? nil : .easeInOut(duration: 2.7).repeatForever(autoreverses: true), value: floating)
        .offset(x: emerged || reduced ? 0 : 31, y: emerged || reduced ? 0 : 45)
        .opacity(emerged || reduced ? 1 : 0)
        .onAppear {
            guard !reduced else { return }
            withAnimation(.easeOut(duration: 1.5)) { emerged = true }
            floating = true
        }
        .allowsHitTesting(false)
    }
}

/// 短促的错行与熔岩上涌。只影响卡片，不改变计时状态，也不做全屏频闪。
struct StageGlitch: View {
    @State private var progress = 0.0
    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let w = geo.size.width
            ZStack(alignment: .bottom) {
                LinearGradient(colors: [.clear, .orange, .red.opacity(0.8), .clear],
                               startPoint: .top, endPoint: .bottom)
                    .frame(width: w, height: h * 0.50)
                    .offset(y: progress == 0 ? h * 0.50 : -h)
                    .opacity(0.67)
                ForEach(0..<9, id: \.self) { i in
                    Rectangle()
                        .fill(i % 2 == 0 ? Color.cyan : Color.red)
                        .frame(width: w * (i % 3 == 0 ? 0.85 : 0.46), height: i % 3 == 0 ? 6 : 2)
                        .offset(x: (progress == 0 ? -w : w) * (i % 2 == 0 ? 1 : -1), y: -h * CGFloat(i + 1) / 10)
                        .animation(.linear(duration: 0.25).delay(Double(i) * 0.026), value: progress)
                }
            }
            .frame(width: w, height: h, alignment: .bottom)
        }
        .allowsHitTesting(false)
        .onAppear { withAnimation(.easeOut(duration: 0.85)) { progress = 1 } }
    }
}
