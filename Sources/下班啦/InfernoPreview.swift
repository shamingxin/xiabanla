import SwiftUI

private extension InfernoPreviewStage {
    var title: String {
        switch self {
        case .day: return CardScene.Phase.day.rawValue
        case .sunset: return CardScene.Phase.sunset.rawValue
        case .lava: return CardScene.Phase.lava.rawValue
        case .imp: return "小恶魔登场"
        case .depths: return CardScene.Phase.depths.rawValue
        case .falseFinish: return "假下班"
        case .endless: return CardScene.Phase.endless.rawValue
        case .spirit: return CardScene.Phase.spirit.rawValue
        }
    }

    var symbol: String {
        switch self {
        case .day: return "sun.max.fill"
        case .sunset: return "sunset.fill"
        case .lava: return "flame.fill"
        case .imp: return "bubble.left.fill"
        case .depths: return "bolt.fill"
        case .falseFinish: return "party.popper.fill"
        case .endless: return "infinity"
        case .spirit: return "moon.stars.fill"
        }
    }

    var hint: String {
        switch self {
        case .day: return "白天，标题旁的小火苗陪你倒数。弹性和固定工时都会自动切换场景。"
        case .sunset: return "18 点，夕阳落到山后，进度条开始冒火星。太阳已经下班了。"
        case .lava: return "20 点，岩浆从卡片底部涌上来。到了你的下班时间，数字就开始累计加时。"
        case .imp: return "21 点后还在加班？点一下小恶魔，看看它想说什么。标题短评每半小时换一句。"
        case .depths: return "22 点，卡片裂开，进度条变成引线。再点点小恶魔，它已经换了一肚子话。"
        case .falseFinish: return "从 22:59:55 开始倒数。烟花只放两秒，留意绿卡底栏，加时可没停。"
        case .endless: return "23 点彩蛋过后，数字变成金色，岩浆继续上涨。小恶魔也解锁了新吐槽。"
        case .spirit: return "午夜过后，数字转为冷蓝色，小幽灵飘了出来。凌晨 5 点才算新工作日。"
        }
    }
}

struct InfernoPreview: View {
    let background: AppBackground
    let style: CountdownStyle
    @Environment(\.dismiss) private var dismiss
    @Environment(\.themeAccent) private var accent
    @Environment(\.settingsPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var playback = InfernoPlayback()
    @State private var restart = 0

    var body: some View {
        let reading = playback.stage.readout(elapsed: playback.elapsed)
        VStack(spacing: 18) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("炼狱模式预览").font(.system(size: 16, weight: .semibold))
                    Text(reduced ? "已开启「减弱动态效果」，部分动画将以静态画面展示。" : "使用模拟时间，不影响实际工时、在岗记录和提醒。")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    if !playback.continuous { restart += 1 }
                    playback.toggleTour()
                } label: {
                    Label(playback.continuous ? "停止连播" : "全部连播",
                          systemImage: playback.continuous ? "stop.fill" : "play.fill")
                }
                .buttonStyle(GlassActionButtonStyle())
                .settingsHoverFeedback(cornerRadius: 14)
                Button("完成") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(GlassActionButtonStyle())
                    .settingsHoverFeedback(cornerRadius: 14)
            }

            HStack(alignment: .top, spacing: 24) {
                VStack(spacing: 4) {
                    ForEach(InfernoPreviewStage.allCases, id: \.self) { stage in
                        stageButton(stage)
                    }
                }
                .padding(6)
                .frame(width: 184)
                .background(palette.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(alignment: .leading, spacing: 10) {
                    WidgetContainer(scene: reading.scene, mode: background) {
                        CountdownFace(model: reading, countdownStyle: style)
                    }
                    .id(playback.stage)
                    .id(restart)
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 4)

                    HStack {
                        Label("模拟时间  " + WorkTimerModel.hhmm(reading.now)
                              + String(format: ":%02d", Calendar.current.component(.second, from: reading.now)),
                              systemImage: "clock")
                            .font(.system(size: 12, weight: .medium)).monospacedDigit()
                        Spacer()
                        Button { select(.falseFinish) } label: {
                            Label(playback.stage == .falseFinish ? "重播彩蛋" : "播放 23 点彩蛋",
                                  systemImage: playback.stage == .falseFinish ? "arrow.clockwise" : "party.popper.fill")
                        }
                        .buttonStyle(GlassActionButtonStyle())
                        .settingsHoverFeedback(cornerRadius: 14)
                    }
                    Text(reduced && playback.stage == .falseFinish
                         ? "已减弱动态效果。整点仍会出现绿色庆祝卡，数字继续显示加时。"
                         : playback.stage.hint)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(width: 336, alignment: .leading)
            }
        }
        .padding(22)
        .frame(width: 588)
        .background(palette.window)
        .task(id: restart) {
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                playback.tick()
            }
        }
    }

    private func select(_ stage: InfernoPreviewStage) {
        playback.select(stage)
        restart += 1
    }

    private func stageButton(_ stage: InfernoPreviewStage) -> some View {
        let selected = playback.stage == stage
        return Button { select(stage) } label: {
            HStack(spacing: 7) {
                Image(systemName: stage.symbol)
                    .frame(width: 17)
                Text(stage.title).fontWeight(selected ? .semibold : .regular)
                Spacer(minLength: 0)
                Text(stage.time).monospacedDigit()
                    .font(.system(size: 11, weight: .medium))
                    .opacity(selected ? 0.9 : 0.65)
            }
            .font(.system(size: 13))
            .foregroundStyle(selected ? accent.contrastingText : Color.primary)
            .padding(.horizontal, 9)
            .frame(height: 37)
            .background(selected ? accent : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .settingsHoverFeedback(cornerRadius: 10)
        .accessibilityLabel(stage.time + " " + stage.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
