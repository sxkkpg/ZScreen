import Foundation
import SwiftUI
import UIKit
import Network
import AVFoundation
import EasyConnKit

@MainActor
final class AppModel: ObservableObject {
    enum Mode: Equatable { case off, bike }

    @Published var settings: AppSettings { didSet { settingsChanged(from: oldValue) } }

    @Published private(set) var qr: QrData?

    @Published private(set) var mode: Mode = .off
    @Published private(set) var state: SessionState = .idle { didSet { stateChanged(from: oldValue) } }
    @Published private(set) var dash = DashInfo()
    @Published private(set) var snapshot = DashSnapshot()
    @Published private(set) var hardwareEncoder = true
    @Published private(set) var fps = 0
    @Published private(set) var kbps = 0
    @Published private(set) var phoneIP = ""
    @Published private(set) var screenCaptured = UIScreen.main.isCaptured
    @Published private(set) var logs: [String] = []
    @Published var dimmed = false
    @Published var toast: String?

    @Published private(set) var dashPreview: UIImage?

    @Published var onboarded: Bool { didSet { UserDefaults.standard.set(onboarded, forKey: "onboarded") } }
    @Published private(set) var cameraOK = AVCaptureDevice.authorizationStatus(for: .video) == .authorized
    @Published private(set) var locationOK = false
    @Published private(set) var localNetworkAsked = UserDefaults.standard.bool(forKey: "lnAsked")

    @Published var dashFps: Int { didSet { SharedSettings.store.set(dashFps, forKey: SharedSettings.Key.dashFps) } }
    @Published var dashKbps: Int { didSet { SharedSettings.store.set(dashKbps, forKey: SharedSettings.Key.dashKbps) } }
    @Published var mirrorFps: Int { didSet { SharedSettings.store.set(mirrorFps, forKey: SharedSettings.Key.mirrorFps) } }
    @Published var mirrorKbps: Int { didSet { SharedSettings.store.set(mirrorKbps, forKey: SharedSettings.Key.mirrorKbps) } }
    @Published var keyInterval: Int { didSet { SharedSettings.store.set(keyInterval, forKey: SharedSettings.Key.keyInterval) } }
    @Published var fit: String { didSet { SharedSettings.store.set(fit, forKey: SharedSettings.Key.fit) } }
    @Published var flipRotation: Bool { didSet { SharedSettings.store.set(flipRotation, forKey: SharedSettings.Key.flipRotation) } }
    @Published var bikeHost: String {
        didSet {
            let clean = Self.sanitizeHost(bikeHost)
            if clean != bikeHost { bikeHost = clean }
            SharedSettings.store.set(clean, forKey: SharedSettings.Key.bikeHost)
        }
    }
    @Published var forceSoftware: Bool {
        didSet {
            UserDefaults.standard.set(forceSoftware, forKey: "forceSoftware")
            session?.setForceSoftware(forceSoftware)
        }
    }

    let preview = DashPreviewRenderer()
    private var session: EasyConnSession?
    private let weather = WeatherProvider()
    private let mirrorLog = MirrorLogReceiver()
    private var mirrorLines = [String]()
    private var relay: MirrorRelayServer?
    @Published private(set) var mirrorOnBikeLink = false
    private let dashboard: DashboardSource
    private let location = LocationProvider()
    private var lnBrowser: NWBrowser?
    private var savedBrightness: CGFloat = 0.5
    private var frameCount = 0, byteCount = 0
    private var statsTimer: Timer?
    private var captureWatch: Timer?
    private var backgroundImage: CGImage?
    private var inBackground = false
    private let logFmt: DateFormatter = { let f = DateFormatter(); f.dateFormat = "HH:mm:ss"; return f }()

    var mirrorTabOpen = false {
        didSet {
            if mirrorTabOpen { armMirrorFallback() }
            else if !UIScreen.main.isCaptured { disarmMirrorFallback() }
        }
    }
    private var previewTask: Task<Void, Never>?
    private var lastPreviewAt = Date.distantPast
    private var mirrorArmed = false

    var isRunning: Bool { mode != .off }
    var lang: AppSettings.Language { settings.language }
    func t(_ key: L) -> String { key.text(settings.language) }

    init() {
        var s = AppSettings.load()
        if s.warnFrom == 100 && s.redFrom == 115 {
            s.warnFrom = 80
            s.redFrom = 100
            s.save()
        }
        settings = s
        SharedSettings.upgradeVideoProfile()
        dashFps = SharedSettings.dashFps
        dashKbps = SharedSettings.dashKbps
        mirrorFps = SharedSettings.mirrorFps
        mirrorKbps = SharedSettings.mirrorKbps
        keyInterval = Int(SharedSettings.keyInterval)
        fit = SharedSettings.fit.rawValue
        SharedSettings.store.set(false, forKey: SharedSettings.Key.flipRotation)
        flipRotation = false
        bikeHost = SharedSettings.bikeHost ?? ""
        forceSoftware = UserDefaults.standard.bool(forKey: "forceSoftware")
        onboarded = UserDefaults.standard.bool(forKey: "onboarded")
        let img = s.hasBackgroundImage ? BackgroundImageStore.load() : nil
        backgroundImage = img
        dashboard = DashboardSource(style: DashStyle(settings: s, image: img))

        if let legacy = UserDefaults.standard.string(forKey: "qrRaw") {
            if SecureStore.set(legacy, for: "qrRaw") { UserDefaults.standard.removeObject(forKey: "qrRaw") }
        }
        if let raw = SecureStore.string("qrRaw") ?? UserDefaults.standard.string(forKey: "qrRaw") {
            qr = QrData.parse(raw)
        }

        location.onUpdate = { [weak self] snap in
            Task { @MainActor in self?.applySnapshot(snap) }
        }
        mirrorLog.onLine = { [weak self] line in
            Task { @MainActor in
                guard let self else { return }
                let stamped = "\(self.logFmt.string(from: Date())) \(line)"
                self.mirrorLines.append(stamped)
                if self.mirrorLines.count > 300 { self.mirrorLines.removeFirst(self.mirrorLines.count - 300) }
                self.log(line)
            }
        }
        mirrorLog.start()
        weather.onChange = { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.applySnapshot(self.location.snapshot)
            }
        }
        location.onAuthorization = { [weak self] ok in Task { @MainActor in self?.locationOK = ok } }
        locationOK = location.authorized
        refreshNetwork()
        schedulePreview()

        NotificationCenter.default.addObserver(forName: UIScreen.capturedDidChangeNotification, object: nil,
                                               queue: .main) { [weak self] _ in
            Task { @MainActor in self?.captureChanged() }
        }
    }

    private func settingsChanged(from old: AppSettings) {
        settings.save()
        if old.hasBackgroundImage != settings.hasBackgroundImage {
            backgroundImage = settings.hasBackgroundImage ? BackgroundImageStore.load() : nil
        }
        dashboard.setStyle(DashStyle(settings: settings, image: backgroundImage))
        schedulePreview()
        if old.keepScreenOn != settings.keepScreenOn {
            UIApplication.shared.isIdleTimerDisabled = settings.keepScreenOn && isRunning
        }
    }

    var dashStyle: DashStyle { DashStyle(settings: settings, image: backgroundImage) }

    func schedulePreview() {
        previewTask?.cancel()
        let style = dashStyle
        let snap = Self.previewSnapshot(snapshot)
        let wantThumbs = designerOpen
        previewTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 40_000_000)
            guard !Task.isCancelled else { return }
            let (image, thumbs) = await Task.detached(priority: .userInitiated) { () -> (UIImage, [AppSettings.DashLayout: UIImage]) in
                let main = DashboardSource.previewImage(style: style, snap: snap)
                var thumbs = [AppSettings.DashLayout: UIImage]()
                for layout in AppSettings.DashLayout.allCases where wantThumbs {
                    var st = style
                    st.layout = layout
                    st.backgroundImage = nil
                    thumbs[layout] = DashboardSource.previewImage(style: st, snap: snap, size: CGSize(width: 400, height: 208))
                }
                return (main, thumbs)
            }.value
            guard !Task.isCancelled, let self else { return }
            self.dashPreview = image
            if wantThumbs { self.layoutThumbs = thumbs }
            self.lastPreviewAt = Date()
        }
    }

    static func previewSnapshot(_ live: DashSnapshot) -> DashSnapshot {
        guard !live.hasFix else { return live }
        var s = live
        s.hasFix = true
        s.speedKmh = 87
        s.heading = 48
        s.tripKm = 23.4
        s.maxKmh = 112
        s.battery = max(s.battery, 76)
        s.rideSeconds = max(s.rideSeconds, 1_560)
        if s.tripKm < 1 { s.tripKm = 23.4 }
        if s.temperature == nil { s.temperature = 31 }
        if s.altitude == nil { s.altitude = 142 }
        return s
    }

    var previewIsSample: Bool { !snapshot.hasFix }

    private func applySnapshot(_ raw: DashSnapshot) {
        var snap = raw
        if settings.showTemp {
            weather.refreshIfNeeded(near: location.coordinate)
            if let r = weather.reading {
                snap.temperature = r.temperature
                snap.weather = WeatherProvider.label(r.code, settings.language)
            }
        }
        dashboard.update(snap)
        guard !inBackground else { return }
        snapshot = snap
        if state != .streaming && Date().timeIntervalSince(lastPreviewAt) > 1 { schedulePreview() }
    }

    private var previewClip: WelcomeClip?
    @Published private(set) var hasWelcomeClip = WelcomeClip.exists

    private var clipURL: URL? { settings.welcomeClip && WelcomeClip.exists ? WelcomeClip.url : nil }

    func startIntroPreview() -> TimeInterval {
        previewClip = clipURL.flatMap { WelcomeClip(url: $0) }
        return previewClip?.duration ?? DashboardSource.introLength
    }

    func introFrame(elapsed: TimeInterval) -> UIImage {
        let style = DashStyle(settings: settings, image: backgroundImage)
        let snap = Self.previewSnapshot(snapshot)
        if let clip = previewClip {
            return DashboardSource.clipImage(clip, elapsed: elapsed, style: style, snap: snap, size: CGSize(width: 400, height: 208))
        }
        let p = min(elapsed / DashboardSource.introLength, 0.999)
        return DashboardSource.introImage(style: style, snap: snap, progress: p, size: CGSize(width: 400, height: 208))
    }

    func endIntroPreview() { previewClip = nil }

    func replayIntro() {
        if state == .streaming { dashboard.playIntro(clip: clipURL) }
    }

    func setWelcomeClip(from url: URL?) async -> Bool {
        if let url {
            let ok = await Task.detached { (try? WelcomeClip.store(from: url)) != nil }.value
            try? FileManager.default.removeItem(at: url)
            guard ok else { return false }
            settings.welcomeClip = true
        } else {
            WelcomeClip.remove()
            settings.welcomeClip = false
        }
        hasWelcomeClip = WelcomeClip.exists
        return true
    }

    private var stateSince = Date()
    @Published private(set) var connectedAt: Date?
    @Published private(set) var layoutThumbs: [AppSettings.DashLayout: UIImage] = [:]
    var designerOpen = false { didSet { if designerOpen { schedulePreview() } } }

    func statusHint(now: Date = Date()) -> String? {
        let elapsed = now.timeIntervalSince(stateSince)
        switch state {
        case .idle:
            if qr == nil && bikeHost.isEmpty { return t(.hintScanFirst) }
            if phoneIP.isEmpty { return t(.hintJoinWifi) }
            return nil
        case .probing:
            return mode == .bike && elapsed > 8 ? t(.hintProbingLong) : nil
        case .waitingForBike, .handshaking:
            return elapsed > 8 ? t(.hintWaitingLong) : nil
        case .streaming:
            return t(.hintStreaming)
        case .failed:
            return nil
        }
    }

    private func stateChanged(from old: SessionState) {
        guard old != state else { return }
        stateSince = Date()
        switch state {
        case .streaming:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            if settings.showIntro { dashboard.playIntro(clip: clipURL) }
            connectedAt = Date()
        case .failed: UINotificationFeedbackGenerator().notificationOccurred(.error)
        default: break
        }
    }

    func setBackgroundImage(_ image: UIImage?) {
        if let image, BackgroundImageStore.save(image) {
            backgroundImage = BackgroundImageStore.load()
            settings.hasBackgroundImage = true
            dashboard.setStyle(DashStyle(settings: settings, image: backgroundImage))
        } else {
            BackgroundImageStore.remove()
            backgroundImage = nil
            settings.hasBackgroundImage = false
        }
    }

    func resetSettings() {
        settings = AppSettings()
        setBackgroundImage(nil)
        useRecommendedVideo()
        fit = PixelScaler.Fit.fit.rawValue; flipRotation = false; bikeHost = ""
    }

    func useRecommendedVideo() {
        typealias R = SharedSettings.Recommended
        dashFps = R.dashFps; dashKbps = R.dashKbps
        mirrorFps = R.mirrorFps; mirrorKbps = R.mirrorKbps
        keyInterval = R.keyInterval
        forceSoftware = false
        SharedSettings.store.set(R.profile, forKey: "videoProfile")
    }

    var usesRecommendedVideo: Bool {
        typealias R = SharedSettings.Recommended
        return dashFps == R.dashFps && dashKbps == R.dashKbps && mirrorFps == R.mirrorFps
            && mirrorKbps == R.mirrorKbps && keyInterval == R.keyInterval && !forceSoftware
    }

    private static func sanitizeHost(_ s: String) -> String {
        String(s.filter { $0.isNumber || $0 == "." }.prefix(15))
    }

    func requestCamera() {
        AVCaptureDevice.requestAccess(for: .video) { ok in Task { @MainActor in self.cameraOK = ok } }
    }

    func requestLocation() { location.requestAuthorization() }

    func requestLocalNetwork() {
        let b = NWBrowser(for: .bonjour(type: "_EasyConn._tcp", domain: nil), using: .tcp)
        b.stateUpdateHandler = { _ in }
        b.start(queue: .main)
        lnBrowser = b
        localNetworkAsked = true
        UserDefaults.standard.set(true, forKey: "lnAsked")
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 8_000_000_000)
            self?.lnBrowser?.cancel()
            self?.lnBrowser = nil
        }
    }

    func requestAll() {
        Task { @MainActor in
            requestLocalNetwork()
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            requestLocation()
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            requestCamera()
        }
    }

    func handleScanned(_ raw: String) {
        guard raw.count < 2048, let parsed = QrData.parse(raw) else {
            showToast(t(.qrInvalid))
            log("QR rejected (not an EasyConn pairing code)")
            return
        }
        qr = parsed
        if SecureStore.set(raw, for: "qrRaw") {
            UserDefaults.standard.removeObject(forKey: "qrRaw")
        } else {
            UserDefaults.standard.set(raw, forKey: "qrRaw")
        }
        copyPassword(toast: t(.qrSavedCopied))
        if settings.autoConnect, mode == .off, !UIScreen.main.isCaptured { startBike() }
        log("QR saved: Wi-Fi \(parsed.ssid), modelId \(parsed.modelId ?? "-")")
        if parsed.supportsP2p && !parsed.supportsAp { log(t(.wifiDirectWarn)) }
    }

    func copyPassword(toast: String? = nil) {
        guard let pwd = qr?.pwd else { return }

        UIPasteboard.general.setItems([[UIPasteboard.typeAutomatic: pwd]],
                                      options: [.expirationDate: Date().addingTimeInterval(120)])
        showToast(toast ?? t(.passwordCopied))
    }

    func openWifiSettings() {
        if let u = URL(string: "App-prefs:WIFI"), UIApplication.shared.canOpenURL(u) {
            UIApplication.shared.open(u)
        } else if let u = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(u)
        }
    }

    func refreshNetwork() {
        phoneIP = LocalNetwork.wifi()?.ip ?? ""
    }

    func showToast(_ text: String) {
        toast = text
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if self?.toast == text { self?.toast = nil }
        }
    }

    func startBike() { start(.bike) }

    private func start(_ m: Mode) {
        guard mode == .off else { return }
        if m == .bike && UIScreen.main.isCaptured {
            log("Mirror is running and owns the ports: stop the broadcast first")
            return
        }
        var cfg = SharedSettings.sessionConfig(fps: dashFps, kbps: dashKbps)
        let b = UIScreen.main.nativeBounds
        cfg.phoneScreen = (Int(b.width), Int(b.height))
        do {
            let s = try EasyConnSession(config: cfg, source: dashboard)
            s.onLog = { [weak self] line in Task { @MainActor in self?.log(line) } }
            s.onState = { [weak self] st in Task { @MainActor in self?.state = st } }
            s.onDashInfo = { [weak self] d in Task { @MainActor in self?.dash = d } }
            s.onEncoderChange = { [weak self] hw in Task { @MainActor in self?.hardwareEncoder = hw } }
            let renderer = preview
            s.onAccessUnit = { [weak self] au, key in
                renderer.enqueue(au, isKey: key)
                Task { @MainActor in self?.countFrame(au.count) }
            }
            if forceSoftware { s.setForceSoftware(true) }
            try s.start()
            session = s
            startRelay(for: s)
            mode = m
            preview.reset()
            location.start(background: true)
            UIApplication.shared.isIdleTimerDisabled = settings.keepScreenOn
            startStats()
            log("connecting to the bike (\(dashFps) fps, \(dashKbps) kbps)")
        } catch {
            state = .failed(error.localizedDescription)
            log("start failed: \(error)")
        }
    }

    func stop() {
        relay?.stop()
        relay = nil
        mirrorOnBikeLink = false
        session?.stop()
        session = nil
        mode = .off
        state = .idle
        if !mirrorArmed { location.stop() }
        statsTimer?.invalidate(); statsTimer = nil
        fps = 0; kbps = 0
        preview.reset()
        UIApplication.shared.isIdleTimerDisabled = false
        if dimmed { toggleDim() }
    }

    func resetTrip() { location.resetTrip() }

    private func countFrame(_ bytes: Int) {
        frameCount += 1
        byteCount += bytes
    }

    private func startStats() {
        statsTimer?.invalidate()
        statsTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.fps = self.frameCount
                self.kbps = self.byteCount * 8 / 1000
                self.frameCount = 0
                self.byteCount = 0
            }
        }
    }

    func toggleDim() {
        if dimmed {
            UIScreen.main.brightness = savedBrightness
        } else {
            savedBrightness = UIScreen.main.brightness
            UIScreen.main.brightness = 0
        }
        dimmed.toggle()
    }

    private func armMirrorFallback() {
        guard settings.dashWhenMirrorStops, location.authorized, qr != nil || !bikeHost.isEmpty else { return }
        mirrorArmed = true
        location.start(background: true)
        captureWatch?.invalidate()

        captureWatch = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.captureChanged() }
        }
    }

    private func disarmMirrorFallback() {
        mirrorArmed = false
        captureWatch?.invalidate(); captureWatch = nil
        if mode == .off { location.stop() }
    }

    private func startRelay(for s: EasyConnSession) {
        let fps = mirrorFps, kbps = mirrorKbps, key = Double(keyInterval)
        let server = MirrorRelayServer { [weak s] in
            guard let size = s?.videoSize() else { return nil }
            return RelayConfig(width: size.width, height: size.height, fps: fps, bitrate: kbps * 1000, keyIntervalSec: key)
        }
        server.onLog = { [weak self] line in Task { @MainActor in self?.log(line) } }
        server.onAccessUnit = { [weak s] au, isKey in s?.pushEncoded(au, key: isKey) }
        server.onClientChange = { [weak self, weak s] on in
            s?.setRelay(on)
            Task { @MainActor in self?.mirrorOnBikeLink = on }
        }
        s.onRelayKeyFrameNeeded = { [weak server] in server?.requestKeyFrame() }
        s.onRelayFrameWanted = { [weak server] in server?.requestFrame() }
        do {
            try server.start()
            relay = server
        } catch {
            log("mirror relay unavailable: \(error)")
        }
    }

    private func captureChanged() {
        let now = UIScreen.main.isCaptured
        guard now != screenCaptured else { return }
        screenCaptured = now
        if now {
            log(mode == .bike ? "screen sharing started, waiting for the mirror to join the bike link" : "screen sharing started")
        } else {
            log("screen sharing ended")
            guard mirrorArmed, settings.dashWhenMirrorStops, mode == .off else { return }
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                guard let self, self.mode == .off, !UIScreen.main.isCaptured else { return }
                self.log("switching the bike to the dashboard")
                self.startBike()
                if self.inBackground { self.session?.appDidEnterBackground() }
            }
        }
    }

    func scenePhaseChanged(_ phase: ScenePhase) {
        switch phase {
        case .active:
            inBackground = false
            refreshNetwork()
            preview.enabled = true
            session?.resumeHardware()
            if mode == .bike { session?.networkMayHaveChanged() }
            if mode != .off { startStats() }
            snapshot = location.snapshot
            if !mirrorTabOpen && !UIScreen.main.isCaptured && mode == .off { disarmMirrorFallback() }
            if settings.autoConnect, onboarded, mode == .off, qr != nil, !mirrorTabOpen, !UIScreen.main.isCaptured {
                startBike()
            }
        case .background:
            inBackground = true
            if dimmed { toggleDim() }
            preview.enabled = false
            statsTimer?.invalidate(); statsTimer = nil
            session?.appDidEnterBackground()
        default:
            break
        }
    }

    func log(_ s: String) {
        logs.append("\(logFmt.string(from: Date())) \(s)")
        if logs.count > 500 { logs.removeFirst(logs.count - 500) }
    }

    func broadcastLog() -> String {
        if let url = SharedSettings.logURL, let text = try? String(contentsOf: url), !text.isEmpty {
            return String(text.suffix(20_000))
        }
        return mirrorLines.isEmpty ? "(no Mirror log yet)" : mirrorLines.joined(separator: "\n")
    }

    var statusText: String {
        switch state {
        case .idle: return t(.stIdle)
        case .probing: return t(.stProbing)
        case .waitingForBike: return t(.stWaiting)
        case .handshaking: return t(.stHandshake)
        case .streaming: return t(.stStreaming)
        case .failed(let why):
            if why == EasyConnSession.localNetworkDenied { return t(.lnDenied) }
            return "\(t(.stFailed)): \(why)"
        }
    }

    var statusColor: Color {
        switch state {
        case .streaming: return .green
        case .failed: return .red
        case .idle: return .gray
        default: return .orange
        }
    }
}

enum BackgroundImageStore {
    private static var url: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("dash-background.jpg")
    }

    static func save(_ image: UIImage) -> Bool {
        guard let url else { return false }
        let target = CGSize(width: 800, height: 416)
        let scale = max(target.width / max(image.size.width, 1), target.height / max(image.size.height, 1))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let out = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(x: (target.width - size.width) / 2, y: (target.height - size.height) / 2,
                                  width: size.width, height: size.height))
        }
        guard let data = out.jpegData(compressionQuality: 0.85) else { return false }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return true
        } catch {
            return false
        }
    }

    static func load() -> CGImage? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)?.cgImage
    }

    static func remove() {
        if let url { try? FileManager.default.removeItem(at: url) }
    }
}
