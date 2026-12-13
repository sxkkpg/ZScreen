import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var model: AppModel

    private var allGranted: Bool { model.localNetworkAsked && model.locationOK && model.cameraOK }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(model.t(.obPermTitle))
                        .font(.largeTitle.weight(.bold))
                        .padding(.top, 36)
                    Text(model.t(.obPermBody))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 8)
                    permission("i-network", model.t(.permNetwork), model.t(.obNetDetail), ok: model.localNetworkAsked) {
                        model.requestLocalNetwork()
                    }
                    permission("i-location", model.t(.permLocation), model.t(.obLocDetail), ok: model.locationOK) {
                        model.requestLocation()
                    }
                    permission("i-camera", model.t(.permCamera), model.t(.obCamDetail), ok: model.cameraOK) {
                        model.requestCamera()
                    }
                }
                .padding(.horizontal, 20)
            }
            VStack(spacing: 10) {
                if !allGranted {
                    Button(model.t(.obAllowAll)) { model.requestAll() }
                        .buttonStyle(FilledButtonStyle(color: .brand))
                }
                Button(model.t(.obDone)) { model.onboarded = true }
                    .buttonStyle(allGranted ? AnyButtonStyle(FilledButtonStyle(color: .brand)) : AnyButtonStyle(TonalButtonStyle()))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .animation(.easeInOut(duration: 0.2), value: allGranted)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }

    private func permission(_ icon: String, _ title: String, _ detail: String, ok: Bool,
                            action: @escaping () -> Void) -> some View {
        HStack(spacing: 14) {
            Icon(icon, size: 22)
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(ok ? Color.green : Color.brand, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(detail).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            if ok {
                Icon("i-check-circle", size: 24).foregroundStyle(.green)
            } else {
                Button(model.t(.allow), action: action).font(.subheadline.weight(.semibold))
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .animation(.easeInOut(duration: 0.2), value: ok)
    }
}

struct AnyButtonStyle: ButtonStyle {
    private let make: (Configuration) -> AnyView

    init<S: ButtonStyle>(_ style: S) {
        make = { AnyView(style.makeBody(configuration: $0)) }
    }

    func makeBody(configuration: Configuration) -> some View { make(configuration) }
}
