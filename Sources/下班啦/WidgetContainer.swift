import SwiftUI
import AppKit

/// macOS 小组件风格容器：半透明深色毛玻璃 + 大圆角 + 1px 细描边
enum WidgetStyle {
    static let cornerRadius: CGFloat = 24
    /// 图片主题的不透明度：图片清晰可见，同时透出后方的模糊
    static let imageOpacity: Double = 0.8
    /// 图片上方纯黑遮罩的不透明度
    static let imageDim: Double = 0.3
}

struct WidgetContainer<Content: View>: View {
    @ObservedObject var model: WorkTimerModel
    @ViewBuilder var content: () -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// 用户自选图片背景已下线，保留旧数据读取逻辑的注释。内置场景插画由 InfernoBackdrop 加载。
    /// 如需恢复，把下面一行的 `nil` 换回原判断即可
    private var customImage: NSImage? {
        nil
        // guard model.background == .image, let path = model.backgroundImagePath else { return nil }
        // return NSImage(contentsOfFile: path)
    }

    private var scene: CardScene { model.cardScene }
    private var isLight: Bool { !scene.themed && model.background == .light }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: WidgetStyle.cornerRadius, style: .continuous)
        // 庆祝和故障两拍直接切换插画，避免欢呼和托腮的两张脸叠在一起。
        let cut = scene.beat == .celebrate || scene.beat == .glitch
        content()
            .background {
                background.animation(reduceMotion || cut ? nil : .easeInOut(duration: 0.42), value: scene)
            }
            .overlay {
                if scene.beat == .glitch && !reduceMotion { StageGlitch() }
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(isLight ? Color.black.opacity(0.08) : Color.white.opacity(0.12), lineWidth: 1))
            .environment(\.cardScene, scene)
            .environment(\.colorScheme, isLight ? .light : .dark)
            .environment(\.cardPalette, isLight ? .light : scene.palette)
    }

    @ViewBuilder
    private var background: some View {
        if scene.themed {
            InfernoBackdrop(scene: scene)
        } else if let image = customImage {
            // 图片模式：最底层是毛玻璃（模糊卡片后面的桌面/窗口），上面叠半透明图片
            // 图片本身不模糊，透明度让后面的模糊层隐约透出来
            ZStack {
                VisualEffectBackground(cornerRadius: WidgetStyle.cornerRadius)
                // 图片按比例放大铺满卡片、居中裁切，四边都不会露底
                FillImageView(image: image)
                    .opacity(WidgetStyle.imageOpacity)
                // 纯黑遮罩压暗图片，避免抢眼，也保证浅色数字看得清
                Color.black.opacity(WidgetStyle.imageDim)
            }
        } else if isLight {
            ZStack {
                VisualEffectBackground(cornerRadius: WidgetStyle.cornerRadius, light: true)
                // 暖灰白玻璃：让桌面色只在边缘和滚动时隐约可感。
                Color(red: 0.96, green: 0.955, blue: 0.94).opacity(0.42)
            }
        } else {
            ZStack {
                VisualEffectBackground(cornerRadius: WidgetStyle.cornerRadius)
                // 深石墨玻璃：不使用纯黑，保留数字和材质的层次。
                Color(red: 0.075, green: 0.082, blue: 0.095).opacity(0.44)
            }
        }
    }
}

struct InfernoBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    static let height: CGFloat = 140
    static let ink = Color(red: 0.059, green: 0.085, blue: 0.148)
    let scene: CardScene
    private static func artwork(_ name: String) -> NSImage? {
        Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Inferno")
            .flatMap { NSImage(contentsOf: $0) }
    }
    private static let night = artwork("night")
    private static let sunset = artwork("dusk")
    private static let volcano = artwork("volcano")
    private static let celebration = artwork("celebration")

    private var cold: Bool { scene.phase == .spirit }
    private var shade: Color {
        switch scene.phase {
        case .depths: return Color(red: 0.075, green: 0.016, blue: 0.034)
        case .endless: return Color(red: 0.25, green: 0.037, blue: 0.016)
        case .spirit: return Color(white: 0.09)
        default: return Color(red: 0.18, green: 0.03, blue: 0.044)
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            if scene.beat == .celebrate {
                LinearGradient(colors: [Color(red: 0.03, green: 0.25, blue: 0.17), Self.ink],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                if let image = Self.celebration {
                    // 烟花只在标题右侧闪烁，数字和实际加时下方留出安静的深色区域。
                    Image(nsImage: image).resizable()
                        .overlay {
                            if !reduceMotion { CelebrationLights() }
                        }
                        .overlay(LinearGradient(stops: [
                            .init(color: .black.opacity(0.28), location: 0),
                            .init(color: .black.opacity(0.52), location: 0.42),
                            .init(color: .clear, location: 0.55)
                        ], startPoint: .leading, endPoint: .trailing))
                        .mask(LinearGradient(stops: [
                            .init(color: .black, location: 0.25),
                            .init(color: .black.opacity(0.20), location: 0.33),
                            .init(color: .black.opacity(0.20), location: 0.88),
                            .init(color: .black, location: 0.96)
                        ], startPoint: .top, endPoint: .bottom))
                }
            } else if scene.phase == .sunset {
                LinearGradient(colors: [Color(red: 0.96, green: 0.37, blue: 0.09),
                                        Color(red: 0.57, green: 0.17, blue: 0.21),
                                        Color(red: 0.17, green: 0.08, blue: 0.18)],
                               startPoint: .topTrailing, endPoint: .bottomLeading)
                if let image = Self.sunset {
                    // 日落只用画面左侧的夕阳和山脉，小恶魔按原先的 21 点规则登场。
                    GeometryReader { box in
                        Image(nsImage: image).resizable()
                            .frame(width: box.size.width * 1.94, height: box.size.width * 1.94 / 2.4)
                            .offset(y: -41)
                    }
                    .clipped()
                    .mask(LinearGradient(colors: [.black, .clear], startPoint: .top,
                                         endPoint: UnitPoint(x: 0.5, y: 0.69)))
                    .overlay(LinearGradient(colors: [.black.opacity(0.65), .clear],
                                            startPoint: .leading, endPoint: .trailing))
                    .overlay(LinearGradient(stops: [
                        .init(color: .clear, location: 0.15),
                        .init(color: Self.ink.opacity(0.40), location: 0.34),
                        .init(color: Self.ink.opacity(0.16), location: 0.85)
                    ], startPoint: .top, endPoint: .bottom))
                }
            } else {
                shade
                if cold {
                    LinearGradient(colors: [Color(white: 0.20), Color(white: 0.065), Color(white: 0.13)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                } else if let image = Self.volcano {
                    Image(nsImage: image).resizable()
                        .opacity(scene.phase == .depths ? 0.55 : 0.82)
                        .overlay(LinearGradient(colors: [shade.opacity(0.72), .clear],
                                                startPoint: .leading, endPoint: .trailing))
                }
                if scene.showsImp, let image = Self.night {
                    Image(nsImage: image).resizable()
                        .frame(height: Self.height)
                        .saturation(cold ? 0 : 0.92)
                        .colorMultiply(cold ? Color(white: 0.85) : Color(red: 1, green: 0.85, blue: 0.74))
                        .overlay {
                            if !cold && !reduceMotion { LanternLight() }
                        }
                        .mask(LinearGradient(stops: [
                            .init(color: .black, location: 0.40),
                            .init(color: .clear, location: 0.61)
                        ], startPoint: .top, endPoint: .bottom))
                        .mask(LinearGradient(stops: [
                            .init(color: .clear, location: 0.34),
                            .init(color: .black, location: 0.65)
                        ], startPoint: .leading, endPoint: .trailing))
                }
                if scene.hot { Caldera(phase: scene.phase) }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// 对齐庆祝原画里的三处烟花中心，按次序亮起再淡去。
private struct CelebrationLights: View {
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24)) { frame in
            let elapsed = frame.date.timeIntervalSince(start)
            Canvas { ctx, size in
                func flare(_ x: CGFloat, _ y: CGFloat, _ tint: Color, radius: CGFloat, delay: Double) {
                    let t = (elapsed - delay) / 0.8
                    guard t > 0, t < 1 else { return }
                    let center = CGPoint(x: size.width * x, y: size.height * y)
                    let r = radius * (0.28 + 0.72 * t)
                    let light = Gradient(colors: [Color(white: 1), tint.opacity(0.55), .clear])
                    ctx.opacity = 0.70 * sin(.pi * t)
                    ctx.fill(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r)),
                             with: .radialGradient(light, center: center, startRadius: 1, endRadius: r))
                }
                flare(0.576, 0.075, .mint, radius: 27, delay: 0.14)
                flare(0.902, 0.075, .orange, radius: 34, delay: 0.54)
                flare(0.534, 0.177, .yellow, radius: 17, delay: 0.99)
            }
        }
        .blendMode(.plusLighter)
    }
}

/// 灯笼在右上角。仅入场时扬起一小簇火星，让数字区保持安静。
private struct LanternLight: View {
    @State private var lit = false
    @Environment(\.cardPalette) private var palette

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            Circle()
                .fill(RadialGradient(colors: [palette.digit, .orange.opacity(0.65), .clear],
                                     center: .center, startRadius: 3, endRadius: 36))
                .frame(width: 74, height: 74)
                .opacity(lit ? 0.48 : 0.08)
                .position(x: width * 0.925, y: height * 0.19)
                .animation(.easeInOut(duration: 2.1).repeatForever(autoreverses: true), value: lit)
            ForEach(0..<6, id: \.self) { i in
                Ember(index: i, color: palette.digit)
                    .position(x: width * (0.49 + Double(i % 3) * 0.052), y: height * 0.46)
            }
        }
        .onAppear { lit = true }
    }
}

private struct Ember: View {
    let index: Int
    let color: Color
    @State private var rising = false

    var body: some View {
        Circle().fill(color)
            .frame(width: index.isMultiple(of: 2) ? 2 : 3)
            .shadow(color: .orange, radius: 2)
            .opacity(rising ? 0 : 0.95)
            .offset(x: rising ? (index.isMultiple(of: 2) ? -11 : 8) : 0,
                    y: rising ? -CGFloat(25 + (index * 13) % 29) : 6)
            .onAppear {
                withAnimation(.easeOut(duration: 1.25).delay(Double(index) * 0.16)) { rising = true }
            }
    }
}

/// 图片铺满容器：用 CALayer 的 resizeAspectFill，尺寸始终跟随视图边界，居中裁切
struct FillImageView: NSViewRepresentable {
    let image: NSImage

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        view.layer?.contentsGravity = .resizeAspectFill
        view.layer?.masksToBounds = true
        view.layer?.contents = image
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        view.layer?.contents = image
    }
}

/// 透出窗口后方内容的毛玻璃（和系统通知中心小组件同类材质）
struct VisualEffectBackground: NSViewRepresentable {
    var cornerRadius: CGFloat
    var light = false

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = light ? .popover : .hudWindow
        view.appearance = NSAppearance(named: light ? .aqua : .darkAqua)
        view.blendingMode = .behindWindow
        view.state = .active
        view.maskImage = Self.maskImage(cornerRadius: cornerRadius)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}

    /// 可拉伸的圆角遮罩，让毛玻璃本身也是圆角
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

/// 无边框透明面板：桌面小窗和菜单栏浮层共用
final class WidgetPanel: NSPanel {
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask,
                  backing: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: contentRect, styleMask: style, backing: backing, defer: flag)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        becomesKeyOnlyIfNeeded = false
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { !styleMask.contains(.nonactivatingPanel) }

    /// 无边框窗口没有关闭按钮，⌘W / Esc 直接隐藏
    override func performClose(_ sender: Any?) { orderOut(nil) }
    override func cancelOperation(_ sender: Any?) { orderOut(nil) }

    /// 内容高度变化（如点了「开始上班」）时保持顶边不动
    override func setFrame(_ frameRect: NSRect, display flag: Bool) {
        var rect = frameRect
        if isVisible, frame.height > 0, rect.height != frame.height {
            rect.origin.y = frame.maxY - rect.height
        }
        super.setFrame(rect, display: flag)
        invalidateShadow()
    }
}

/// 桌面小窗：无边框、可最小化到程序坞
final class WidgetWindow: NSWindow {
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask,
                  backing: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: contentRect, styleMask: style, backing: backing, defer: flag)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func performClose(_ sender: Any?) { orderOut(nil) }
    override func cancelOperation(_ sender: Any?) { orderOut(nil) }

    /// 内容高度变化时保持顶边不动
    override func setFrame(_ frameRect: NSRect, display flag: Bool) {
        var rect = frameRect
        if isVisible, frame.height > 0, rect.height != frame.height {
            rect.origin.y = frame.maxY - rect.height
        }
        super.setFrame(rect, display: flag)
        invalidateShadow()
    }
}
