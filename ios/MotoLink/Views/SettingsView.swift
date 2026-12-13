import SwiftUI
import EasyConnKit

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @State private var scanning = false

    var body: some View {
        NavigationStack {
            Form {
                bike
                connection
                app
                permissions
                support
                Section {
                    NavigationLink { AdvancedSettingsView() } label: {
                        IconLabel(title: model.t(.advanced), icon: "i-sliders", color: Tone.advanced)
                    }
                } footer: {
                    Text("\(AppInfo.name) \(AppInfo.version)")
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
            }
            .navigationTitle(model.t(.tabSettings))
            .fullScreenCover(isPresented: $scanning) {
                QRScannerView { code in
                    scanning = false
                    model.handleScanned(code)
                }
                .environmentObject(model)
            }
        }
    }

    private var connection: some View {
        Section {
            Button { scanning = true } label: {
                IconLabel(title: model.qr == nil ? model.t(.scanQR) : model.t(.rescan), icon: "i-qr", color: Tone.connection)
            }
            .foregroundStyle(.primary)
            if let qr = model.qr {
                LabeledContent {
                    Text(qr.ssid).foregroundStyle(.secondary)
                } label: {
                    IconLabel(title: model.t(.bikeWifi), icon: "i-wifi", color: Tone.connection)
                }
                Button { model.copyPassword() } label: {
                    IconLabel(title: model.t(.copyPassword), icon: "i-copy", color: Tone.connection)
                }
                .foregroundStyle(.primary)
            }
            Toggle(isOn: $model.settings.autoConnect) {
                IconLabel(title: model.t(.autoConnect), icon: "i-bolt", color: Tone.connection)
            }
            Toggle(isOn: $model.settings.keepScreenOn) {
                IconLabel(title: model.t(.keepScreenOn), icon: "i-sun", color: Tone.connection)
            }
        } header: {
            Text(model.t(.connection))
        } footer: {
            Text(model.t(.connectionHint))
        }
    }

    private var bike: some View {
        Section {
            NavigationLink { DashDesignView() } label: {
                IconLabel(title: model.t(.dashSection), icon: "i-gauge", color: Tone.bike)
            }
            Picker(selection: $model.fit) {
                Text(model.t(.fitFit)).tag(PixelScaler.Fit.fit.rawValue)
                Text(model.t(.fitFill)).tag(PixelScaler.Fit.fill.rawValue)
            } label: {
                IconLabel(title: model.t(.mirrorPicture), icon: "i-mirror", color: Tone.bike)
            }
            Toggle(isOn: $model.flipRotation) {
                IconLabel(title: model.t(.flipRotation), icon: "i-reset", color: Tone.bike)
            }
            Toggle(isOn: $model.settings.dashWhenMirrorStops) {
                IconLabel(title: model.t(.mirrorFallback), icon: "i-lock", color: Tone.bike)
            }
        } header: {
            Text(model.t(.bikeSection))
        } footer: {
            Text(model.t(.mirrorRotateHint))
        }
    }

    private var app: some View {
        Section(model.t(.appSection)) {
            Picker(selection: $model.settings.appearance) {
                Text(model.t(.appearanceSystem)).tag(AppSettings.Appearance.system)
                Text(model.t(.appearanceDark)).tag(AppSettings.Appearance.dark)
                Text(model.t(.appearanceLight)).tag(AppSettings.Appearance.light)
            } label: {
                IconLabel(title: model.t(.appearance), icon: "i-contrast", color: Tone.app)
            }
            Picker(selection: $model.settings.language) {
                Text(model.t(.languageSystem)).tag(AppSettings.Language.system)
                Text("ไทย").tag(AppSettings.Language.th)
                Text("English").tag(AppSettings.Language.en)
            } label: {
                IconLabel(title: model.t(.language), icon: "i-language", color: Tone.app)
            }
        }
    }

    private var permissions: some View {
        Section {
            PermissionRow(title: model.t(.permCamera), ok: model.cameraOK, allowTitle: model.t(.allow)) { model.requestCamera() }
            PermissionRow(title: model.t(.permLocation), ok: model.locationOK, allowTitle: model.t(.allow)) { model.requestLocation() }
            PermissionRow(title: model.t(.permNetwork), ok: model.localNetworkAsked, allowTitle: model.t(.allow)) { model.requestLocalNetwork() }
            Button(model.t(.openAppSettings)) {
                if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
            }
        } header: {
            Text(model.t(.permissions))
        } footer: {
            Text(model.t(.permissionsHint))
        }
    }

    private var support: some View {
        Section(model.t(.support)) {
            NavigationLink { HelpView() } label: {
                IconLabel(title: model.t(.helpTitle), icon: "i-help", color: Tone.support)
            }
            Button { model.onboarded = false } label: {
                IconLabel(title: model.t(.showOnboarding), icon: "i-sparkle", color: Tone.support)
            }
            .foregroundStyle(.primary)
            NavigationLink { AboutView() } label: {
                IconLabel(title: model.t(.about), icon: "i-info", color: Tone.support)
            }
        }
    }
}

struct AdvancedSettingsView: View {
    @EnvironmentObject var model: AppModel
    @State private var confirmReset = false

    var body: some View {
        Form {
            Section {
                if model.usesRecommendedVideo {
                    Label(model.t(.recommendedActive), image: "i-check-circle")
                        .foregroundStyle(.green)
                } else {
                    Button { model.useRecommendedVideo() } label: {
                        IconLabel(title: model.t(.recommendedVideo), icon: "i-wand", color: Tone.advanced)
                    }
                    .foregroundStyle(.primary)
                }
            } footer: {
                Text(model.t(.advancedHint))
            }

            Section {
                Stepper("\(model.t(.dashFps)): \(model.dashFps)", value: $model.dashFps, in: 5...30, step: 5)
                Stepper("\(model.t(.dashKbps)): \(model.dashKbps)", value: $model.dashKbps, in: 400...3000, step: 200)
                Stepper("\(model.t(.mirrorFps)): \(model.mirrorFps)", value: $model.mirrorFps, in: 10...30, step: 5)
                Stepper("\(model.t(.mirrorKbps)): \(model.mirrorKbps)", value: $model.mirrorKbps, in: 800...4000, step: 250)
                Stepper("\(model.t(.keyframe)): \(model.keyInterval)", value: $model.keyInterval, in: 1...4)
                Toggle(model.t(.forceSoftware), isOn: $model.forceSoftware)
            } header: {
                Text(model.t(.video))
            } footer: {
                Text(model.t(.videoHint))
            }

            Section(model.t(.connection)) {
                LabeledContent {
                    TextField(model.t(.bikeIPPlaceholder), text: $model.bikeHost)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                } label: {
                    IconLabel(title: model.t(.bikeIP), icon: "i-network", color: Tone.advanced)
                }
                NavigationLink { LogView() } label: {
                    IconLabel(title: model.t(.log), icon: "i-log", color: Tone.advanced)
                }
            }

            Section {
                Button(role: .destructive) { confirmReset = true } label: {
                    IconLabel(title: model.t(.resetSettings), icon: "i-reset", color: .red)
                }
            }
        }
        .navigationTitle(model.t(.advanced))
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(model.t(.resetConfirm), isPresented: $confirmReset, titleVisibility: .visible) {
            Button(model.t(.resetSettings), role: .destructive) { model.resetSettings() }
        }
    }
}
