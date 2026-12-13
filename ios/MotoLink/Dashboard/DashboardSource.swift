import Foundation
import CoreGraphics
import CoreText
import CoreVideo
import UIKit
import EasyConnKit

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

}
