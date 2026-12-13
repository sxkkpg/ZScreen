import ReplayKit
import QuartzCore
import CoreMedia
import ImageIO
import EasyConnKit

final class SampleHandler: RPBroadcastSampleHandler {
    private enum Route { case deciding, relay, standalone }

    private let lock = NSLock()
    private var route = Route.deciding
    private var session: EasyConnSession?
    private var relay: MirrorRelayClient?
    private var encoder: H264Encoder?
    private var scaler: PixelScaler?
    private var flip = false
    private var fit: PixelScaler.Fit = .fit

    private let encodeQ = DispatchQueue(label: "zscreen.mirror.encode")
    private let logger = MirrorLogSender()
    private var stopped = false
    private var keepAlive: DispatchSourceTimer?
    private var lastScaled: CVPixelBuffer?
    private var lastEncodeAt: CFTimeInterval = 0
    private var wanted = false
    private var fresh = false
    private var relayInterval: CFTimeInterval = 1.0 / 25

    private var minFrameInterval: CFTimeInterval = 1.0 / 15
    private var lastFrameAt: CFTimeInterval = 0

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        flip = SharedSettings.flipRotation
        fit = SharedSettings.fit
        minFrameInterval = 0.95 / Double(max(SharedSettings.mirrorFps, 1))
        lastFrameAt = 0
        if let url = SharedSettings.logURL { try? FileManager.default.removeItem(at: url) }
        lock.lock(); stopped = false; lock.unlock()

        log("mirror started, looking for the ZScreen app")
        tryRelay(attempt: 1)
    }

    private func log(_ line: String) {
        SharedSettings.appendBroadcastLog(line)
        logger.send("[MIRROR] " + line)
    }

    private func tryRelay(attempt: Int) {
        lock.lock(); let isStopped = stopped; lock.unlock()
        guard !isStopped else { return }
        let client = MirrorRelayClient()
        lock.lock(); relay = client; lock.unlock()
        client.connect { [weak self] cfg in
            guard let self else { return }
            if let cfg {
                self.startRelay(client, cfg)
            } else if attempt < 5 {
                client.close()
                DispatchQueue.global().asyncAfter(deadline: .now() + 1) { self.tryRelay(attempt: attempt + 1) }
            } else {
                client.close()
                self.log("the ZScreen app is not connected to the bike; mirror connects on its own")
                self.startStandalone()
            }
        }
    }

    private func startRelay(_ client: MirrorRelayClient, _ cfg: RelayConfig) {
        do {
            let enc = try H264Encoder(width: cfg.width, height: cfg.height, fps: cfg.fps,
                                      bitrate: cfg.bitrate, keyIntervalSec: cfg.keyIntervalSec)
            enc.onAccessUnit = { [weak client] au, key in client?.send(au, key: key) }
            client.onKeyFrameRequest = { [weak self] in self?.encodeQ.async { self?.encoder?.requestKeyFrame() } }
            client.onFrameRequest = { [weak self] in
                self?.encodeQ.async {
                    self?.wanted = true
                    self?.sendIfWanted()
                }
            }
            client.onClosed = { [weak self] in
                self?.finishBroadcastWithError(NSError(domain: "ZScreen", code: 2, userInfo: [
                    NSLocalizedDescriptionKey: "ZScreen หยุดเชื่อมต่อกับจอรถแล้ว",
                ]))
            }
            let sc = PixelScaler(width: cfg.width, height: cfg.height, fit: fit)
            encodeQ.sync { encoder = enc }
            lock.lock()
            scaler = sc
            route = .relay
            lock.unlock()
            minFrameInterval = 0.8 / Double(max(cfg.fps, 1))
            encodeQ.sync { relayInterval = 0.9 / Double(max(cfg.fps, 1)) }
            startKeepAlive()
            log("mirror joined the app's bike link \(cfg.width)x\(cfg.height)@\(cfg.fps)")
        } catch {
            log("relay encoder failed: \(error)")
            client.close()
            startStandalone()
        }
    }

    private func startStandalone() {
        lock.lock(); let isStopped = stopped; lock.unlock()
        guard !isStopped else { return }
        let cfg = SharedSettings.sessionConfig(fps: SharedSettings.mirrorFps, kbps: SharedSettings.mirrorKbps)
        do {
            let s = try EasyConnSession(externalFramesWith: cfg)
            s.onLog = { [weak self] in self?.log($0) }
            s.onState = { [weak self] st in
                self?.log("state: \(st)")
                if case .failed(let why) = st {
                    self?.finishBroadcastWithError(NSError(domain: "ZScreen", code: 3, userInfo: [
                        NSLocalizedDescriptionKey: "ส่งภาพขึ้นจอรถไม่ได้: \(why) ลองเปิดแอป ZScreen กดเชื่อมต่อให้ขึ้น LIVE แล้วเริ่มแชร์จอใหม่",
                    ]))
                }
            }
            s.onCaptureSize = { [weak self] w, h in
                guard let self else { return }
                let sc = PixelScaler(width: w, height: h, fit: self.fit)
                self.lock.lock(); self.scaler = sc; self.lock.unlock()
            }
            try s.start()
            lock.lock()
            session = s
            route = .standalone
            lock.unlock()
            log("mirror started on its own \(cfg.fps) fps \(cfg.bitrate / 1000) kbps")
        } catch {
            finishBroadcastWithError(NSError(domain: "ZScreen", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "เชื่อมต่อจอรถไม่ได้ ลองเปิดแอป ZScreen แล้วกดเชื่อมต่อก่อน จากนั้นค่อยเริ่ม Mirror",
            ]))
        }
    }

    private func startKeepAlive() {
        let t = DispatchSource.makeTimerSource(queue: encodeQ)
        t.schedule(deadline: .now() + 0.05, repeating: 0.05, leeway: .milliseconds(10))
        t.setEventHandler { [weak self] in
            guard let self else { return }
            if CACurrentMediaTime() - self.lastEncodeAt >= 1.0 { self.wanted = true }
            self.sendIfWanted()
        }
        t.resume()
        keepAlive = t
    }

    private func sendIfWanted() {
        guard wanted, let pb = lastScaled else { return }
        let since = CACurrentMediaTime() - lastEncodeAt
        guard since >= relayInterval || fresh else { return }
        guard since >= relayInterval * 0.5 else { return }
        wanted = false
        fresh = false
        encode(pb)
    }

    private func encode(_ pb: CVPixelBuffer) {
        guard let enc = encoder else { return }
        let now = CACurrentMediaTime()
        lastEncodeAt = now
        _ = enc.encode(pb, pts: CMTime(seconds: now, preferredTimescale: 600))
    }

    override func broadcastFinished() {
        lock.lock()
        stopped = true
        let s = session, r = relay
        session = nil
        relay = nil
        scaler = nil
        route = .deciding
        lock.unlock()
        r?.onClosed = nil
        r?.close()
        s?.stop()
        encodeQ.sync {
            keepAlive?.cancel()
            keepAlive = nil
            encoder?.invalidate()
            encoder = nil
            lastScaled = nil
        }
        log("mirror stopped")
        logger.close()
    }

    override func broadcastPaused() {}
    override func broadcastResumed() {}

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video else { return }
        let now = CACurrentMediaTime()
        guard now - lastFrameAt >= minFrameInterval, let pb = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lock.lock()
        let route = self.route, scaler = self.scaler, session = self.session
        lock.unlock()
        guard route != .deciding, let scaler else { return }
        guard let out = autoreleasepool(invoking: { scaler.scale(pb, rotate: rotation(for: sampleBuffer)) }) else { return }
        lastFrameAt = now
        switch route {
        case .relay:
            encodeQ.async {
                self.lastScaled = out
                self.fresh = true
                self.sendIfWanted()
            }
        case .standalone:
            session?.pushFrame(out)
        case .deciding:
            break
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
