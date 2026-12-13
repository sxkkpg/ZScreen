import SwiftUI

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.scenePhase) private var phase
    @State private var tab = 0
    @State private var splash = true

    private var accent: Color { .primary }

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
                SplashView(accent: .white)
                    .transition(.opacity)
                    .task {
                        try? await Task.sleep(nanoseconds: 1_100_000_000)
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
    @State private var fill: CGFloat = 0

    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.05, blue: 0.07).ignoresSafeArea()
            VStack(spacing: 22) {
                Image("Logo")
                    .resizable()
                    .frame(width: 112, height: 112)
                    .scaleEffect(shown ? 1 : 0.7)
                    .opacity(shown ? 1 : 0)
                Text(AppInfo.name)
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .opacity(shown ? 1 : 0)
                    .offset(y: shown ? 0 : 10)
                Capsule()
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 150, height: 6)
                    .overlay(alignment: .leading) {
                        Capsule().fill(accent).frame(width: 150 * fill, height: 6)
                    }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) { shown = true }
            withAnimation(.easeInOut(duration: 0.9).delay(0.1)) { fill = 1 }
        }
    }
}
