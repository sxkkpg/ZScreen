import Foundation
import EasyConnKit

enum SharedSettings {
    static let appGroup = "group.com.motolink.app"

    static var store: UserDefaults { UserDefaults(suiteName: appGroup) ?? .standard }
    static var groupAvailable: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) != nil
    }

    enum Key {
        static let dashFps = "dashFps", dashKbps = "dashKbps"
        static let mirrorFps = "mirrorFps", mirrorKbps = "mirrorKbps"
        static let keyInterval = "keyInterval", fit = "fit", flipRotation = "flipRotation"
        static let bikeHost = "bikeHost"
    }

    static func int(_ key: String, _ def: Int) -> Int {
        let v = store.integer(forKey: key)
        return v == 0 ? def : v
    }

    enum Recommended {
        static let dashFps = 20, dashKbps = 1600, mirrorFps = 25, mirrorKbps = 2500, keyInterval = 1
        static let profile = 2
    }

    static var dashFps: Int { int(Key.dashFps, Recommended.dashFps) }
    static var dashKbps: Int { int(Key.dashKbps, Recommended.dashKbps) }
    static var mirrorFps: Int { int(Key.mirrorFps, Recommended.mirrorFps) }
    static var mirrorKbps: Int { int(Key.mirrorKbps, Recommended.mirrorKbps) }
    static var keyInterval: Double { Double(int(Key.keyInterval, Recommended.keyInterval)) }

    static func applyRecommended() {
        store.set(Recommended.dashFps, forKey: Key.dashFps)
        store.set(Recommended.dashKbps, forKey: Key.dashKbps)
        store.set(Recommended.mirrorFps, forKey: Key.mirrorFps)
        store.set(Recommended.mirrorKbps, forKey: Key.mirrorKbps)
        store.set(Recommended.keyInterval, forKey: Key.keyInterval)
        store.set(Recommended.profile, forKey: "videoProfile")
    }

    static func upgradeVideoProfile() {
        if store.integer(forKey: "videoProfile") < Recommended.profile { applyRecommended() }
    }
    static var fit: PixelScaler.Fit { PixelScaler.Fit(rawValue: store.string(forKey: Key.fit) ?? "") ?? .fit }
    static var flipRotation: Bool { store.bool(forKey: Key.flipRotation) }
    static var bikeHost: String? {
        let h = store.string(forKey: Key.bikeHost)?.trimmingCharacters(in: .whitespaces) ?? ""
        return h.isEmpty ? nil : h
    }

    static func sessionConfig(fps: Int, kbps: Int) -> SessionConfig {
        var cfg = SessionConfig()
        cfg.fps = fps
        cfg.bitrate = kbps * 1000
        cfg.keyIntervalSec = keyInterval
        cfg.bikeHost = bikeHost
        cfg.identity.bluetoothName = "ZScreen"
        return cfg
    }

    static var logURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appendingPathComponent("broadcast.log")
    }

    static func appendBroadcastLog(_ line: String) {
        guard let url = logURL else { return }
        let stamp = ISO8601DateFormatter().string(from: Date()).suffix(9)
        let data = Data("[\(stamp)] \(line)\n".utf8)
        if let h = try? FileHandle(forWritingTo: url) {
            defer { try? h.close() }
            _ = try? h.seekToEnd()
            try? h.write(contentsOf: data)
        } else {
            try? data.write(to: url)
        }
    }
}
