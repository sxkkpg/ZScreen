import Foundation
import CoreGraphics
import CoreText
import CoreVideo
import UIKit
import EasyConnKit

extension DashboardSource {
    static func drawClassic(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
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

    static func drawBig(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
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

    static func drawMinimal(_ ctx: CGContext, _ a: CGRect, _ st: DashStyle, _ time: Date,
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

    static func drawArc(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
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

    static func drawSport(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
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

    static func drawRing(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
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

        if f > 0 {
            let steps = max(Int(f * 90), 1)
            ctx.setLineCap(.butt)
            for i in 0..<steps {
                let a0 = f * CGFloat(i) / CGFloat(steps)
                let a1 = f * CGFloat(i + 1) / CGFloat(steps)
                ctx.setStrokeColor(st.zone(Double(a1)))
                ctx.addArc(center: c, radius: radius, startAngle: start - sweep * a0, endAngle: start - sweep * min(a1 + 0.004, f), clockwise: true)
                ctx.strokePath()
            }
            ctx.setLineCap(.round)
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

    static let segmentMap: [Character: String] = [
        "0": "abcdef", "1": "bc", "2": "abdeg", "3": "abcdg", "4": "bcfg",
        "5": "acdfg", "6": "acdefg", "7": "abc", "8": "abcdefg", "9": "abcdfg", "-": "g",
    ]

    static func sevenSegment(_ ctx: CGContext, _ ch: Character, _ r: CGRect, lit: CGColor, ghost: CGColor) {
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

    static func drawDigital(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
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

    static func drawColumn(_ ctx: CGContext, _ a: CGRect, _ s: DashSnapshot, _ st: DashStyle, _ time: Date,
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
}
