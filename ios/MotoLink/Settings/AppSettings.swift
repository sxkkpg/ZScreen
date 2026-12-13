import Foundation
import SwiftUI

struct AppSettings: Codable, Equatable {
    enum Appearance: String, Codable, CaseIterable { case system, dark, light }
    enum Language: String, Codable, CaseIterable { case system, th, en }
    enum SpeedUnit: String, Codable, CaseIterable { case kmh, mph }
    enum DashLayout: String, Codable, CaseIterable { case classic, bigSpeed, minimal, arc, sport }
    enum BackgroundStyle: String, Codable, CaseIterable { case solid, gradient, glow, carbon, grid }
    enum FontStyle: String, Codable, CaseIterable { case standard, rounded, mono, condensed }

    var appearance: Appearance = .system
    var language: Language = .system
    var appAccentHex = "#F7931E"

    var theme = DashTheme.presets[0]
    var layout: DashLayout = .sport
    var backgroundStyle: BackgroundStyle = .glow
    var customThemes: [DashTheme] = []
    var fontStyle: FontStyle = .rounded
    var unit: SpeedUnit = .kmh
    var clock24h = true
    var showClock = true
    var showHeading = true
    var showTrip = true
    var showMax = true
    var showBattery = true
    var speedAlert = 0
    var showSpeedBar = true
    var showIntro = true
    var backgroundOpacity = 0.35
    var hasBackgroundImage = false
    var safeBottom = 0.14

    var autoConnect = true
    var keepScreenOn = false
    var dashWhenMirrorStops = true

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = AppSettings()
        appearance = (try? c.decode(Appearance.self, forKey: .appearance)) ?? d.appearance
        language = (try? c.decode(Language.self, forKey: .language)) ?? d.language
        appAccentHex = (try? c.decode(String.self, forKey: .appAccentHex)) ?? d.appAccentHex
        theme = (try? c.decode(DashTheme.self, forKey: .theme)) ?? d.theme
        layout = (try? c.decode(DashLayout.self, forKey: .layout)) ?? d.layout
        backgroundStyle = (try? c.decode(BackgroundStyle.self, forKey: .backgroundStyle)) ?? d.backgroundStyle
        customThemes = (try? c.decode([DashTheme].self, forKey: .customThemes)) ?? d.customThemes
        fontStyle = (try? c.decode(FontStyle.self, forKey: .fontStyle)) ?? d.fontStyle
        unit = (try? c.decode(SpeedUnit.self, forKey: .unit)) ?? d.unit
        clock24h = (try? c.decode(Bool.self, forKey: .clock24h)) ?? d.clock24h
        showClock = (try? c.decode(Bool.self, forKey: .showClock)) ?? d.showClock
        showHeading = (try? c.decode(Bool.self, forKey: .showHeading)) ?? d.showHeading
        showTrip = (try? c.decode(Bool.self, forKey: .showTrip)) ?? d.showTrip
        showMax = (try? c.decode(Bool.self, forKey: .showMax)) ?? d.showMax
        showBattery = (try? c.decode(Bool.self, forKey: .showBattery)) ?? d.showBattery
        speedAlert = (try? c.decode(Int.self, forKey: .speedAlert)) ?? d.speedAlert
        showSpeedBar = (try? c.decode(Bool.self, forKey: .showSpeedBar)) ?? d.showSpeedBar
        showIntro = (try? c.decode(Bool.self, forKey: .showIntro)) ?? d.showIntro
        backgroundOpacity = (try? c.decode(Double.self, forKey: .backgroundOpacity)) ?? d.backgroundOpacity
        hasBackgroundImage = (try? c.decode(Bool.self, forKey: .hasBackgroundImage)) ?? d.hasBackgroundImage
        safeBottom = (try? c.decode(Double.self, forKey: .safeBottom)) ?? d.safeBottom
        autoConnect = (try? c.decode(Bool.self, forKey: .autoConnect)) ?? d.autoConnect
        keepScreenOn = (try? c.decode(Bool.self, forKey: .keepScreenOn)) ?? d.keepScreenOn
        dashWhenMirrorStops = (try? c.decode(Bool.self, forKey: .dashWhenMirrorStops)) ?? d.dashWhenMirrorStops
    }

    static func load() -> AppSettings {
        guard let data = UserDefaults.standard.data(forKey: "settings.v1"),
              let s = try? JSONDecoder().decode(AppSettings.self, from: data) else { return AppSettings() }
        return s
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) { UserDefaults.standard.set(data, forKey: "settings.v1") }
    }

    var colorScheme: ColorScheme? {
        switch appearance {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

struct DashTheme: Codable, Equatable, Identifiable {
    var id: String
    var background: String
    var text: String
    var secondary: String
    var accent: String
    var alert: String
    var name: String?

    var title: String { name ?? id.capitalized }

    static let presets: [DashTheme] = [
        DashTheme(id: "amber", background: "#0A0C0F", text: "#FFFFFF", secondary: "#9AA1AC", accent: "#F7931E", alert: "#FF4D3D"),
        DashTheme(id: "ocean", background: "#06121C", text: "#F2F8FF", secondary: "#8FA7BD", accent: "#2FA8FF", alert: "#FF5A4F"),
        DashTheme(id: "lime", background: "#0B0F08", text: "#F4FFE8", secondary: "#97A58A", accent: "#A6E22E", alert: "#FF5544"),
        DashTheme(id: "racing", background: "#100607", text: "#FFFFFF", secondary: "#B39A9C", accent: "#FF2D3B", alert: "#FFD400"),
        DashTheme(id: "mono", background: "#000000", text: "#FFFFFF", secondary: "#8C8C8C", accent: "#FFFFFF", alert: "#FF453A"),
        DashTheme(id: "neon", background: "#05060F", text: "#EFFFFF", secondary: "#7F8FB0", accent: "#00E5FF", alert: "#FF2BD6"),
        DashTheme(id: "carbon", background: "#121315", text: "#F5F5F5", secondary: "#8A8F98", accent: "#E10600", alert: "#FFC300"),
        DashTheme(id: "gold", background: "#0D0B07", text: "#FFF8E7", secondary: "#A89C80", accent: "#FFC83D", alert: "#FF4D3D"),
        DashTheme(id: "sunset", background: "#140A12", text: "#FFF1EA", secondary: "#B99AA6", accent: "#FF7A45", alert: "#FF2E63"),
        DashTheme(id: "emerald", background: "#03100A", text: "#EAFFF3", secondary: "#86A898", accent: "#2EE88A", alert: "#FF4F4F"),
        DashTheme(id: "arctic", background: "#04101A", text: "#F4FBFF", secondary: "#8BA3B8", accent: "#7FD4FF", alert: "#FF6A3D"),
        DashTheme(id: "violet", background: "#0B0714", text: "#F6F0FF", secondary: "#9D90B5", accent: "#A66BFF", alert: "#FF4FA3"),
        DashTheme(id: "day", background: "#F3F4F6", text: "#0B0D10", secondary: "#5B6270", accent: "#D9480F", alert: "#D7263D"),
    ]

    static let community: [DashTheme] = [
        DashTheme(id: "nord", background: "#242933", text: "#ECEFF4", secondary: "#81A1C1", accent: "#88C0D0", alert: "#BF616A", name: "Nord"),
        DashTheme(id: "dracula", background: "#21222C", text: "#F8F8F2", secondary: "#6272A4", accent: "#BD93F9", alert: "#FF5555", name: "Dracula"),
        DashTheme(id: "catppuccin", background: "#181825", text: "#CDD6F4", secondary: "#A6ADC8", accent: "#FAB387", alert: "#F38BA8", name: "Catppuccin"),
        DashTheme(id: "tokyonight", background: "#16161E", text: "#C0CAF5", secondary: "#9AA5CE", accent: "#7AA2F7", alert: "#F7768E", name: "Tokyo Night"),
        DashTheme(id: "gruvbox", background: "#1D2021", text: "#EBDBB2", secondary: "#A89984", accent: "#FE8019", alert: "#FB4934", name: "Gruvbox"),
        DashTheme(id: "rosepine", background: "#191724", text: "#E0DEF4", secondary: "#908CAA", accent: "#EBBCBA", alert: "#EB6F92", name: "Rosé Pine"),
        DashTheme(id: "onedark", background: "#21252B", text: "#ABB2BF", secondary: "#7F848E", accent: "#61AFEF", alert: "#E06C75", name: "One Dark"),
    ]
}
