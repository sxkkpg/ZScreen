import SwiftUI
import PhotosUI

struct DashDesignView: View {
    @EnvironmentObject var model: AppModel
    @State private var photo: PhotosPickerItem?
    @State private var introStart: Date?
    @State private var introDuration: TimeInterval = DashboardSource.introLength
    @State private var movie: PhotosPickerItem?
    @State private var clipBusy = false
    @State private var clipFailed = false

    var body: some View {
        VStack(spacing: 0) {
            previewHeader
            Form {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(AppSettings.DashLayout.allCases, id: \.self) { layout in
                            layoutCard(layout)
                        }
                    }
                    .padding(.vertical, 6)
                }
            } header: {
                Text(model.t(.layout))
            } footer: {
                Text(model.t(.layoutHint))
            }

            Section {
                Stepper("\(model.t(.gaugeMax)): \(speedLabel(model.settings.gaugeMax))", value: $model.settings.gaugeMax, in: 60...250, step: 5)
                Stepper("\(model.t(.warnFrom)): \(speedLabel(model.settings.warnFrom))", value: $model.settings.warnFrom, in: 20...max(20, model.settings.redFrom), step: 5)
                Stepper("\(model.t(.redFrom)): \(speedLabel(model.settings.redFrom))", value: $model.settings.redFrom, in: min(model.settings.warnFrom, model.settings.gaugeMax)...max(model.settings.warnFrom, model.settings.gaugeMax), step: 5)
                Toggle(model.t(.blinkNearMax), isOn: $model.settings.blinkNearMax)
                ColorPicker(model.t(.colorWarn), selection: hexBinding(warnBinding), supportsOpacity: false)
            } header: {
                Text(model.t(.gaugeSection))
            } footer: {
                Text(model.t(.gaugeHint))
            }

            Section(model.t(.fields)) {
                Toggle(model.t(.fieldClock), isOn: $model.settings.showClock)
                Toggle(model.t(.fieldHeading), isOn: $model.settings.showHeading)
                Toggle(model.t(.fieldTrip), isOn: $model.settings.showTrip)
                Toggle(model.t(.fieldMax), isOn: $model.settings.showMax)
                Toggle(model.t(.fieldBattery), isOn: $model.settings.showBattery)
                Toggle(model.t(.fieldSpeedBar), isOn: $model.settings.showSpeedBar)
                Toggle(model.t(.fieldTemp), isOn: $model.settings.showTemp)
                Toggle(model.t(.fieldAvg), isOn: $model.settings.showAvg)
                Toggle(model.t(.fieldRideTime), isOn: $model.settings.showRideTime)
                Toggle(model.t(.fieldAltitude), isOn: $model.settings.showAltitude)
            }

            Section(model.t(.presets)) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(DashTheme.presets) { preset in
                            Button { pick(preset) } label: { swatch(preset) }
                                .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            Section {
                if !model.settings.customThemes.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(model.settings.customThemes) { mine in
                                Button { pick(mine) } label: { swatch(mine) }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            withAnimation { model.settings.customThemes.removeAll { $0.id == mine.id } }
                                        } label: {
                                            Label(model.t(.deleteTheme), image: "i-trash")
                                        }
                                    }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                Button {
                    withAnimation { saveCurrentTheme() }
                } label: {
                    Label(model.t(.saveTheme), image: "i-plus")
                }
                .disabled(model.settings.customThemes.count >= 12)
            } header: {
                Text(model.t(.myThemes))
            } footer: {
                Text(model.t(.myThemesHint))
            }

            Section(model.t(.dashColors)) {
                ColorPicker(model.t(.colorBackground), selection: hexBinding($model.settings.theme.background), supportsOpacity: false)
                ColorPicker(model.t(.colorText), selection: hexBinding($model.settings.theme.text), supportsOpacity: false)
                ColorPicker(model.t(.colorSecondary), selection: hexBinding($model.settings.theme.secondary), supportsOpacity: false)
                ColorPicker(model.t(.colorAccent), selection: hexBinding($model.settings.theme.accent), supportsOpacity: false)
                ColorPicker(model.t(.colorAlert), selection: hexBinding($model.settings.theme.alert), supportsOpacity: false)
            }

            Section(model.t(.styleSection)) {
                Picker(model.t(.bgStyle), selection: $model.settings.backgroundStyle) {
                    Text(model.t(.bgSolid)).tag(AppSettings.BackgroundStyle.solid)
                    Text(model.t(.bgGradient)).tag(AppSettings.BackgroundStyle.gradient)
                    Text(model.t(.bgGlow)).tag(AppSettings.BackgroundStyle.glow)
                    Text(model.t(.bgCarbon)).tag(AppSettings.BackgroundStyle.carbon)
                    Text(model.t(.bgGrid)).tag(AppSettings.BackgroundStyle.grid)
                }
                Picker(model.t(.font), selection: $model.settings.fontStyle) {
                    Text(model.t(.fontStandard)).tag(AppSettings.FontStyle.standard)
                    Text(model.t(.fontRounded)).tag(AppSettings.FontStyle.rounded)
                    Text(model.t(.fontMono)).tag(AppSettings.FontStyle.mono)
                    Text(model.t(.fontCondensed)).tag(AppSettings.FontStyle.condensed)
                }
                Picker(model.t(.unit), selection: $model.settings.unit) {
                    Text("km/h").tag(AppSettings.SpeedUnit.kmh)
                    Text("mph").tag(AppSettings.SpeedUnit.mph)
                }
                .pickerStyle(.segmented)
                Toggle(model.t(.clock24), isOn: $model.settings.clock24h)
            }

            Section {
                PhotosPicker(selection: $photo, matching: .images) {
                    Label(model.t(.choosePhoto), image: "i-picture")
                }
                if model.settings.hasBackgroundImage {
                    VStack(alignment: .leading) {
                        Text("\(model.t(.photoOpacity)): \(Int(model.settings.backgroundOpacity * 100))%")
                        Slider(value: $model.settings.backgroundOpacity, in: 0.1...1)
                    }
                    Button(model.t(.removePhoto), role: .destructive) { model.setBackgroundImage(nil) }
                }
            } header: {
                Text(model.t(.background))
            }

            Section {
                Toggle(model.t(.welcomeAnim), isOn: $model.settings.showIntro)
                if model.settings.showIntro {
                    PhotosPicker(selection: $movie, matching: .videos) {
                        Label(model.hasWelcomeClip ? model.t(.clipReplace) : model.t(.clipChoose), image: "i-play")
                    }
                    .disabled(clipBusy)
                    if model.hasWelcomeClip {
                        Toggle(model.t(.clipUse), isOn: $model.settings.welcomeClip)
                        Button(model.t(.clipRemove), role: .destructive) {
                            Task { _ = await model.setWelcomeClip(from: nil) }
                        }
                    }
                    if clipBusy { ProgressView() }
                }
            } header: {
                Text(model.t(.welcomeSection))
            } footer: {
                Text(clipFailed ? model.t(.clipFailed) : model.t(.clipHint))
            }
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .onAppear { model.designerOpen = true }
        .onDisappear { model.designerOpen = false }
        .navigationTitle(model.t(.dashSection))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: movie) { item in
            guard let item else { return }
            clipBusy = true
            clipFailed = false
            Task {
                let picked = try? await item.loadTransferable(type: PickedMovie.self)
                let ok = await model.setWelcomeClip(from: picked?.url)
                await MainActor.run {
                    clipBusy = false
                    clipFailed = picked == nil || !ok
                    movie = nil
                    if ok { playIntro() }
                }
            }
        }
        .onChange(of: model.settings.gaugeMax) { v in
            if model.settings.redFrom > v { model.settings.redFrom = v }
            if model.settings.warnFrom > model.settings.redFrom { model.settings.warnFrom = model.settings.redFrom }
        }
        .onChange(of: photo) { item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
                    await MainActor.run { model.setBackgroundImage(img) }
                }
                await MainActor.run { photo = nil }
            }
        }
    }

    private var previewHeader: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if let start = introStart {
                    TimelineView(.animation(minimumInterval: 1.0 / 24)) { ctx in
                        Image(uiImage: model.introFrame(elapsed: min(ctx.date.timeIntervalSince(start), introDuration - 0.01))).resizable()
                    }
                } else if let img = model.dashPreview {
                    Image(uiImage: img).resizable().transition(.opacity)
                } else {
                    Color.black
                }
            }
            .aspectRatio(800.0 / 416.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.primary.opacity(0.1)))
            .animation(.easeInOut(duration: 0.15), value: model.dashPreview)

            Button {
                playIntro()
            } label: {
                Icon("i-play", size: 14)
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(.black.opacity(0.55), in: Circle())
            }
            .disabled(introStart != nil)
            .padding(10)
            .accessibilityLabel(model.t(.replayIntro))
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 4)
        .background(Color(.systemGroupedBackground))
    }

    private func layoutCard(_ layout: AppSettings.DashLayout) -> some View {
        let selected = model.settings.layout == layout
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) { model.settings.layout = layout }
        } label: {
            VStack(spacing: 6) {
                Group {
                    if let img = model.layoutThumbs[layout] {
                        Image(uiImage: img).resizable()
                    } else {
                        Color(.tertiarySystemFill)
                    }
                }
                .frame(width: 150, height: 78)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(selected ? Color.brand : Color.primary.opacity(0.1), lineWidth: selected ? 3 : 1))
                Text(layoutName(layout))
                    .font(.caption.weight(selected ? .semibold : .regular))
                    .foregroundStyle(selected ? Color.brand : .primary)
            }
        }
        .buttonStyle(.plain)
    }

    private func layoutName(_ layout: AppSettings.DashLayout) -> String {
        switch layout {
        case .classic: return model.t(.layoutClassic)
        case .bigSpeed: return model.t(.layoutBig)
        case .minimal: return model.t(.layoutMinimal)
        case .arc: return model.t(.layoutArc)
        case .sport: return model.t(.layoutSport)
        case .ring: return model.t(.layoutRing)
        case .digital: return model.t(.layoutDigital)
        case .column: return model.t(.layoutColumn)
        }
    }

    private func playIntro() {
        introDuration = model.startIntroPreview()
        introStart = Date()
        model.replayIntro()
        Task {
            try? await Task.sleep(nanoseconds: UInt64(introDuration * 1_000_000_000))
            introStart = nil
            model.endIntroPreview()
        }
    }

    private func pick(_ theme: DashTheme) {
        withAnimation(.easeInOut(duration: 0.2)) { model.settings.theme = theme }
    }

    private func saveCurrentTheme() {
        var t = model.settings.theme
        t.id = "mine-" + UUID().uuidString.prefix(8).lowercased()
        t.name = "\(model.t(.myThemeName)) \(model.settings.customThemes.count + 1)"
        model.settings.customThemes.append(t)
        model.settings.theme = t
    }

    private var warnBinding: Binding<String> {
        Binding(get: { model.settings.theme.warn ?? DashTheme.defaultWarn },
                set: { model.settings.theme.warn = $0 })
    }

    private func speedLabel(_ kmh: Int) -> String {
        model.settings.unit == .kmh ? "\(kmh) km/h" : "\(Int((Double(kmh) * 0.621371).rounded())) mph"
    }

    private func swatch(_ t: DashTheme) -> some View {
        let selected = model.settings.theme == t
        return VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 10).fill(Color(hex: t.background))
                HStack(spacing: 4) {
                    Text("88").font(.system(size: 20, weight: .heavy, design: .rounded)).foregroundStyle(Color(hex: t.text))
                    RoundedRectangle(cornerRadius: 2).fill(Color(hex: t.accent)).frame(width: 4, height: 22)
                }
            }
            .frame(width: 72, height: 44)
            .overlay(RoundedRectangle(cornerRadius: 10)
                .stroke(selected ? Color.brand : Color.primary.opacity(0.1), lineWidth: selected ? 3 : 1))
            Text(t.title).font(.caption2).lineLimit(1)
        }
    }
}
