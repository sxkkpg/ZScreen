import Foundation
import CoreGraphics
import UIKit

struct DashSnapshot: Equatable {
    var speedKmh = 0
    var hasFix = false
    var heading: Double = -1
    var tripKm: Double = 0
    var battery = -1
    var charging = false
    var maxKmh = 0
    var altitude: Double?
    var rideSeconds = 0
    var temperature: Double?
    var weather: String?
}

struct DashStyle {
    var background: CGColor
    var text: CGColor
    var secondary: CGColor
    var accent: CGColor
    var alert: CGColor
    var warn: CGColor
    var layout: AppSettings.DashLayout
    var backgroundStyle: AppSettings.BackgroundStyle
    var font: AppSettings.FontStyle
    var unit: AppSettings.SpeedUnit
    var clock24h: Bool
    var showClock, showHeading, showTrip, showMax, showBattery: Bool
    var gaugeMaxKmh: Int
    var warnFromKmh: Int
    var redFromKmh: Int
    var blink: Bool
    var redDimmed = false
    var showTemp, showRideTime, showAltitude, showAvg: Bool
    var showSpeedBar: Bool
    var showIntro: Bool
    var backgroundImage: CGImage?
    var backgroundOpacity: CGFloat
    var safeBottom: CGFloat
    var language: AppSettings.Language

    var gaugeMaxDisplay: Int { unit == .kmh ? gaugeMaxKmh : Int((Double(gaugeMaxKmh) * 0.621371).rounded()) }
    var warnFraction: Double { Double(warnFromKmh) / Double(gaugeMaxKmh) }
    var redFraction: Double { Double(redFromKmh) / Double(gaugeMaxKmh) }

    func zone(_ t: Double) -> CGColor {
        let w = warnFraction, r = redFraction
        let fadeStart = max(0, w - 0.18)
        if t <= fadeStart { return text }
        if t < w { return text.mixed(with: warn, (t - fadeStart) / max(w - fadeStart, 0.0001)) }
        if t < r { return warn.mixed(with: alert, (t - w) / max(r - w, 0.0001)) }
        return redDimmed ? (alert.copy(alpha: 0.25) ?? alert) : alert
    }

    init(settings s: AppSettings, image: CGImage?) {
        background = UIColor(hex: s.theme.background).cgColor
        text = UIColor(hex: s.theme.text).cgColor
        secondary = UIColor(hex: s.theme.secondary).cgColor
        accent = UIColor(hex: s.theme.accent).cgColor
        alert = UIColor(hex: s.theme.alert).cgColor
        warn = UIColor(hex: s.theme.warn ?? DashTheme.defaultWarn).cgColor
        layout = s.layout
        backgroundStyle = s.backgroundStyle
        font = s.fontStyle
        unit = s.unit
        clock24h = s.clock24h
        showClock = s.showClock; showHeading = s.showHeading; showTrip = s.showTrip
        showMax = s.showMax; showBattery = s.showBattery
        gaugeMaxKmh = max(s.gaugeMax, 40)
        redFromKmh = min(max(s.redFrom, 10), gaugeMaxKmh)
        warnFromKmh = min(max(s.warnFrom, 5), redFromKmh)
        blink = s.blinkNearMax
        showTemp = s.showTemp; showRideTime = s.showRideTime; showAltitude = s.showAltitude; showAvg = s.showAvg
        showSpeedBar = s.showSpeedBar
        showIntro = s.showIntro
        backgroundImage = s.hasBackgroundImage ? image : nil
        backgroundOpacity = CGFloat(s.backgroundOpacity)
        safeBottom = 0.10
        language = s.language
    }
}

extension CGColor {
    var rgba: [CGFloat] {
        let conv = converted(to: CGColorSpaceCreateDeviceRGB(), intent: .defaultIntent, options: nil) ?? self
        let comps = conv.components ?? [0, 0, 0, 1]
        if comps.count >= 4 { return Array(comps.prefix(4)) }
        if comps.count == 2 { return [comps[0], comps[0], comps[0], comps[1]] }
        return [0, 0, 0, 1]
    }

    func mixed(with other: CGColor, _ t: Double) -> CGColor {
        let k = CGFloat(min(max(t, 0), 1))
        let x = rgba, y = other.rgba
        return CGColor(red: x[0] + (y[0] - x[0]) * k, green: x[1] + (y[1] - x[1]) * k,
                       blue: x[2] + (y[2] - x[2]) * k, alpha: 1)
    }
}
