import Foundation
import Network
import CoreVideo
import CoreMedia

public enum SessionState: Equatable {
    case idle, probing, waitingForBike, handshaking, streaming
    case failed(String)
}

public struct DashInfo: Equatable {
    public var name: String = ""
    public var channel: String = ""
    public var sdk: String = ""
    public var captureWidth = 0
    public var captureHeight = 0
    public init() {}
}

public struct SessionConfig {
    public var bikeHost: String?
    public var probePort: UInt16 = 10930
    public var dataPort: UInt16 = 10920
    public var mediaCtrlPort: UInt16 = 10921
    public var pxcPort: UInt16 = 10922

    public var requireWifi = true
    public var fps = 15
    public var bitrate = 1_500_000
    public var keyIntervalSec: Double = 2
    public var identity = PhoneIdentity()

    public var phoneScreen = (width: 1170, height: 2532)
    public var heartbeatInterval: TimeInterval = 2

    public var autoReconnect = true

    public init() {}
}

public final class EasyConnSession {
    public static let localNetworkDenied = "LOCAL_NETWORK_DENIED"

    public var onLog: ((String) -> Void)?
    public var onState: ((SessionState) -> Void)?
    public var onDashInfo: ((DashInfo) -> Void)?

    public var onCaptureSize: ((Int, Int) -> Void)?

    public var onEncoderChange: ((Bool) -> Void)?

    public var onAccessUnit: ((Data, Bool) -> Void)?
    public private(set) var state: SessionState = .idle
    public private(set) var dash = DashInfo()

    private var cfg: SessionConfig
    private let q = DispatchQueue(label: "easyconn.session")
    private let encodeQ = DispatchQueue(label: "easyconn.encode", qos: .userInitiated)
    private let keys: RsaKeys
    private var listeners = [NWListener]()
    private var peers = [ObjectIdentifier: Peer]()
    private var running = false
    private var wifi: LocalNetwork.Wifi?
    private var candidates = [String]()
    private var probeGeneration = 0

    private var trustedHost: String?
    private static let maxPeers = 8

    private var carHuid: String?
    private var channel = ""
    private var carDataPeer: Peer?

    private var encoder: VideoEncoder?

    private var forceSoftware = false
    private var source: FrameSource?
    private let external: Bool
    private var timer: DispatchSourceTimer?
    private var pool: CVPixelBufferPool?
    private var lastBuffer: CVPixelBuffer?
    private var lastPushAt = Date.distantPast
    private var lastEncodeAt = Date.distantPast
    private var pts: Int64 = 0
    private var encodeFailures = 0
    private var negW = 0, negH = 0

    private var frames = [Data]() { didSet { backlog.set(frames.count) } }
    private let backlog = AtomicCount()
    private let relayActive = AtomicCount()
    private var lastRelayKeyRequest = Date.distantPast
    public var onRelayKeyFrameNeeded: (() -> Void)?
    public var onRelayFrameWanted: (() -> Void)?
    private var sentFrames = 0
    private var awaitingKey = false
    private var lastNetworkLine = ""

    public init(config: SessionConfig = SessionConfig(), source: FrameSource = TestPatternSource()) throws {
        cfg = config
        self.source = source
        external = false
        keys = try RsaKeys()
    }

    public init(externalFramesWith config: SessionConfig) throws {
        cfg = config
        source = nil
        external = true
        keys = try RsaKeys()
    }

    public func setSource(_ s: FrameSource) { encodeQ.async { self.source = s } }

    public func start() throws {
        try q.sync {
            guard !running else { return }
            running = true
            for (port, role) in [(cfg.pxcPort, Role.pxc), (cfg.mediaCtrlPort, .media), (cfg.dataPort, .media)] {
                try listen(port: port, role: role)
            }
            refreshNetwork()
            setState(.probing)
            probeGeneration += 1
            probe(attempt: 1, generation: probeGeneration)
        }
    }

    public func stop() {
        q.sync {
            running = false
            probeGeneration += 1
            listeners.forEach { $0.cancel() }
            listeners.removeAll()
            peers.values.forEach { $0.heartbeat?.cancel(); $0.conn.cancel() }
            peers.removeAll()
            carDataPeer = nil
            trustedHost = nil
            frames.removeAll()
            sentFrames = 0
            setState(.idle)
        }
        encodeQ.sync { stopVideoLocked() }
    }

    private func refreshNetwork() {
        wifi = LocalNetwork.wifi()
        candidates = LocalNetwork.probeCandidates(explicit: cfg.bikeHost, wifi: wifi)
        let line: String
        if let w = wifi {
            line = "[NET] Wi-Fi \(w.interface) ip=\(w.ip) -> dash guess \(w.gatewayGuess); trying \(candidates)"
        } else if cfg.requireWifi {
            line = "[NET] no Wi-Fi IPv4 address: join the bike's Wi-Fi first"
        } else {
            line = ""
        }
        if !line.isEmpty && line != lastNetworkLine { log(line) }
        lastNetworkLine = line
    }

    public func networkMayHaveChanged() {
        q.async {
            guard self.running, self.peers.isEmpty else { return }
            switch self.state {
            case .probing, .idle: break
            default: return
            }
            self.probeGeneration += 1
            self.refreshNetwork()
            self.probe(attempt: 1, generation: self.probeGeneration)
        }
    }

    private func setState(_ s: SessionState) {
        guard s != state else { return }
        state = s
        onState?(s)
    }

    private func log(_ s: String) { onLog?(s) }

    private func params() -> NWParameters {
        let p = NWParameters.tcp
        p.allowLocalEndpointReuse = true
        if let tcp = p.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options {
            tcp.noDelay = true
        }
        if cfg.requireWifi { p.requiredInterfaceType = .wifi }
        return p
    }

    private func probe(attempt: Int, generation: Int) {
        guard running, generation == probeGeneration else { return }
        if candidates.isEmpty {
            if case .probing = state {} else { setState(.probing) }
            q.asyncAfter(deadline: .now() + 2) {
                guard self.running, generation == self.probeGeneration else { return }
                self.refreshNetwork()
                self.probe(attempt: attempt, generation: generation)
            }
            return
        }
        let host = candidates[(attempt - 1) % candidates.count]
        let quiet = attempt > candidates.count * 2
        if !quiet { log("[PROBE] #\(attempt) -> \(host):\(cfg.probePort)") }
        let conn = NWConnection(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: cfg.probePort)!, using: params())
        var parser = PxcFrameParser()
        var finished = false
        func finish(_ ok: Bool, _ why: String) {
            guard !finished else { return }
            finished = true
            conn.cancel()
            guard generation == probeGeneration, running else { return }
            if ok {
                trustedHost = host
                log("[PROBE] accepted by \(host) — waiting for the dash to connect back")
                if cfg.bikeHost == nil { candidates.removeAll { $0 == host }; candidates.insert(host, at: 0) }
                setState(.waitingForBike)
                scheduleConnectBackWatchdog(generation: generation)
                return
            }
            if !quiet { log("[PROBE] \(host): \(why)") }

            if why.contains("-65570") || why.contains("PolicyDenied") || why.contains("policy denied") {
                log("[PROBE] blocked by iOS Local Network permission")
                setState(.failed(EasyConnSession.localNetworkDenied))
                return
            }
            let roundDone = attempt % candidates.count == 0
            if attempt >= candidates.count * 2 && !cfg.autoReconnect {
                setState(.failed("No dash answered on :\(cfg.probePort). Is the phone on the bike's Wi-Fi, with the dash on its QR / projection screen?"))
                return
            }
            if roundDone && attempt >= candidates.count * 2 {
                if attempt == candidates.count * 2 { log("[PROBE] no answer yet — retrying every 3 s") }
                if case .probing = state {} else { setState(.probing) }
                q.asyncAfter(deadline: .now() + 3) {
                    self.refreshNetwork()
                    self.probe(attempt: attempt + 1, generation: generation)
                }
            } else {
                q.asyncAfter(deadline: .now() + 0.4) { self.probe(attempt: attempt + 1, generation: generation) }
            }
        }
        conn.stateUpdateHandler = { [weak self] st in
            guard let self else { return }
            switch st {
            case .ready:
                conn.send(content: PxcFrame(cmd: PxcCmd.mdnsRespond, payload: self.cfg.identity.probeJSON()).encoded(),
                          completion: .contentProcessed { _ in })
                conn.receive(minimumIncompleteLength: 1, maximumLength: 4096) { data, _, _, err in
                    self.q.async {
                        guard let data, let frames = try? parser.feed(data), let f = frames.first else {
                            finish(false, "no answer (\(err.map { "\($0)" } ?? "closed"))"); return
                        }
                        finish(f.cmd == PxcCmd.mdnsRespondAck && f.text.contains("true"), "rejected: \(f.text)")
                    }
                }
            case .failed(let e): self.q.async { finish(false, "failed: \(e)") }
            case .waiting(let e): self.q.async { finish(false, "waiting: \(e)") }
            default: break
            }
        }
        conn.start(queue: q)
        q.asyncAfter(deadline: .now() + 3) { finish(false, "timeout") }
    }

    private func scheduleConnectBackWatchdog(generation: Int) {
        q.asyncAfter(deadline: .now() + 8) {
            guard self.running, generation == self.probeGeneration, self.peers.isEmpty else { return }
            if case .waitingForBike = self.state {
                self.log("[PROBE] dash did not connect back within 8 s — probing again "
                         + "(check Settings › MotoLink › Local Network is ON)")
                self.reprobe()
            }
        }
    }

    private func reprobe() {
        guard running else { return }
        probeGeneration += 1
        setState(.probing)
        refreshNetwork()
        probe(attempt: 1, generation: probeGeneration)
    }

    private enum Role { case pxc, media }

    private func listen(port: UInt16, role: Role, attempt: Int = 1) throws {
        let l = try NWListener(using: params(), on: NWEndpoint.Port(rawValue: port)!)
        l.newConnectionHandler = { [weak self] conn in self?.q.async { self?.accept(conn, port: port, role: role) } }
        l.stateUpdateHandler = { [weak self, weak l] st in
            guard case .failed(let e) = st else { return }
            self?.q.async {
                guard let self, self.running else { return }
                l?.cancel()
                if let l { self.listeners.removeAll { $0 === l } }
                if attempt < 12 {
                    if attempt == 1 { self.log("[:\(port)] busy, retrying: \(e)") }
                    self.q.asyncAfter(deadline: .now() + 0.5) {
                        guard self.running else { return }
                        try? self.listen(port: port, role: role, attempt: attempt + 1)
                    }
                } else {
                    self.log("[:\(port)] listener failed: \(e)")
                    self.setState(.failed("Port \(port) is busy. Stop Mirror or other sessions and try again."))
                }
            }
        }
        l.start(queue: q)
        listeners.append(l)
    }

    private final class Peer {
        let conn: NWConnection
        let port: UInt16
        let role: Role
        var pxc = PxcFrameParser()
        var req = ReqBaseParser()
        var waitingForFrame = false
        var heartbeat: DispatchSourceTimer?
        var name: String
        init(conn: NWConnection, port: UInt16, role: Role) {
            self.conn = conn; self.port = port; self.role = role; name = ":\(port)"
        }
    }

    private func accept(_ conn: NWConnection, port: UInt16, role: Role) {
        guard running else { conn.cancel(); return }
        guard isTrusted(conn.endpoint) else {
            log("[:\(port)] rejected connection from \(conn.endpoint) (not the dash)")
            conn.cancel()
            return
        }
        guard peers.count < Self.maxPeers else {
            log("[:\(port)] rejected connection: too many open sockets")
            conn.cancel()
            return
        }
        let peer = Peer(conn: conn, port: port, role: role)
        peers[ObjectIdentifier(peer)] = peer
        probeGeneration += 1
        log("[:\(port)] <<< dash connected from \(conn.endpoint)")
        if role == .pxc, state != .streaming { setState(.handshaking) }
        conn.stateUpdateHandler = { [weak self, weak peer] st in
            guard let self, let peer else { return }
            switch st {
            case .failed, .cancelled: self.q.async { self.drop(peer) }
            default: break
            }
        }
        conn.start(queue: q)
        receive(peer)
    }

    private func isTrusted(_ endpoint: NWEndpoint) -> Bool {
        guard let trusted = trustedHost, case let .hostPort(host, _) = endpoint else { return false }
        var remote = "\(host)"
        if let pct = remote.firstIndex(of: "%") { remote = String(remote[..<pct]) }
        if remote.hasPrefix("::ffff:") { remote = String(remote.dropFirst(7)) }
        if remote == trusted { return true }
        let a = remote.split(separator: "."), b = trusted.split(separator: ".")
        return a.count == 4 && b.count == 4 && a.prefix(3) == b.prefix(3)
    }

    private func drop(_ peer: Peer) {
        guard peers.removeValue(forKey: ObjectIdentifier(peer)) != nil else { return }
        peer.heartbeat?.cancel()
        peer.conn.cancel()
        if carDataPeer === peer { carDataPeer = nil }
        log("[\(peer.name)] closed")
        guard running, peers.isEmpty else { return }
        if case .failed = state { return }
        frames.removeAll()
        sentFrames = 0
        awaitingKey = relayActive.value == 1
        encodeQ.async { self.stopVideoLocked() }
        if cfg.autoReconnect {
            log("[NET] link dropped — inviting the dash back in 2 s")
            setState(.probing)
            let gen = probeGeneration
            q.asyncAfter(deadline: .now() + 2) {
                guard self.running, gen == self.probeGeneration, self.peers.isEmpty else { return }
                self.reprobe()
            }
        } else {
            setState(.waitingForBike)
        }
    }

    private func receive(_ peer: Peer) {
        peer.conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self, weak peer] data, _, done, err in
            guard let self, let peer else { return }
            self.q.async {
                if let data, !data.isEmpty {
                    do {
                        if peer.role == .pxc {
                            for f in try peer.pxc.feed(data) { self.handlePxc(f, from: peer) }
                        } else {
                            for r in peer.req.feed(data) { self.handleMedia(r, from: peer) }
                        }
                    } catch {
                        self.log("[\(peer.name)] frame error: \(error)")
                        self.drop(peer); return
                    }
                }
                if done || err != nil { self.drop(peer) } else { self.receive(peer) }
            }
        }
    }

    private func send(_ data: Data, to peer: Peer) {
        peer.conn.send(content: data, completion: .contentProcessed { _ in })
    }

    private func reply(_ cmd: Int32, _ payload: Data = Data(), to peer: Peer) {
        send(PxcFrame(cmd: cmd, payload: payload).encoded(), to: peer)
    }

    private func startHeartbeat(_ peer: Peer) {
        peer.heartbeat?.cancel()
        let t = DispatchSource.makeTimerSource(queue: q)
        t.schedule(deadline: .now() + cfg.heartbeatInterval, repeating: cfg.heartbeatInterval, leeway: .milliseconds(200))
        t.setEventHandler { [weak self, weak peer] in
            guard let self, let peer else { return }
            self.reply(PxcCmd.heartbeat, to: peer)
        }
        t.resume()
        peer.heartbeat = t
    }

    private func handlePxc(_ f: PxcFrame, from peer: Peer) {
        switch f.cmd {
        case PxcCmd.channelCarCtrl:
            peer.name = ":\(peer.port)/CAR_CTRL"
            log("[\(peer.name)] dash selected CAR_CTRL")
            reply(PxcCmd.channelCarCtrl + 1, to: peer)
            startHeartbeat(peer)
        case PxcCmd.channelCarData:
            peer.name = ":\(peer.port)/CAR_DATA"
            log("[\(peer.name)] dash selected CAR_DATA")
            carDataPeer = peer
            reply(PxcCmd.channelCarData + 1, to: peer)
            startHeartbeat(peer)
            startAppStatus(on: peer)
        case PxcCmd.clientInfo:
            log("[\(peer.name)] CLIENT_INFO \(f.text.prefix(400))")
            if let obj = try? JSONSerialization.jsonObject(with: f.payload) as? [String: Any] {
                carHuid = (obj["HUID"] as? String) ?? (obj["huid"] as? String)
                channel = "\(obj["channel"] ?? "")".trimmingCharacters(in: .whitespaces)
                dash.name = (obj["HUName"] as? String) ?? ""
                dash.channel = channel
                dash.sdk = (obj["sdkVersion"] as? String) ?? ""
                onDashInfo?(dash)
                log("[\(peer.name)] HUName=\(dash.name) channel=\(channel) sdk=\(dash.sdk)")
            }
            reply(PxcCmd.clientInfoReply, cfg.identity.clientInfoReply(huid: carHuid, keys: keys), to: peer)
        case PxcCmd.querySpeed:
            reply(PxcCmd.querySpeedReply, to: peer)
        case PxcCmd.checkSn:
            let sn = ((try? JSONSerialization.jsonObject(with: f.payload)) as? [String: Any])?["sn"] as? String ?? ""
            log("[\(peer.name)] CHECK_SN")
            reply(PxcCmd.checkSnAck, to: peer)
            let result = try? JSONSerialization.data(withJSONObject: [
                "isOk": true, "errCode": 0, "errMsg": "", "id": sn, "client_set": "easy_conn"] as [String: Any])

            let target = (isZontes ? carDataPeer : nil) ?? peer
            reply(PxcCmd.checkSnResult, result ?? Data(), to: target)
        case PxcCmd.heartbeat:
            reply(PxcCmd.heartbeatAck, to: peer)
        case PxcCmd.huTimeSync:
            reply(PxcCmd.huTimeSyncAck, huTimeSyncAck(request: f.payload), to: peer)
        case PxcCmd.huQueryTime:

            let body = isZontes ? zontesQueryTimeReply() : Data()
            log("[\(peer.name)] QUERY_TIME -> 0x10451 \(body.isEmpty ? "empty" : "zontes time")")
            reply(PxcCmd.huQueryTime + 1, body, to: peer)
        default:

            if f.cmd & 1 == 0 {
                reply(f.cmd + 1, to: peer)
                log("[\(peer.name)] cmd=0x\(String(UInt32(bitPattern: f.cmd), radix: 16)) len=\(f.payload.count) → ack")
            }
        }
    }

    private var isZontes: Bool { ["21340", "21334", "21322", "34808"].contains(channel) }

    private func startAppStatus(on peer: Peer) {
        let body = (try? JSONSerialization.data(withJSONObject: [
            "displayRotation": 0, "width": min(cfg.phoneScreen.width, cfg.phoneScreen.height),
            "height": max(cfg.phoneScreen.width, cfg.phoneScreen.height),
            "enableAccessibility": false, "enableAOAHid": true, "mode": 2] as [String: Any])) ?? Data()
        q.asyncAfter(deadline: .now() + 0.13) { [weak self, weak peer] in
            guard let self, let peer else { return }
            func tick() {
                guard self.running, self.peers[ObjectIdentifier(peer)] != nil else { return }
                if self.isZontes { self.reply(0x20020, body, to: peer) }
                self.q.asyncAfter(deadline: .now() + 1) { tick() }
            }
            tick()
        }
    }

    private func handleMedia(_ r: ReqBase, from peer: Peer) {
        switch r.cmdType {
        case ReqCmd.configCapture:
            guard let cc = CaptureConfig(body: r.body) else { return }
            let (body, w, h) = cc.reply()
            dash.captureWidth = w; dash.captureHeight = h
            onDashInfo?(dash)
            log("[\(peer.name)] CONFIG_CAPTURE \(cc.width)x\(cc.height) fps=\(cc.fps) → \(w)x\(h)")
            encodeQ.async { self.negW = w; self.negH = h }
            onCaptureSize?(w, h)
            send(ReqBase(cmdType: ReqCmd.configCaptureReply, body: body).encoded(), to: peer)
        case ReqCmd.getVersion:
            var b = Data(); b.appendLE(Int32(3)); b.appendLE(Int32(1))
            send(ReqBase(cmdType: ReqCmd.getVersionReply, body: b).encoded(), to: peer)
        case ReqCmd.heartbeat:
            send(ReqBase(cmdType: ReqCmd.heartbeatReply).encoded(), to: peer)
        case ReqCmd.configCaptureExtend:
            send(ReqBase(cmdType: ReqCmd.configCaptureExtendReply, body: Data("{\"state\":0}".utf8)).encoded(), to: peer)
        case ReqCmd.dataStart:
            encodeQ.async { self.startVideoLocked() }
            send(ReqBase(cmdType: ReqCmd.dataStartReply).encoded(), to: peer)
        case ReqCmd.dataNext:
            if frames.isEmpty { peer.waitingForFrame = true } else { sendFrame(frames.removeFirst(), to: peer) }
            if relayActive.value == 1 {
                if frames.isEmpty { onRelayFrameWanted?() }
            } else {
                encodeQ.async { self.tickLocked() }
            }
        case ReqCmd.touch:
            break
        default:
            log("[\(peer.name)] media cmdType=\(r.cmdType) len=\(r.body.count)")
        }
    }

    private func sendFrame(_ au: Data, to peer: Peer) {
        send(rawVideoFrame(au), to: peer)
        onAccessUnit?(au, au.count > 4 && au[au.startIndex + 4] & 0x1f == 7)
        sentFrames += 1
        if sentFrames == 1 { setState(.streaming) }
        if sentFrames <= 2 || sentFrames % 900 == 0 { log("sent frame #\(sentFrames) (\(au.count) bytes)") }
    }

    private func enqueue(_ au: Data, key: Bool, fromRelay: Bool) {
        guard fromRelay == (relayActive.value == 1) else { return }
        if awaitingKey {
            guard key else {
                askRelayForKeyFrame()
                return
            }
            awaitingKey = false
        }
        if let waiting = peers.values.first(where: { $0.waitingForFrame }) {
            waiting.waitingForFrame = false
            sendFrame(au, to: waiting)
            return
        }
        if frames.count >= 4 {
            frames.removeAll()
            if relayActive.value == 1 { askRelayForKeyFrame(force: true) } else { encodeQ.async { self.encoder?.requestKeyFrame() } }
            guard key else { awaitingKey = true; return }
        }
        frames.append(au)
    }

    private func makeEncoderLocked(software: Bool) -> VideoEncoder? {
        do {
            let enc: VideoEncoder = software
                ? try SoftwareH264Encoder(width: negW, height: negH)
                : try H264Encoder(width: negW, height: negH, fps: cfg.fps, bitrate: cfg.bitrate,
                                  keyIntervalSec: cfg.keyIntervalSec)
            enc.onAccessUnit = { [weak self] au, key in self?.q.async { self?.enqueue(au, key: key, fromRelay: false) } }
            onEncoderChange?(enc.isHardware)
            return enc
        } catch {
            q.async { self.log("encoder failed: \(error)") }
            return nil
        }
    }

    public func setForceSoftware(_ on: Bool) {
        encodeQ.async {
            self.forceSoftware = on
            guard self.timer != nil, !self.external, let cur = self.encoder, cur.isHardware == on else { return }
            cur.invalidate()
            self.encoder = self.makeEncoderLocked(software: on)
        }
    }

    public func appDidEnterBackground() {
        encodeQ.async {
            guard self.timer != nil, !self.external, let cur = self.encoder, cur.isHardware else { return }
            cur.invalidate()
            self.encoder = self.makeEncoderLocked(software: true)
            self.q.async { self.log("app in background — screen-off software encoder on") }
        }
    }

    public func resumeHardware() {
        encodeQ.async {
            guard self.timer != nil, !self.forceSoftware, let cur = self.encoder, !cur.isHardware else { return }
            if let hw = self.makeEncoderLocked(software: false) {
                cur.invalidate()
                self.encoder = hw
                self.encodeFailures = 0
                self.q.async { self.log("app in front — back to the hardware encoder") }
            }
        }
    }

    private func startVideoLocked() {
        guard timer == nil, negW > 0, negH > 0 else { return }
        guard let enc = makeEncoderLocked(software: forceSoftware && !external) else {
            q.async { self.setState(.failed("Video encoder could not start")) }
            return
        }
        encoder = enc
        pool = external ? nil : Self.makePool(width: negW, height: negH, format: kCVPixelFormatType_32BGRA)
        lastBuffer = nil
        pts = 0
        let t = DispatchSource.makeTimerSource(queue: encodeQ)
        let interval = 1.0 / Double(max(cfg.fps, 1))
        t.schedule(deadline: .now(), repeating: interval, leeway: .milliseconds(Int(interval * 250)))
        t.setEventHandler { [weak self] in self?.tickLocked() }
        t.resume()
        timer = t
        let msg = "video started \(negW)x\(negH)@\(cfg.fps) \(cfg.bitrate / 1000) kbps\(external ? " (mirror)" : "")"
        q.async { self.log(msg) }
    }

    private func stopVideoLocked() {
        timer?.cancel(); timer = nil
        encoder?.invalidate(); encoder = nil
        lastBuffer = nil
        pool = nil
        pts = 0
    }

    public static func makePool(width: Int, height: Int, format: OSType) -> CVPixelBufferPool? {
        var attrs: [CFString: Any] = [
            kCVPixelBufferPixelFormatTypeKey: format,
            kCVPixelBufferWidthKey: width, kCVPixelBufferHeightKey: height,
            kCVPixelBufferIOSurfacePropertiesKey: [:] as [CFString: Any],
        ]
        if format == kCVPixelFormatType_32BGRA { attrs[kCVPixelBufferCGBitmapContextCompatibilityKey] = true }
        var pool: CVPixelBufferPool?
        CVPixelBufferPoolCreate(nil, [kCVPixelBufferPoolMinimumBufferCountKey: 3] as CFDictionary, attrs as CFDictionary, &pool)
        return pool
    }

    public func pushFrame(_ pb: CVPixelBuffer) {
        encodeQ.async {
            guard self.timer != nil else { return }
            let now = Date()
            self.lastBuffer = pb
            self.lastPushAt = now
            guard self.backlog.value == 0 else { return }
            guard now.timeIntervalSince(self.lastEncodeAt) >= 0.9 / Double(max(self.cfg.fps, 1)) else { return }
            self.encodeLocked(pb, now: now)
        }
    }

    public func setRelay(_ on: Bool) {
        q.async {
            guard (self.relayActive.value == 1) != on else { return }
            self.relayActive.set(on ? 1 : 0)
            self.frames.removeAll()
            self.awaitingKey = true
            self.log(on ? "mirror is using this bike link" : "mirror ended, back to the dashboard")
            if on { self.onRelayFrameWanted?() }
            if !on {
                self.encodeQ.async {
                    self.lastBuffer = nil
                    self.encoder?.requestKeyFrame()
                    self.tickLocked()
                }
            }
        }
    }

    public func pushEncoded(_ au: Data, key: Bool) {
        q.async {
            guard self.relayActive.value == 1 else { return }
            self.enqueue(au, key: key, fromRelay: true)
        }
    }

    public func videoSize() -> (width: Int, height: Int)? {
        encodeQ.sync { negW > 0 && negH > 0 ? (negW, negH) : nil }
    }

    private func askRelayForKeyFrame(force: Bool = false) {
        guard relayActive.value == 1 else { return }
        let now = Date()
        guard force || now.timeIntervalSince(lastRelayKeyRequest) > 0.5 else { return }
        lastRelayKeyRequest = now
        onRelayKeyFrameNeeded?()
    }

    private func tickLocked() {
        guard timer != nil, backlog.value == 0, relayActive.value == 0 else { return }
        let now = Date()
        let gap = now.timeIntervalSince(lastEncodeAt)
        let minGap = 0.9 / Double(max(cfg.fps, 1))
        if external {
            guard let pb = lastBuffer else { return }
            let fresh = lastPushAt > lastEncodeAt
            guard (fresh && gap >= minGap) || gap >= 0.2 else { return }
            encodeLocked(pb, now: now)
            return
        }
        guard gap >= minGap, let source, let pool else { return }
        var pb = lastBuffer
        if pb == nil || source.needsRender(at: now) {
            var fresh: CVPixelBuffer?
            guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &fresh) == kCVReturnSuccess, let fresh else { return }
            source.render(into: fresh, at: now)
            lastBuffer = fresh
            pb = fresh
        }
        if let pb { encodeLocked(pb, now: now) }
    }

    private func encodeLocked(_ pb: CVPixelBuffer, now: Date) {
        guard let enc = encoder else { return }
        lastEncodeAt = now
        let status = enc.encode(pb, pts: CMTime(value: pts, timescale: 600))
        pts += Int64(600 / max(cfg.fps, 1))
        if status == noErr { encodeFailures = 0; return }
        encodeFailures += 1

        if !external && enc.isHardware {
            enc.invalidate()
            encoder = makeEncoderLocked(software: true)
            let msg = "hardware encoder unavailable (\(status)) — screen-off software encoder on"
            q.async { self.log(msg) }
            encodeFailures = 0
            return
        }

        if encodeFailures == 1 || encodeFailures % 50 == 0 {
            let msg = "encoder error \(status) (#\(encodeFailures)) — rebuilding"
            q.async { self.log(msg) }
        }
        if encodeFailures % 10 == 1 {
            let wasHardware = enc.isHardware
            enc.invalidate()
            encoder = makeEncoderLocked(software: !wasHardware)
        }
    }
}

final class AtomicCount: @unchecked Sendable {
    private let lock = NSLock()
    private var current = 0

    func set(_ n: Int) {
        lock.lock()
        current = n
        lock.unlock()
    }

    var value: Int {
        lock.lock()
        defer { lock.unlock() }
        return current
    }
}
