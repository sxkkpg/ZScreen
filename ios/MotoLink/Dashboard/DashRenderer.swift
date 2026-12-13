import Foundation
import CoreGraphics
import CoreText
import CoreVideo
import UIKit
import EasyConnKit

extension DashboardSource {
    static func drawClipFrame(_ ctx: CGContext, width w: CGFloat, height h: CGFloat, image: CGImage?, fade: Double,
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

    static func draw(_ ctx: CGContext, width w: CGFloat, height h: CGFloat,
                             snap s: DashSnapshot, style base: DashStyle, time: Date) {
        var st = base
        let over = s.hasFix && s.speedKmh >= st.redFromKmh
        if over && st.blink && Int(time.timeIntervalSince1970 * 4) % 2 == 1 { st.redDimmed = true }
        drawBackground(ctx, w, h, st)
        if let img = st.backgroundImage {
            ctx.saveGState()
            ctx.setAlpha(st.backgroundOpacity)
            ctx.draw(img, in: aspectFill(CGSize(width: img.width, height: img.height), into: CGRect(x: 0, y: 0, width: w, height: h)))
            ctx.restoreGState()
        }

        let margin: CGFloat = 0.04
        let fit = 1 - margin * 2
        ctx.saveGState()
        ctx.translateBy(x: w * margin, y: h * margin * 0.5)
        ctx.scaleBy(x: fit, y: fit)
        defer { ctx.restoreGState() }

        let bottom = h * st.safeBottom
        let info = infoLines(s, st)
        let stripH = info.isEmpty ? 0 : (h - bottom) * 0.12
        let area = CGRect(x: 0, y: bottom + stripH, width: w, height: h - bottom - stripH)
        if !info.isEmpty { infoStrip(ctx, CGRect(x: 0, y: bottom, width: w, height: stripH), info, st) }
        let speed = displaySpeed(s.speedKmh, st.unit)
        let gaugeFraction = s.hasFix ? Double(s.speedKmh) / Double(st.gaugeMaxKmh) : 0
        let speedColor = st.text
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

    static func infoLines(_ s: DashSnapshot, _ st: DashStyle) -> [(String, CGColor)] {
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
        if st.showAvg && s.rideSeconds >= 60 {
            let avg = s.tripKm / (Double(s.rideSeconds) / 3600)
            out.append(("\(L.dashAvg.text(lang)) \(displaySpeed(Int(avg.rounded()), st.unit))", st.secondary))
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


    static func barRect(_ layout: AppSettings.DashLayout, _ a: CGRect) -> CGRect {
        let w = a.width, h = a.height
        switch layout {
        case .classic: return CGRect(x: a.minX + w * 0.05, y: a.minY + h * 0.90, width: w * 0.90, height: h * 0.055)
        case .bigSpeed: return CGRect(x: a.minX + w * 0.15, y: a.minY + h * 0.08, width: w * 0.70, height: h * 0.05)
        case .minimal, .arc, .sport, .ring, .digital, .column: return CGRect(x: a.minX + w * 0.20, y: a.minY + h * 0.03, width: w * 0.60, height: h * 0.045)
        }
    }

    static func infoStrip(_ ctx: CGContext, _ r: CGRect, _ items: [(String, CGColor)], _ st: DashStyle) {
        let gap = r.width * 0.035
        var size = r.height * 0.62
        func widths(_ fs: CGFloat) -> [CGFloat] { items.map { textWidth($0.0, size: fs, font: st.font, weight: .semibold) } }
        var ws = widths(size)
        var total = ws.reduce(0, +) + gap * CGFloat(max(items.count - 1, 0))
        let limit = r.width * 0.96
        if total > limit {
            size *= limit / total
            ws = widths(size)
            total = ws.reduce(0, +) + gap * CGFloat(max(items.count - 1, 0))
        }
        ctx.setFillColor(st.secondary.copy(alpha: 0.18) ?? st.secondary)
        ctx.fill(CGRect(x: r.minX + r.width * 0.02, y: r.maxY - 1.5, width: r.width * 0.96, height: 1.5))
        var x = r.midX - total / 2
        let y = r.minY + (r.height - size * 0.72) / 2
        for (i, item) in items.enumerated() {
            text(ctx, item.0, size: size, color: item.1, x: x, y: y, font: st.font, weight: .semibold)
            x += ws[i] + gap
        }
    }

    static func speedBar(_ ctx: CGContext, _ r: CGRect, fraction: Double, style st: DashStyle, over: Bool) {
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

    static func drawIntro(_ ctx: CGContext, width w: CGFloat, height h: CGFloat, progress p: Double,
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

    static func drawBackground(_ ctx: CGContext, _ w: CGFloat, _ h: CGFloat, _ st: DashStyle) {
        let full = CGRect(x: 0, y: 0, width: w, height: h)
        ctx.setFillColor(st.background)
        ctx.fill(full)
        let space = CGColorSpaceCreateDeviceRGB()
        switch st.backgroundStyle {
        case .solid:
            break
        case .gradient:
            let top = st.background.mixed(with: st.secondary, 0.14)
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
            ctx.setFillColor(st.background.mixed(with: st.text, 0.05))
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

    static func easeInOut(_ x: Double) -> Double {
        let t = min(max(x, 0), 1)
        return t < 0.5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2
    }

    static func displaySpeed(_ kmh: Int, _ unit: AppSettings.SpeedUnit) -> Int {
        unit == .kmh ? kmh : Int((Double(kmh) * 0.621371).rounded())
    }

    static let fmt24: DateFormatter = { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f }()
    static let fmt12: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "h:mm"; f.locale = Locale(identifier: "en_US_POSIX"); return f
    }()

    static func clock(_ t: Date, _ h24: Bool) -> String {
        (h24 ? fmt24 : fmt12).string(from: t)
    }

    static func heading(_ deg: Double) -> String {
        guard deg >= 0 else { return "—" }
        let names = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        return "\(names[Int((deg + 22.5) / 45) % 8]) \(Int(deg))°"
    }

    static func aspectFill(_ src: CGSize, into r: CGRect) -> CGRect {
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

    static func line(_ s: String, size: CGFloat, color: CGColor, font: AppSettings.FontStyle,
                             weight: UIFont.Weight) -> CTLine {
        let f = uiFont(font, size: size, weight: weight)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: f,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
        ]
        return CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
    }

    static func textWidth(_ s: String, size: CGFloat, font: AppSettings.FontStyle, weight: UIFont.Weight) -> CGFloat {
        let l = line(s, size: size, color: UIColor.white.cgColor, font: font, weight: weight)
        return CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil))
    }

    static func text(_ ctx: CGContext, _ s: String, size: CGFloat, color: CGColor, x: CGFloat, y: CGFloat,
                             font: AppSettings.FontStyle, weight: UIFont.Weight) {
        ctx.textPosition = CGPoint(x: x, y: y)
        CTLineDraw(line(s, size: size, color: color, font: font, weight: weight), ctx)
    }
}
