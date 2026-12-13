import ReplayKit
import QuartzCore
import CoreMedia
import ImageIO
import EasyConnKit

final class SampleHandler: RPBroadcastSampleHandler {
    private var session: EasyConnSession?
    private var scaler: PixelScaler?
    private let scalerLock = NSLock()
    private var flip = false
    private var fit: PixelScaler.Fit = .fit

    private var minFrameInterval: CFTimeInterval = 1.0 / 15
    private var lastFrameAt: CFTimeInterval = 0

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        flip = SharedSettings.flipRotation
        fit = SharedSettings.fit
        let cfg = SharedSettings.sessionConfig(fps: SharedSettings.mirrorFps, kbps: SharedSettings.mirrorKbps)
        minFrameInterval = 0.95 / Double(max(cfg.fps, 1))
        lastFrameAt = 0
        if let url = SharedSettings.logURL { try? FileManager.default.removeItem(at: url) }
        do {
            let s = try EasyConnSession(externalFramesWith: cfg)
            s.onLog = { SharedSettings.appendBroadcastLog($0) }
            s.onState = { st in SharedSettings.appendBroadcastLog("state: \(st)") }
            s.onCaptureSize = { [weak self] w, h in
                guard let self else { return }
                self.scalerLock.lock()
                self.scaler = PixelScaler(width: w, height: h, fit: self.fit)
                self.scalerLock.unlock()
            }
            session = s
            try s.start()
            SharedSettings.appendBroadcastLog("mirror started \(cfg.fps) fps \(cfg.bitrate / 1000) kbps fit=\(fit.rawValue)")
        } catch {
            finishBroadcastWithError(NSError(domain: "ZScreen", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "เริ่มการเชื่อมต่อไม่ได้: \(error.localizedDescription) — ปิดหน้า Dashboard ในแอปก่อนแล้วลองใหม่",
            ]))
        }
    }

    override func broadcastFinished() {
        session?.stop()
        session = nil
        scalerLock.lock(); scaler = nil; scalerLock.unlock()
        SharedSettings.appendBroadcastLog("mirror stopped")
    }

    override func broadcastPaused() {}
    override func broadcastResumed() {}

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video, let session else { return }
        let now = CACurrentMediaTime()
        guard now - lastFrameAt >= minFrameInterval,
              let pb = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        scalerLock.lock()
        let scaler = self.scaler
        scalerLock.unlock()
        guard let scaler else { return }
        let out = autoreleasepool { scaler.scale(pb, rotate: rotation(for: sampleBuffer)) }
        if let out {
            lastFrameAt = now
            session.pushFrame(out)
        }
    }

    private func rotation(for sample: CMSampleBuffer) -> PixelScaler.Rotation {
        guard let raw = CMGetAttachment(sample, key: RPVideoSampleOrientationKey as CFString, attachmentModeOut: nil) as? NSNumber,
              let o = CGImagePropertyOrientation(rawValue: raw.uint32Value) else { return .none }
        switch o {
        case .left, .leftMirrored: return flip ? .ccw90 : .cw90
        case .right, .rightMirrored: return flip ? .cw90 : .ccw90
        default: return .none
        }
    }
}
