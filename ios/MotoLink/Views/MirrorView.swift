import SwiftUI
import ReplayKit
import EasyConnKit

struct BroadcastPicker: UIViewRepresentable {
    let trigger: Int

    final class Coordinator {
        var last: Int
        init(last: Int) { self.last = last }
    }

    func makeCoordinator() -> Coordinator { Coordinator(last: trigger) }

    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let v = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 44, height: 44))
        v.showsMicrophoneButton = false
        if let url = Bundle.main.builtInPlugInsURL?.appendingPathComponent("MotoLinkBroadcast.appex"),
           let id = Bundle(url: url)?.bundleIdentifier {
            v.preferredExtension = id
        }
        return v
    }

    func updateUIView(_ v: RPSystemBroadcastPickerView, context: Context) {
        guard context.coordinator.last != trigger else { return }
        context.coordinator.last = trigger
        for case let button as UIButton in v.subviews {
            button.sendActions(for: .allTouchEvents)
        }
    }
}

struct MirrorView: View {
    @EnvironmentObject var model: AppModel
    @State private var trigger = 0

    private var status: String {
        if model.mirrorOnBikeLink { return model.t(.mirrorOnLink) }
        return model.screenCaptured ? model.t(.mirrorActive) : model.t(.mirrorInactive)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    Button {
                        trigger += 1
                    } label: {
                        Label(model.screenCaptured ? model.t(.mirrorStopShare) : model.t(.mirrorStart),
                              image: model.screenCaptured ? "i-stop" : "i-play")
                    }
                    .buttonStyle(FilledButtonStyle(color: model.screenCaptured ? .red : .brand))
                    .animation(.easeInOut(duration: 0.2), value: model.screenCaptured)
                    Caption(model.screenCaptured ? model.t(.capMirrorStop) : model.t(.capMirrorStart))

                    if model.screenCaptured && model.mode == .bike && !model.mirrorOnBikeLink {
                        Label(model.t(.mirrorJoining), image: "i-broadcast")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if model.state != .streaming && !model.screenCaptured {
                        Label(model.t(.mirrorConnectFirst), image: "i-warning")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .transition(.opacity)
                    }

                }
                .padding(16)
                .animation(.easeInOut(duration: 0.25), value: model.state == .streaming)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle(model.t(.tabMirror))
            .background(BroadcastPicker(trigger: trigger).frame(width: 1, height: 1).opacity(0.01))
        }
    }

    private var hero: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(.tertiarySystemFill))
                    .frame(width: 92, height: 92)
                if model.screenCaptured {
                    Circle()
                        .stroke(Color.primary.opacity(0.25), lineWidth: 2)
                        .frame(width: 92, height: 92)
                        .modifier(Pulse())
                }
                Icon(model.screenCaptured ? "i-broadcast" : "i-mirror", size: 40)
                    .foregroundStyle(Color.brand)
            }
            Text(model.t(.mirrorTitle))
                .font(.title3.weight(.bold))
                .multilineTextAlignment(.center)
            HStack(spacing: 6) {
                StatusDot(color: model.screenCaptured ? .green : .secondary, active: model.screenCaptured)
                Text(status)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .contentTransition(.opacity)
            }
            .animation(.easeInOut(duration: 0.2), value: status)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct Pulse: ViewModifier {
    @State private var on = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(on ? 1.35 : 1)
            .opacity(on ? 0 : 1)
            .animation(.easeOut(duration: 1.4).repeatForever(autoreverses: false), value: on)
            .onAppear { on = true }
    }
}
