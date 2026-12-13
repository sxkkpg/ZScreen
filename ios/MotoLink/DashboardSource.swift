import Foundation
import CoreGraphics
import CoreText
import CoreVideo
import UIKit
import EasyConnKit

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
    var showTemp, showRideTime, showAltitude: Bool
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
        if t >= redFraction - 0.0001 { return alert }
        if t >= warnFraction - 0.0001 { return warn }
        return accent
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
        showTemp = s.showTemp; showRideTime = s.showRideTime; showAltitude = s.showAltitude
        showSpeedBar = s.showSpeedBar
        showIntro = s.showIntro
        backgroundImage = s.hasBackgroundImage ? image : nil
        backgroundOpacity = CGFloat(s.backgroundOpacity)
        safeBottom = 0.10
        language = s.language
    }
}

final class DashboardSource: FrameSource {
    private let lock = NSLock()
    private var snap = DashSnapshot()
    private var style: DashStyle
    private var styleVersion = 0
    private var lastKey = ""
    private var introStart: Date?
    private var introDuration = DashboardSource.introLength
    private var clip: WelcomeClip?

    static let introLength: TimeInterval = 2.6
    static let clipFade: TimeInterval = 0.5

    init(style: DashStyle) { self.style = style }

    func playIntro(clip url: URL? = nil) {
        let c = url.flatMap { WelcomeClip(url: $0) }
        lock.lock()
        clip = c
        introDuration = c.map { $0.duration } ?? Self.introLength
        introStart = Date()
        lock.unlock()
    }

    private func introState(at time: Date) -> (progress: Double, elapsed: TimeInterval, clip: WelcomeClip?, duration: TimeInterval)? {
        lock.lock(); defer { lock.unlock() }
        guard let start = introStart else { return nil }
        let elapsed = time.timeIntervalSince(start)
        let t = elapsed / introDuration
        if t >= 1 || t < 0 {
            introStart = nil
            clip = nil
            return nil
        }
        return (t, elapsed, clip, introDuration)
    }

    func update(_ s: DashSnapshot) {
        lock.lock(); snap = s; lock.unlock()
    }

    func setStyle(_ st: DashStyle) {
        lock.lock(); style = st; styleVersion += 1; lock.unlock()
    }

    private func current() -> (DashSnapshot, DashStyle, Int) {
        lock.lock(); defer { lock.unlock() }
        return (snap, style, styleVersion)
    }

    func needsRender(at time: Date) -> Bool {
        if introState(at: time) != nil { return true }
        let (s, st, v) = current()
        return key(s, st, v, time) != lastKey
    }

    func render(into pb: CVPixelBuffer, at time: Date) {
        let (s, st, v) = current()
        let intro = introState(at: time)
        lastKey = intro == nil ? key(s, st, v, time) : "intro"
        guard let (ctx, _) = makeBGRAContext(pb) else { return }
        defer { CVPixelBufferUnlockBaseAddress(pb, []) }
        let w = CGFloat(CVPixelBufferGetWidth(pb)), h = CGFloat(CVPixelBufferGetHeight(pb))
        if let intro, let clip = intro.clip {
            let fade = max(0, (intro.elapsed - (intro.duration - Self.clipFade)) / Self.clipFade)
            Self.drawClipFrame(ctx, width: w, height: h, image: clip.image(at: intro.elapsed), fade: fade, snap: s, style: st, time: time)
        } else if let intro {
            Self.drawIntro(ctx, width: w, height: h, progress: intro.progress, snap: s, style: st, time: time)
        } else {
            Self.draw(ctx, width: w, height: h, snap: s, style: st, time: time)
        }
    }

    static func clipImage(_ clip: WelcomeClip, elapsed: TimeInterval, style: DashStyle, snap: DashSnapshot,
                          size: CGSize = CGSize(width: 800, height: 416)) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let fade = max(0, (elapsed - (clip.duration - clipFade)) / clipFade)
        let frame = clip.image(at: elapsed)
        return UIGraphicsImageRenderer(size: size, format: format).image { r in
            let ctx = r.cgContext
            ctx.translateBy(x: 0, y: size.height)
            ctx.scaleBy(x: 1, y: -1)
            drawClipFrame(ctx, width: size.width, height: size.height, image: frame, fade: fade, snap: snap, style: style, time: Date())
        }
    }

    private static func drawClipFrame(_ ctx: CGContext, width w: CGFloat, height h: CGFloat, image: CGImage?, fade: Double,
                                      snap: DashSnapshot, style: DashStyle, time: Date) {
        if fade > 0 { draw(ctx, width: w, height: h, snap: snap, style: style, time: time) }
        ctx.saveGState()
        ctx.setAlpha(CGFloat(1 - min(fade, 1)))
        ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        if let image {
            let iw = CGFloat(image.width), ih = CGFloat(image.height)
            let scale = max(w / iw, h / ih)
            let dw = iw * scale, dh = ih * scale
            ctx.interpolationQuality = .medium
            ctx.draw(image, in: CGRect(x: (w - dw) / 2, y: (h - dh) / 2, width: dw, height: dh))
        }
        ctx.restoreGState()
    }

    static func introImage(style: DashStyle, snap: DashSnapshot, progress: Double,
                           size: CGSize = CGSize(width: 800, height: 416)) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { r in
            let ctx = r.cgContext
            ctx.translateBy(x: 0, y: size.height)
            ctx.scaleBy(x: 1, y: -1)
            drawIntro(ctx, width: size.width, height: size.height, progress: progress, snap: snap, style: style, time: Date())
        }
    }

    static func previewImage(style: DashStyle, snap: DashSnapshot, size: CGSize = CGSize(width: 800, height: 416)) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { r in
            let ctx = r.cgContext
            ctx.translateBy(x: 0, y: size.height)
            ctx.scaleBy(x: 1, y: -1)
            draw(ctx, width: size.width, height: size.height, snap: snap, style: style, time: Date())
        }
    }

    private func key(_ s: DashSnapshot, _ st: DashStyle, _ v: Int, _ time: Date) -> String {
        let sector = s.heading < 0 ? -1 : Int((s.heading + 22.5) / 45) % 8
        let minute = Int(time.timeIntervalSince1970 / 60)
        let red = st.blink && s.hasFix && s.speedKmh >= st.redFromKmh
        let phase = red ? Int(time.timeIntervalSince1970 * 4) % 2 : -1
        let temp = s.temperature.map { Int($0.rounded()) } ?? -999
        let alt = s.altitude.map { Int($0 / 5) } ?? -1
        return "\(v)|\(s.speedKmh)|\(s.hasFix)|\(sector)|\(Int(s.tripKm * 10))|\(s.battery)|\(s.charging)|\(s.maxKmh)|\(minute)|\(phase)|\(temp)|\(s.weather ?? "")|\(alt)|\(s.rideSeconds / 60)"
    }

    private static func draw(_ ctx: CGContext, width w: CGFloat, height h: CGFloat,
                             snap s: DashSnapshot, style st: DashStyle, time: Date) {
        drawBackground(ctx, w, h, st)
        if let img = st.backgroundImage {
            ctx.saveGState()
            ctx.setAlpha(st.backgroundOpacity)
            ctx.draw(img, in: aspectFill(CGSize(width: img.width, height: img.height), into: CGRect(x: 0, y: 0, width: w, height: h)))
            ctx.restoreGState()
        }

        let bottom = h * st.safeBottom
        let area = CGRect(x: 0, y: bottom, width: w, height: h - bottom)
        let speed = displaySpeed(s.speedKmh, st.unit)
        let gaugeFraction = s.hasFix ? Double(s.speedKmh) / Double(st.gaugeMaxKmh) : 0
        let over = s.hasFix && s.speedKmh >= st.redFromKmh
        let speedColor = !s.hasFix ? st.text : (over ? st.alert : (s.speedKmh >= st.warnFromKmh ? st.warn : st.text))
        let speedText = s.hasFix ? "\(speed)" : "--"
        let unitText = st.unit == .kmh ? "km/h" : "mph"

        switch st.layout {
        case .classic:
            drawClassic(ctx, area, s, st, time, speedText, unitText, speedColor)
        case .bigSpeed:
            drawBig(ctx, area, s, st, time, speedText, unitText, speedColor)
        case .minimal:
            drawMinimal(ctx, area, st, time, speedText, unitText, speedColor)
        case .arc:
            let fraction = gaugeFraction
            drawArc(ctx, area, s, st, time, speedText, unitText, speedColor, fraction: fraction, over: over)
        case .sport:
            let fraction = gaugeFraction
            drawSport(ctx, area, s, st, time, speedText, unitText, speedColor, fraction: fraction, over: over)
        case .ring:
            let fraction = gaugeFraction
            drawRing(ctx, area, s, st, time, speedText, unitText, speedColor, fraction: fraction, over: over)
        case .digital:
            let fraction = gaugeFraction
            drawDigital(ctx, area, s, st, time, s.hasFix ? speed : -1, unitText, speedColor, fraction: fraction, over: over)
        case .column:
            let fraction = gaugeFraction
            drawColumn(ctx, area, s, st, time, speedText, unitText, speedColor, fraction: fraction, over: over)
        }

        let ownGauge = [.arc, .sport, .ring, .digital, .column].contains(st.layout)
        if st.showSpeedBar && !ownGauge && (s.hasFix || st.layout != .classic) {
            let fraction = gaugeFraction
            speedBar(ctx, barRect(st.layout, area), fraction: fraction, style: st, over: over)
        }

        if over && st.blink && Int(time.timeIntervalSince1970 * 4) % 2 == 0 {
            let frame = CGRect(x: 6, y: bottom + 6, width: w - 12, height: h - bottom - 12)
            ctx.setStrokeColor(st.alert)
            ctx.setLineWidth(10)
            ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 18, cornerHeight: 18, transform: nil))
            ctx.strokePath()
        }
        if !s.hasFix {
            let msg = L.dashWaitGPS.text(st.language)
            let size = area.height * 0.07
            switch st.layout {
            case .arc, .ring:
                let mw = textWidth(msg, size: size, font: st.font, weight: .semibold)
                text(ctx, msg, size: size, color: st.accent, x: area.midX - mw / 2, y: area.minY + area.height * 0.10,
                     font: st.font, weight: .semibold)
            case .sport, .digital, .column:
                text(ctx, msg, size: size, color: st.accent, x: area.minX + area.width * 0.04, y: area.minY + area.height * 0.02,
                     font: st.font, weight: .semibold)
            default:
                text(ctx, msg, size: size, color: st.accent, x: area.minX + area.width * 0.04, y: area.maxY - area.height * 0.11,
                     font: st.font, weight: .semibold)
            }
        }
    }

    private static func drawClassic(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
                                    _ speed: String, _ unit: String, _ color: CGColor) {
        let h = a.height, w = a.width
        text(ctx, speed, size: h * 0.56, color: color, x: w * 0.05, y: a.minY + h * 0.22, font: st.font, weight: .heavy)
        text(ctx, unit, size: h * 0.10, color: st.secondary, x: w * 0.06, y: a.minY + h * 0.08, font: st.font, weight: .semibold)

        ctx.setFillColor(st.accent.copy(alpha: 0.6) ?? st.accent)
        ctx.fill(CGRect(x: w * 0.56, y: a.minY + h * 0.10, width: 3, height: h * 0.78))

        let col = w * 0.60
        var y = a.minY + h * 0.70
        if st.showClock {
            text(ctx, clock(time, st.clock24h), size: h * 0.22, color: st.text, x: col, y: y, font: st.font, weight: .bold)
            y -= h * 0.20
        }
        if st.showHeading {
            text(ctx, heading(s.heading), size: h * 0.14, color: st.accent, x: col, y: y, font: st.font, weight: .bold)
            y -= h * 0.15
        }
        for line in infoLines(s, st) {
            text(ctx, line.0, size: h * 0.085, color: line.1, x: col, y: y, font: st.font, weight: .semibold)
            y -= h * 0.11
        }
    }

    private static func drawBig(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
                                _ speed: String, _ unit: String, _ color: CGColor) {
        let h = a.height, w = a.width
        let size = h * 0.70
        let sw = textWidth(speed, size: size, font: st.font, weight: .heavy)
        text(ctx, speed, size: size, color: color, x: (w - sw) / 2 - w * 0.04, y: a.minY + h * 0.24, font: st.font, weight: .heavy)
        text(ctx, unit, size: h * 0.09, color: st.secondary, x: (w + sw) / 2 - w * 0.02, y: a.minY + h * 0.26, font: st.font, weight: .semibold)

        var parts = [String]()
        if st.showClock { parts.append(clock(time, st.clock24h)) }
        if st.showHeading { parts.append(heading(s.heading)) }
        parts.append(contentsOf: infoLines(s, st).map { $0.0 })
        let row = parts.joined(separator: "   ")
        let rs = h * 0.085
        let rw = textWidth(row, size: rs, font: st.font, weight: .semibold)
        text(ctx, row, size: rs, color: st.text, x: max(w * 0.03, (w - rw) / 2), y: a.maxY - h * 0.13, font: st.font, weight: .semibold)
        if !st.showSpeedBar {
            ctx.setFillColor(st.accent)
            ctx.fill(CGRect(x: w * 0.30, y: a.minY + h * 0.12, width: w * 0.40, height: 4))
        }
    }

    private static func drawMinimal(_ ctx: CGContext, _ a: CGRect, _ st: DashStyle, _ time: Date,
                                    _ speed: String, _ unit: String, _ color: CGColor) {
        let h = a.height, w = a.width
        let size = h * 0.62
        let sw = textWidth(speed, size: size, font: st.font, weight: .bold)
        text(ctx, speed, size: size, color: color, x: (w - sw) / 2, y: a.minY + h * 0.26, font: st.font, weight: .bold)
        let uw = textWidth(unit, size: h * 0.08, font: st.font, weight: .medium)
        text(ctx, unit, size: h * 0.08, color: st.secondary, x: (w - uw) / 2, y: a.minY + h * 0.12, font: st.font, weight: .medium)
        if st.showClock {
            let c = clock(time, st.clock24h)
            let cw = textWidth(c, size: h * 0.09, font: st.font, weight: .semibold)
            text(ctx, c, size: h * 0.09, color: st.secondary, x: w - cw - w * 0.04, y: a.maxY - h * 0.13, font: st.font, weight: .semibold)
        }
    }

    private static func infoLines(_ s: DashSnapshot, _ st: DashStyle) -> [(String, CGColor)] {
        var out = [(String, CGColor)]()
        let lang = st.language
        if st.showTemp, let temp = s.temperature {
            var label = "\(Int(temp.rounded()))°C"
            if let w = s.weather, !w.isEmpty { label += " \(w)" }
            out.append((label, st.text))
        }
        if st.showTrip {
            let dist = st.unit == .kmh ? s.tripKm : s.tripKm * 0.621371
            out.append((String(format: "%@ %.1f %@", L.dashTrip.text(lang), dist, st.unit == .kmh ? "km" : "mi"), st.secondary))
        }
        if st.showMax {
            out.append(("\(L.dashMax.text(lang)) \(displaySpeed(s.maxKmh, st.unit))", st.secondary))
        }
        if st.showRideTime && s.rideSeconds > 0 {
            let m = s.rideSeconds / 60
            out.append((String(format: "%@ %d:%02d", L.dashRideTime.text(lang), m / 60, m % 60), st.secondary))
        }
        if st.showAltitude, let alt = s.altitude {
            let value = st.unit == .kmh ? "\(Int(alt.rounded())) m" : "\(Int((alt * 3.28084).rounded())) ft"
            out.append(("\(L.dashAltitude.text(lang)) \(value)", st.secondary))
        }
        if st.showBattery && s.battery >= 0 {
            let label = "\(L.dashBattery.text(lang)) \(s.battery)%\(s.charging ? " ϟ" : "")"
            out.append((label, s.battery <= 20 && !s.charging ? st.alert : st.secondary))
        }
        return out
    }


    private static func barRect(_ layout: AppSettings.DashLayout, _ a: CGRect) -> CGRect {
        let w = a.width, h = a.height
        switch layout {
        case .classic: return CGRect(x: a.minX + w * 0.05, y: a.minY + h * 0.90, width: w * 0.90, height: h * 0.055)
        case .bigSpeed: return CGRect(x: a.minX + w * 0.15, y: a.minY + h * 0.08, width: w * 0.70, height: h * 0.05)
        case .minimal, .arc, .sport, .ring, .digital, .column: return CGRect(x: a.minX + w * 0.20, y: a.minY + h * 0.03, width: w * 0.60, height: h * 0.045)
        }
    }

    private static func speedBar(_ ctx: CGContext, _ r: CGRect, fraction: Double, style st: DashStyle, over: Bool) {
        let count = 24
        let gap = max(2, r.width * 0.006)
        let segW = (r.width - gap * CGFloat(count - 1)) / CGFloat(count)
        let lit = Int((min(max(fraction, 0), 1) * Double(count)).rounded())
        let unlit = st.secondary.copy(alpha: 0.18) ?? st.secondary
        for i in 0..<count {
            let seg = CGRect(x: r.minX + CGFloat(i) * (segW + gap), y: r.minY, width: segW, height: r.height)
            ctx.setFillColor(i < lit ? st.zone(Double(i + 1) / Double(count)) : unlit)
            ctx.addPath(CGPath(roundedRect: seg, cornerWidth: min(segW, r.height) * 0.3,
                               cornerHeight: min(segW, r.height) * 0.3, transform: nil))
            ctx.fillPath()
        }
    }

    private static func drawIntro(_ ctx: CGContext, width w: CGFloat, height h: CGFloat, progress p: Double,
                                  snap s: DashSnapshot, style st: DashStyle, time: Date) {
        let fadeStart = 0.78
        if p >= fadeStart {
            draw(ctx, width: w, height: h, snap: s, style: st, time: time)
        }
        let veil = p < fadeStart ? 1.0 : 1.0 - (p - fadeStart) / (1 - fadeStart)
        ctx.saveGState()
        ctx.setAlpha(CGFloat(veil))
        drawBackground(ctx, w, h, st)

        let sweep: Double
        if p < 0.38 { sweep = easeInOut(p / 0.38) }
        else if p < 0.46 { sweep = 1 }
        else if p < 0.74 { sweep = 1 - easeInOut((p - 0.46) / 0.28) }
        else { sweep = 0 }

        let bottom = h * st.safeBottom
        let a = CGRect(x: 0, y: bottom, width: w, height: h - bottom)
        let value = Int((sweep * Double(st.gaugeMaxDisplay)).rounded())
        let numSize = a.height * 0.42
        let num = "\(value)"
        let nw = textWidth(num, size: numSize, font: st.font, weight: .heavy)
        text(ctx, num, size: numSize, color: st.text, x: (w - nw) / 2, y: a.minY + a.height * 0.40, font: st.font, weight: .heavy)

        speedBar(ctx, CGRect(x: w * 0.10, y: a.minY + a.height * 0.26, width: w * 0.80, height: a.height * 0.07),
                 fraction: sweep, style: st, over: false)

        let unitAlpha = CGFloat(min(1, p / 0.25))
        let unitText = st.unit == .kmh ? "km/h" : "mph"
        let us = a.height * 0.08
        let uw = textWidth(unitText, size: us, font: st.font, weight: .semibold)
        text(ctx, unitText, size: us, color: st.secondary.copy(alpha: unitAlpha) ?? st.secondary,
             x: (w - uw) / 2, y: a.minY + a.height * 0.84, font: st.font, weight: .semibold)
        ctx.restoreGState()
    }

    private static func drawBackground(_ ctx: CGContext, _ w: CGFloat, _ h: CGFloat, _ st: DashStyle) {
        let full = CGRect(x: 0, y: 0, width: w, height: h)
        ctx.setFillColor(st.background)
        ctx.fill(full)
        let space = CGColorSpaceCreateDeviceRGB()
        switch st.backgroundStyle {
        case .solid:
            break
        case .gradient:
            let top = mix(st.background, st.secondary, 0.14)
            if let g = CGGradient(colorsSpace: space, colors: [st.background, top] as CFArray, locations: [0, 1]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h), options: [])
            }
        case .glow:
            let glow = st.accent.copy(alpha: 0.20) ?? st.accent
            let clear = st.accent.copy(alpha: 0) ?? st.accent
            if let g = CGGradient(colorsSpace: space, colors: [glow, clear] as CFArray, locations: [0, 1]) {
                let c = CGPoint(x: w / 2, y: h * 0.2)
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: max(w, h) * 0.7, options: [])
            }
        case .carbon:
            let cell: CGFloat = 6
            ctx.setFillColor(mix(st.background, st.text, 0.05))
            var y: CGFloat = 0
            var row = 0
            while y < h {
                var x: CGFloat = row % 2 == 0 ? 0 : cell
                while x < w {
                    ctx.fill(CGRect(x: x, y: y, width: cell, height: cell))
                    x += cell * 2
                }
                y += cell
                row += 1
            }
        case .grid:
            ctx.setStrokeColor(st.accent.copy(alpha: 0.08) ?? st.accent)
            ctx.setLineWidth(1)
            var x: CGFloat = 0
            while x <= w { ctx.move(to: CGPoint(x: x, y: 0)); ctx.addLine(to: CGPoint(x: x, y: h)); x += 32 }
            var y: CGFloat = 0
            while y <= h { ctx.move(to: CGPoint(x: 0, y: y)); ctx.addLine(to: CGPoint(x: w, y: y)); y += 32 }
            ctx.strokePath()
        }
    }

    private static func rgba(_ c: CGColor) -> [CGFloat] {
        let conv = c.converted(to: CGColorSpaceCreateDeviceRGB(), intent: .defaultIntent, options: nil) ?? c
        let comps = conv.components ?? [0, 0, 0, 1]
        if comps.count >= 4 { return Array(comps.prefix(4)) }
        if comps.count == 2 { return [comps[0], comps[0], comps[0], comps[1]] }
        return [0, 0, 0, 1]
    }

    private static func mix(_ a: CGColor, _ b: CGColor, _ t: CGFloat) -> CGColor {
        let x = rgba(a), y = rgba(b)
        return CGColor(red: x[0] + (y[0] - x[0]) * t, green: x[1] + (y[1] - x[1]) * t,
                       blue: x[2] + (y[2] - x[2]) * t, alpha: 1)
    }

    private static func drawArc(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
                                _ speed: String, _ unit: String, _ color: CGColor, fraction: Double, over: Bool) {
        let w = a.width, h = a.height
        let c = CGPoint(x: a.midX, y: a.minY + h * 0.30)
        let r = min(w * 0.40, h * 0.62)
        let start = 205.0, end = -25.0
        let ticks = 40
        let unlit = st.secondary.copy(alpha: 0.25) ?? st.secondary
        ctx.setLineCap(.round)
        for i in 0...ticks {
            let t = Double(i) / Double(ticks)
            let ang = (start + (end - start) * t) * .pi / 180
            let major = i % 5 == 0
            let len = r * (major ? 0.14 : 0.08)
            let outer = CGPoint(x: c.x + CGFloat(cos(ang)) * r, y: c.y + CGFloat(sin(ang)) * r)
            let inner = CGPoint(x: c.x + CGFloat(cos(ang)) * (r - len), y: c.y + CGFloat(sin(ang)) * (r - len))
            let lit = fraction > 0 && t <= fraction + 0.0001
            ctx.setStrokeColor(lit ? st.zone(t) : (t >= st.redFraction ? (st.alert.copy(alpha: 0.35) ?? unlit) : unlit))
            ctx.setLineWidth(major ? 6 : 3.5)
            ctx.move(to: inner)
            ctx.addLine(to: outer)
            ctx.strokePath()
            if major {
                let label = "\(Int((t * Double(st.gaugeMaxDisplay)).rounded()))"
                let ls = h * 0.05
                let lw = textWidth(label, size: ls, font: st.font, weight: .semibold)
                let lr = r * 0.72
                let lp = CGPoint(x: c.x + CGFloat(cos(ang)) * lr, y: c.y + CGFloat(sin(ang)) * lr)
                text(ctx, label, size: ls, color: st.secondary, x: lp.x - lw / 2, y: lp.y - ls * 0.35, font: st.font, weight: .semibold)
            }
        }
        let ns = h * 0.30
        let nw = textWidth(speed, size: ns, font: st.font, weight: .heavy)
        text(ctx, speed, size: ns, color: color, x: c.x - nw / 2, y: c.y + h * 0.04, font: st.font, weight: .heavy)
        let us = h * 0.065
        let uw = textWidth(unit, size: us, font: st.font, weight: .semibold)
        text(ctx, unit, size: us, color: st.secondary, x: c.x - uw / 2, y: c.y - h * 0.06, font: st.font, weight: .semibold)

        var ly = a.minY + h * 0.78
        if st.showClock {
            text(ctx, clock(time, st.clock24h), size: h * 0.13, color: st.text, x: a.minX + w * 0.03, y: ly, font: st.font, weight: .bold)
            ly -= h * 0.12
        }
        if st.showHeading {
            text(ctx, heading(s.heading), size: h * 0.08, color: st.accent, x: a.minX + w * 0.03, y: ly, font: st.font, weight: .bold)
        }
        var ry = a.minY + h * 0.80
        for line in infoLines(s, st) {
            let ls = h * 0.06
            let lw = textWidth(line.0, size: ls, font: st.font, weight: .semibold)
            text(ctx, line.0, size: ls, color: line.1, x: a.maxX - w * 0.03 - lw, y: ry, font: st.font, weight: .semibold)
            ry -= h * 0.09
        }
    }

    private static func drawSport(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
                                  _ speed: String, _ unit: String, _ color: CGColor, fraction: Double, over: Bool) {
        let w = a.width, h = a.height
        let count = 32
        let bar = CGRect(x: a.minX + w * 0.04, y: a.minY + h * 0.74, width: w * 0.92, height: h * 0.20)
        let gap: CGFloat = 4
        let segW = (bar.width - gap * CGFloat(count - 1)) / CGFloat(count)
        let lit = Int((min(max(fraction, 0), 1) * Double(count)).rounded())
        let unlit = st.secondary.copy(alpha: 0.18) ?? st.secondary
        for i in 0..<count {
            let t = CGFloat(i) / CGFloat(count - 1)
            let segH = bar.height * (0.35 + 0.65 * t)
            let rect = CGRect(x: bar.minX + CGFloat(i) * (segW + gap), y: bar.minY, width: segW, height: segH)
            ctx.setFillColor(i < lit ? st.zone(Double(i + 1) / Double(count)) : unlit)
            ctx.fill(rect)
        }
        ctx.setFillColor(st.accent.copy(alpha: 0.5) ?? st.accent)
        ctx.fill(CGRect(x: bar.minX, y: bar.minY - 6, width: bar.width, height: 2))

        let ns = h * 0.50
        let nw = textWidth(speed, size: ns, font: st.font, weight: .heavy)
        text(ctx, speed, size: ns, color: color, x: a.maxX - w * 0.05 - nw, y: a.minY + h * 0.16, font: st.font, weight: .heavy)
        let us = h * 0.08
        let uw = textWidth(unit, size: us, font: st.font, weight: .semibold)
        text(ctx, unit, size: us, color: st.secondary, x: a.maxX - w * 0.05 - uw, y: a.minY + h * 0.05, font: st.font, weight: .semibold)

        var y = a.minY + h * 0.52
        let col = a.minX + w * 0.04
        if st.showClock {
            text(ctx, clock(time, st.clock24h), size: h * 0.15, color: st.text, x: col, y: y, font: st.font, weight: .bold)
            y -= h * 0.13
        }
        if st.showHeading {
            text(ctx, heading(s.heading), size: h * 0.08, color: st.accent, x: col, y: y, font: st.font, weight: .bold)
            y -= h * 0.10
        }
        for line in infoLines(s, st) {
            text(ctx, line.0, size: h * 0.06, color: line.1, x: col, y: y, font: st.font, weight: .semibold)
            y -= h * 0.08
        }
    }

    private static func drawRing(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
                                 _ speed: String, _ unit: String, _ color: CGColor, fraction: Double, over: Bool) {
        let w = a.width, h = a.height
        let c = CGPoint(x: a.midX, y: a.minY + h * 0.48)
        let radius = min(h * 0.42, w * 0.30)
        let lineW = h * 0.07
        let start = CGFloat(225.0 * .pi / 180)
        let sweep = CGFloat(270.0 * .pi / 180)
        let f = CGFloat(min(max(fraction, 0), 1))

        ctx.setLineCap(.round)
        ctx.setLineWidth(lineW)
        ctx.setStrokeColor(st.secondary.copy(alpha: 0.18) ?? st.secondary)
        ctx.addArc(center: c, radius: radius, startAngle: start, endAngle: start - sweep, clockwise: true)
        ctx.strokePath()

        let warnF = CGFloat(st.warnFraction), redF = CGFloat(st.redFraction)
        for (from, to, col) in [(CGFloat(0), min(f, warnF), st.accent), (warnF, min(f, redF), st.warn), (redF, f, st.alert)] where to > from {
            ctx.setStrokeColor(col)
            ctx.addArc(center: c, radius: radius, startAngle: start - sweep * from, endAngle: start - sweep * to, clockwise: true)
            ctx.strokePath()
        }

        let ns = h * 0.30
        let nw = textWidth(speed, size: ns, font: st.font, weight: .heavy)
        text(ctx, speed, size: ns, color: color, x: c.x - nw / 2, y: c.y - h * 0.07, font: st.font, weight: .heavy)
        let us = h * 0.065
        let uw = textWidth(unit, size: us, font: st.font, weight: .semibold)
        text(ctx, unit, size: us, color: st.secondary, x: c.x - uw / 2, y: c.y - h * 0.18, font: st.font, weight: .semibold)

        var ly = a.maxY - h * 0.16
        if st.showClock {
            text(ctx, clock(time, st.clock24h), size: h * 0.12, color: st.text, x: a.minX + w * 0.03, y: ly, font: st.font, weight: .bold)
            ly -= h * 0.11
        }
        if st.showHeading {
            text(ctx, heading(s.heading), size: h * 0.075, color: st.accent, x: a.minX + w * 0.03, y: ly, font: st.font, weight: .bold)
        }
        var ry = a.maxY - h * 0.14
        for line in infoLines(s, st) {
            let ls = h * 0.06
            let lw = textWidth(line.0, size: ls, font: st.font, weight: .semibold)
            text(ctx, line.0, size: ls, color: line.1, x: a.maxX - w * 0.03 - lw, y: ry, font: st.font, weight: .semibold)
            ry -= h * 0.09
        }
    }

    private static let segmentMap: [Character: String] = [
        "0": "abcdef", "1": "bc", "2": "abdeg", "3": "abcdg", "4": "bcfg",
        "5": "acdfg", "6": "acdefg", "7": "abc", "8": "abcdefg", "9": "abcdfg", "-": "g",
    ]

    private static func sevenSegment(_ ctx: CGContext, _ ch: Character, _ r: CGRect, lit: CGColor, ghost: CGColor) {
        let t = r.width * 0.2
        let g = t * 0.18
        let skew = r.height * 0.08
        let on = segmentMap[ch] ?? ""
        let hh = r.height / 2
        func shift(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x + skew * (p.y - r.minY) / r.height, y: p.y) }
        func hseg(_ y: CGFloat) -> [CGPoint] {
            let x0 = r.minX + t / 2 + g, x1 = r.maxX - t / 2 - g
            return [CGPoint(x: x0, y: y), CGPoint(x: x0 + t / 2, y: y + t / 2), CGPoint(x: x1 - t / 2, y: y + t / 2),
                    CGPoint(x: x1, y: y), CGPoint(x: x1 - t / 2, y: y - t / 2), CGPoint(x: x0 + t / 2, y: y - t / 2)]
        }
        func vseg(_ x: CGFloat, _ y0: CGFloat, _ y1: CGFloat) -> [CGPoint] {
            let a = y0 + g, b = y1 - g
            return [CGPoint(x: x, y: a), CGPoint(x: x + t / 2, y: a + t / 2), CGPoint(x: x + t / 2, y: b - t / 2),
                    CGPoint(x: x, y: b), CGPoint(x: x - t / 2, y: b - t / 2), CGPoint(x: x - t / 2, y: a + t / 2)]
        }
        let top = r.maxY - t / 2, mid = r.minY + hh, bot = r.minY + t / 2
        let left = r.minX + t / 2, right = r.maxX - t / 2
        let segs: [(Character, [CGPoint])] = [
            ("a", hseg(top)), ("g", hseg(mid)), ("d", hseg(bot)),
            ("f", vseg(left, mid, top)), ("b", vseg(right, mid, top)),
            ("e", vseg(left, bot, mid)), ("c", vseg(right, bot, mid)),
        ]
        for (name, pts) in segs {
            ctx.setFillColor(on.contains(name) ? lit : ghost)
            ctx.addLines(between: pts.map(shift))
            ctx.closePath()
            ctx.fillPath()
        }
    }

    private static func drawDigital(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
                                    _ speed: Int, _ unit: String, _ color: CGColor, fraction: Double, over: Bool) {
        let w = a.width, h = a.height
        let ghost = st.secondary.copy(alpha: 0.10) ?? st.secondary
        let digitH = h * 0.52
        let digitW = digitH * 0.52
        let gap = digitW * 0.22
        let total = digitW * 3 + gap * 2
        let x0 = a.maxX - w * 0.06 - total
        let y0 = a.minY + h * 0.20
        let text3: [Character] = speed < 0 ? ["-", "-", "-"] : Array(String(format: "%3d", min(speed, 999))).map { $0 == " " ? "8" : $0 }
        let blanks = speed < 0 ? 0 : 3 - String(min(speed, 999)).count
        for (i, ch) in text3.enumerated() {
            let r = CGRect(x: x0 + CGFloat(i) * (digitW + gap), y: y0, width: digitW, height: digitH)
            sevenSegment(ctx, i < blanks ? " " : ch, r, lit: color, ghost: ghost)
        }
        let us = h * 0.07
        let uw = textWidth(unit, size: us, font: st.font, weight: .semibold)
        text(ctx, unit, size: us, color: st.secondary, x: a.maxX - w * 0.06 - uw, y: a.minY + h * 0.08, font: st.font, weight: .semibold)

        speedBar(ctx, CGRect(x: a.minX + w * 0.04, y: a.minY + h * 0.84, width: w * 0.92, height: h * 0.07),
                 fraction: fraction, style: st, over: over)

        var y = a.minY + h * 0.62
        let col = a.minX + w * 0.05
        if st.showClock {
            text(ctx, clock(time, st.clock24h), size: h * 0.12, color: st.text, x: col, y: y, font: st.font, weight: .bold)
            y -= h * 0.11
        }
        if st.showHeading {
            text(ctx, heading(s.heading), size: h * 0.075, color: st.accent, x: col, y: y, font: st.font, weight: .bold)
            y -= h * 0.10
        }
        for line in infoLines(s, st) {
            text(ctx, line.0, size: h * 0.055, color: line.1, x: col, y: y, font: st.font, weight: .semibold)
            y -= h * 0.075
        }
    }

    private static func drawColumn(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
                                   _ speed: String, _ unit: String, _ color: CGColor, fraction: Double, over: Bool) {
        let w = a.width, h = a.height
        let count = 16
        let colRect = CGRect(x: a.maxX - w * 0.16, y: a.minY + h * 0.06, width: w * 0.10, height: h * 0.88)
        let gap: CGFloat = 3
        let segH = (colRect.height - gap * CGFloat(count - 1)) / CGFloat(count)
        let lit = Int((min(max(fraction, 0), 1) * Double(count)).rounded())
        let unlit = st.secondary.copy(alpha: 0.16) ?? st.secondary
        for i in 0..<count {
            let t = CGFloat(i) / CGFloat(count - 1)
            let segW = colRect.width * (0.45 + 0.55 * t)
            let r = CGRect(x: colRect.maxX - segW, y: colRect.minY + CGFloat(i) * (segH + gap), width: segW, height: segH)
            ctx.setFillColor(i < lit ? st.zone(Double(i + 1) / Double(count)) : unlit)
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: segH * 0.3, cornerHeight: segH * 0.3, transform: nil))
            ctx.fillPath()
        }
        let ls = h * 0.045
        for (frac, label) in [(0.0, "0"), (0.5, "\(st.gaugeMaxDisplay / 2)"), (1.0, "\(st.gaugeMaxDisplay)")] {
            let y = colRect.minY + CGFloat(frac) * (colRect.height - segH) + segH * 0.15
            let lw = textWidth(label, size: ls, font: st.font, weight: .semibold)
            text(ctx, label, size: ls, color: st.secondary, x: colRect.minX - w * 0.07 - lw / 2, y: y, font: st.font, weight: .semibold)
        }

        let ns = h * 0.48
        let nw = textWidth(speed, size: ns, font: st.font, weight: .heavy)
        let cx = a.minX + w * 0.40
        text(ctx, speed, size: ns, color: color, x: cx - nw / 2, y: a.minY + h * 0.34, font: st.font, weight: .heavy)
        let us = h * 0.075
        let uw = textWidth(unit, size: us, font: st.font, weight: .semibold)
        text(ctx, unit, size: us, color: st.secondary, x: cx - uw / 2, y: a.minY + h * 0.22, font: st.font, weight: .semibold)

        if st.showClock {
            text(ctx, clock(time, st.clock24h), size: h * 0.10, color: st.text, x: a.minX + w * 0.04, y: a.maxY - h * 0.13,
                 font: st.font, weight: .bold)
        }
        var x = a.minX + w * 0.04
        var items = [(String, CGColor)]()
        if st.showHeading { items.append((heading(s.heading), st.accent)) }
        items += infoLines(s, st)
        for item in items {
            let fs = h * 0.055
            text(ctx, item.0, size: fs, color: item.1, x: x, y: a.minY + h * 0.06, font: st.font, weight: .semibold)
            x += textWidth(item.0, size: fs, font: st.font, weight: .semibold) + w * 0.035
        }
    }

    private static func easeInOut(_ x: Double) -> Double {
        let t = min(max(x, 0), 1)
        return t < 0.5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2
    }

    private static func displaySpeed(_ kmh: Int, _ unit: AppSettings.SpeedUnit) -> Int {
        unit == .kmh ? kmh : Int((Double(kmh) * 0.621371).rounded())
    }

    private static let fmt24: DateFormatter = { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f }()
    private static let fmt12: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "h:mm"; f.locale = Locale(identifier: "en_US_POSIX"); return f
    }()

    private static func clock(_ t: Date, _ h24: Bool) -> String {
        (h24 ? fmt24 : fmt12).string(from: t)
    }

    private static func heading(_ deg: Double) -> String {
        guard deg >= 0 else { return "—" }
        let names = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        return "\(names[Int((deg + 22.5) / 45) % 8]) \(Int(deg))°"
    }

    private static func aspectFill(_ src: CGSize, into r: CGRect) -> CGRect {
        guard src.width > 0, src.height > 0 else { return r }
        let scale = max(r.width / src.width, r.height / src.height)
        let size = CGSize(width: src.width * scale, height: src.height * scale)
        return CGRect(x: r.midX - size.width / 2, y: r.midY - size.height / 2, width: size.width, height: size.height)
    }

    static func uiFont(_ style: AppSettings.FontStyle, size: CGFloat, weight: UIFont.Weight) -> UIFont {
        switch style {
        case .standard:
            return UIFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
        case .rounded:
            let base = UIFont.systemFont(ofSize: size, weight: weight)
            guard let d = base.fontDescriptor.withDesign(.rounded) else { return base }
            return UIFont(descriptor: d, size: size)
        case .mono:
            return UIFont.monospacedSystemFont(ofSize: size, weight: weight)
        case .condensed:
            return UIFont.systemFont(ofSize: size, weight: weight, width: .condensed)
        }
    }

    private static func line(_ s: String, size: CGFloat, color: CGColor, font: AppSettings.FontStyle,
                             weight: UIFont.Weight) -> CTLine {
        let f = uiFont(font, size: size, weight: weight)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: f,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
        ]
        return CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
    }

    private static func textWidth(_ s: String, size: CGFloat, font: AppSettings.FontStyle, weight: UIFont.Weight) -> CGFloat {
        let l = line(s, size: size, color: UIColor.white.cgColor, font: font, weight: weight)
        return CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil))
    }

    private static func text(_ ctx: CGContext, _ s: String, size: CGFloat, color: CGColor, x: CGFloat, y: CGFloat,
                             font: AppSettings.FontStyle, weight: UIFont.Weight) {
        ctx.textPosition = CGPoint(x: x, y: y)
        CTLineDraw(line(s, size: size, color: color, font: font, weight: weight), ctx)
    }
}
