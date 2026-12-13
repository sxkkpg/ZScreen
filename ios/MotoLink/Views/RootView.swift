import SwiftUI

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.scenePhase) private var phase
    @State private var tab = 0
    @State private var splash = true

    private var accent: Color { .brand }

    var body: some View {
        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label(model.t(.tabHome), image: "i-gauge") }
                .tag(0)
            MirrorView()
                .tabItem { Label(model.t(.tabMirror), image: "i-mirror") }
                .tag(1)
            SettingsView()
                .tabItem { Label(model.t(.tabSettings), image: "i-settings") }
                .tag(2)
        }
        .tint(Color.mono)
        .preferredColorScheme(model.settings.colorScheme)
        .overlay(alignment: .bottom) {
            if let toast = model.toast { ToastView(text: toast) }
        }
        .animation(.easeInOut(duration: 0.2), value: model.toast)
        .overlay {
            if model.dimmed {
                Color.black
                    .ignoresSafeArea()
                    .overlay(Text(model.t(.tapToWake)).font(.caption).foregroundStyle(.gray.opacity(0.35)))
                    .onTapGesture { model.toggleDim() }
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: model.dimmed)
        .fullScreenCover(isPresented: Binding(get: { !model.onboarded }, set: { model.onboarded = !$0 })) {
            OnboardingView()
                .environmentObject(model)
                .tint(Color.mono)
                .preferredColorScheme(model.settings.colorScheme)
        }
        .onChange(of: tab) { t in
            model.mirrorTabOpen = (t == 1)
        }
        .overlay {
            if splash {
                SplashView(accent: .brand)
                    .transition(.opacity)
                    .task {
                        try? await Task.sleep(nanoseconds: 1_900_000_000)
                        withAnimation(.easeOut(duration: 0.35)) { splash = false }
                    }
            }
        }
        .onChange(of: phase) { p in model.scenePhaseChanged(p) }
    }
}

struct SplashView: View {
    let accent: Color
    @State private var shown = false
    @State private var start = Date()

    private static let segments = 24
    private static let sweep: TimeInterval = 1.5

    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.05, blue: 0.07).ignoresSafeArea()
            VStack(spacing: 26) {
                Image("Logo")
                    .resizable()
                    .frame(width: 104, height: 104)
                    .scaleEffect(shown ? 1 : 0.7)
                    .opacity(shown ? 1 : 0)
                Text(AppInfo.name)
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .opacity(shown ? 1 : 0)
                    .offset(y: shown ? 0 : 10)
                TimelineView(.animation) { ctx in
                    let p = min(ctx.date.timeIntervalSince(start) / Self.sweep, 1)
                    let eased = 1 - pow(1 - p, 2.2)
                    let lit = Int((eased * Double(Self.segments)).rounded())
                    HStack(alignment: .bottom, spacing: 4) {
                        ForEach(0..<Self.segments, id: \.self) { i in
                            let t = Double(i) / Double(Self.segments - 1)
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(i < lit ? Self.zone(t) : Color.white.opacity(0.10))
                                .frame(width: 7, height: 10 + 18 * t)
                        }
                    }
                }
                .frame(height: 30)
            }
        }
        .onAppear {
            start = Date()
            withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) { shown = true }
        }
    }

    private static func zone(_ t: Double) -> Color {
        if t >= 0.85 { return Color(red: 1.0, green: 0.27, blue: 0.23) }
        if t >= 0.62 { return Color(red: 1.0, green: 0.77, blue: 0.0) }
        return Color(red: 0.40, green: 0.62, blue: 1.0)
    }
}
