import Foundation
import Network

public struct RelayConfig: Equatable {
    public var width: Int
    public var height: Int
    public var fps: Int
    public var bitrate: Int
    public var keyIntervalSec: Double

    public init(width: Int, height: Int, fps: Int, bitrate: Int, keyIntervalSec: Double) {
        self.width = width
        self.height = height
        self.fps = fps
        self.bitrate = bitrate
        self.keyIntervalSec = keyIntervalSec
    }

    var encoded: Data {
        var d = Data()
        for v in [width, height, fps, bitrate, Int(keyIntervalSec * 1000)] { d.appendLE(Int32(clamping: v)) }
        return d
    }

    init?(_ d: Data) {
        let b = [UInt8](d)
        guard b.count >= 20 else { return nil }
        func int(_ i: Int) -> Int {
            Int(Int32(bitPattern: UInt32(b[i]) | UInt32(b[i + 1]) << 8 | UInt32(b[i + 2]) << 16 | UInt32(b[i + 3]) << 24))
        }
        width = int(0); height = int(4); fps = int(8); bitrate = int(12)
        keyIntervalSec = Double(int(16)) / 1000
        guard width > 0, height > 0, width <= 4096, height <= 4096, fps > 0 else { return nil }
    }
}

enum RelayKind: UInt8 {
    case config = 1, keyRequest = 2, keyFrame = 3, frame = 4, pull = 5
}

enum RelayWire {
    static let maxPayload = 4_000_000

    static func pack(_ kind: RelayKind, _ payload: Data = Data()) -> Data {
        var d = Data([kind.rawValue])
        d.appendLE(Int32(payload.count))
        d.append(payload)
        return d
    }
}

struct RelayParser {
    private var buf = Data()
    private(set) var broken = false

    mutating func feed(_ chunk: Data) -> [(RelayKind, Data)] {
        guard !broken else { return [] }
        buf.append(chunk)
        var out = [(RelayKind, Data)]()
        var b = [UInt8](buf)
        var at = 0
        while b.count - at >= 5 {
            let n = Int(UInt32(b[at + 1]) | UInt32(b[at + 2]) << 8 | UInt32(b[at + 3]) << 16 | UInt32(b[at + 4]) << 24)
            guard let kind = RelayKind(rawValue: b[at]), n <= RelayWire.maxPayload else {
                broken = true
                buf.removeAll()
                return out
            }
            guard b.count - at >= 5 + n else { break }
            out.append((kind, Data(b[(at + 5)..<(at + 5 + n)])))
            at += 5 + n
        }
        if at > 0 {
            b.removeFirst(at)
            buf = Data(b)
        }
        return out
    }
}

private func loopbackParameters(bind port: UInt16? = nil) -> NWParameters {
    let p = NWParameters.tcp
    p.allowLocalEndpointReuse = true
    if let port { p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!) }
    if let tcp = p.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options { tcp.noDelay = true }
    return p
}

public final class MirrorRelayServer {
    public static let defaultPort: UInt16 = 10950

    public var onClientChange: ((Bool) -> Void)?
    public var onAccessUnit: ((Data, Bool) -> Void)?
    public var onLog: ((String) -> Void)?

    private let port: UInt16
    private let config: () -> RelayConfig?
    private let q = DispatchQueue(label: "zscreen.relay.server")
    private var listener: NWListener?
    private var client: NWConnection?
    private var attached = false
    private var pullSentAt: Date?
    private var parser = RelayParser()

    public init(port: UInt16 = MirrorRelayServer.defaultPort, config: @escaping () -> RelayConfig?) {
        self.port = port
        self.config = config
    }

    public func start() throws {
        let l = try NWListener(using: loopbackParameters(bind: port))
        l.newConnectionHandler = { [weak self] c in self?.q.async { self?.accept(c) } }
        l.stateUpdateHandler = { [weak self] st in
            if case .failed(let e) = st { self?.onLog?("[RELAY] listener failed: \(e)") }
        }
        l.start(queue: q)
        q.sync { listener = l }
    }

    public func stop() {
        q.sync {
            listener?.cancel()
            listener = nil
            drop(notify: true)
        }
    }

    public func requestFrame() {
        q.async {
            guard self.attached, let c = self.client else { return }
            if let sent = self.pullSentAt, Date().timeIntervalSince(sent) < 0.5 { return }
            self.pullSentAt = Date()
            c.send(content: RelayWire.pack(.pull), completion: .contentProcessed { _ in })
        }
    }

    public func requestKeyFrame() {
        q.async { self.client?.send(content: RelayWire.pack(.keyRequest), completion: .contentProcessed { _ in }) }
    }

    private func accept(_ c: NWConnection) {
        guard listener != nil, Self.isLoopback(c.endpoint) else {
            c.cancel()
            return
        }
        if client != nil { drop(notify: false) }
        client = c
        attached = false
        parser = RelayParser()
        c.stateUpdateHandler = { [weak self, weak c] st in
            switch st {
            case .failed, .cancelled:
                guard let self, let c, self.client === c else { return }
                self.drop(notify: true)
            default:
                break
            }
        }
        c.start(queue: q)
        receive(c)
        offerConfig(to: c, tries: 0)
    }

    private func offerConfig(to c: NWConnection, tries: Int) {
        guard client === c, !attached else { return }
        if let cfg = config() {
            attached = true
            c.send(content: RelayWire.pack(.config, cfg.encoded), completion: .contentProcessed { _ in })
            onLog?("[RELAY] mirror attached \(cfg.width)x\(cfg.height)@\(cfg.fps)")
            onClientChange?(true)
            pullSentAt = nil
        } else if tries < 60 {
            q.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.offerConfig(to: c, tries: tries + 1) }
        } else {
            drop(notify: false)
        }
    }

    private func receive(_ c: NWConnection) {
        c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { [weak self] data, _, done, err in
            guard let self, self.client === c else { return }
            if let data {
                for (kind, payload) in self.parser.feed(data) {
                    guard self.attached else { continue }
                    if kind == .keyFrame || kind == .frame { self.pullSentAt = nil }
                    switch kind {
                    case .keyFrame: self.onAccessUnit?(payload, true)
                    case .frame: self.onAccessUnit?(payload, false)
                    default: break
                    }
                }
            }
            if done || err != nil || self.parser.broken {
                self.drop(notify: true)
                return
            }
            self.receive(c)
        }
    }

    private func drop(notify: Bool) {
        guard let c = client else { return }
        let wasAttached = attached
        client = nil
        attached = false
        c.cancel()
        guard wasAttached else { return }
        onLog?("[RELAY] mirror detached")
        if notify { onClientChange?(false) }
    }

    static func isLoopback(_ e: NWEndpoint) -> Bool {
        guard case .hostPort(let host, _) = e else { return false }
        switch host {
        case .ipv4(let a): return a.isLoopback
        case .ipv6(let a): return a.isLoopback
        case .name(let n, _): return n == "localhost"
        @unknown default: return false
        }
    }
}

public final class MirrorRelayClient {
    public var onKeyFrameRequest: (() -> Void)?
    public var onFrameRequest: (() -> Void)?
    public var onClosed: (() -> Void)?

    private let q = DispatchQueue(label: "zscreen.relay.client")
    private var conn: NWConnection?
    private var parser = RelayParser()
    private var pending = 0
    private var needKey = false
    private var finished = false

    public init() {}

    public func connect(port: UInt16 = MirrorRelayServer.defaultPort, timeout: TimeInterval = 1.5,
                        configTimeout: TimeInterval = 30, completion: @escaping (RelayConfig?) -> Void) {
        let c = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!, using: loopbackParameters())
        var answered = false
        var ready = false
        let answer: (RelayConfig?) -> Void = { cfg in
            guard !answered else { return }
            answered = true
            if cfg == nil { c.cancel() }
            completion(cfg)
        }
        c.stateUpdateHandler = { [weak self] st in
            switch st {
            case .ready:
                ready = true
                self?.q.asyncAfter(deadline: .now() + configTimeout) { answer(nil) }
            case .failed, .cancelled:
                answer(nil)
                self?.closed()
            case .waiting:
                answer(nil)
            default:
                break
            }
        }
        conn = c
        c.start(queue: q)
        receive(c) { cfg in answer(cfg) }
        q.asyncAfter(deadline: .now() + timeout) { if !ready { answer(nil) } }
    }

    public func send(_ au: Data, key: Bool) {
        q.async {
            guard let c = self.conn, !self.finished else { return }
            if self.pending >= 4 && !key {
                if !self.needKey {
                    self.needKey = true
                    self.onKeyFrameRequest?()
                }
                return
            }
            if self.needKey && !key { return }
            if key { self.needKey = false }
            self.pending += 1
            c.send(content: RelayWire.pack(key ? .keyFrame : .frame, au), completion: .contentProcessed { [weak self] _ in
                self?.q.async { self?.pending -= 1 }
            })
        }
    }

    public func close() {
        q.async {
            self.finished = true
            self.conn?.cancel()
            self.conn = nil
        }
    }

    private func receive(_ c: NWConnection, onConfig: @escaping (RelayConfig) -> Void) {
        var gotConfig = false
        func loop() {
            c.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, done, err in
                guard let self else { return }
                if let data {
                    for (kind, payload) in self.parser.feed(data) {
                        switch kind {
                        case .config:
                            if !gotConfig, let cfg = RelayConfig(payload) {
                                gotConfig = true
                                onConfig(cfg)
                            }
                        case .keyRequest:
                            self.onKeyFrameRequest?()
                        case .pull:
                            self.onFrameRequest?()
                        default:
                            break
                        }
                    }
                }
                if done || err != nil || self.parser.broken {
                    self.closed()
                    return
                }
                loop()
            }
        }
        loop()
    }

    private func closed() {
        guard !finished else { return }
        finished = true
        conn?.cancel()
        conn = nil
        onClosed?()
    }
}

public final class MirrorLogReceiver {
    public static let port: UInt16 = 10951
    public var onLine: ((String) -> Void)?

    private let q = DispatchQueue(label: "zscreen.relay.log")
    private var listener: NWListener?

    public init() {}

    public func start() {
        let p = NWParameters.udp
        p.allowLocalEndpointReuse = true
        p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: Self.port)!)
        guard let l = try? NWListener(using: p) else { return }
        l.newConnectionHandler = { [weak self] c in
            guard let self, MirrorRelayServer.isLoopback(c.endpoint) else { c.cancel(); return }
            c.start(queue: self.q)
            self.receive(c)
        }
        l.start(queue: q)
        listener = l
    }

    public func stop() {
        listener?.cancel()
        listener = nil
    }

    private func receive(_ c: NWConnection) {
        c.receiveMessage { [weak self] data, _, _, err in
            if let data, data.count < 2048, let line = String(data: data, encoding: .utf8) {
                self?.onLine?(line)
            }
            if err == nil { self?.receive(c) } else { c.cancel() }
        }
    }
}

public final class MirrorLogSender {
    private let q = DispatchQueue(label: "zscreen.relay.logsend")
    private var conn: NWConnection?

    public init() {}

    public func send(_ line: String) {
        q.async {
            if self.conn == nil {
                let p = NWParameters.udp
                let c = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: MirrorLogReceiver.port)!, using: p)
                c.start(queue: self.q)
                self.conn = c
            }
            self.conn?.send(content: Data(String(line.prefix(1500)).utf8), completion: .idempotent)
        }
    }

    public func close() {
        q.async {
            self.conn?.cancel()
            self.conn = nil
        }
    }
}
