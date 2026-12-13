import Foundation

public struct SpeedFilter {
    public var startKmh = 5.0
    public var stopKmh = 3.0
    public var staleAfter: TimeInterval = 2.5
    public private(set) var moving = false
    public private(set) var lastFix: Date?

    public init() {}

    public mutating func update(speed: Double, accuracy: Double, at time: Date) -> Int {
        lastFix = time
        var kmh = speed > 0 ? speed * 3.6 : 0
        if accuracy > 0 && speed <= accuracy { kmh = 0 }
        moving = moving ? kmh >= stopKmh : kmh >= startKmh
        return moving ? Int(kmh.rounded()) : 0
    }

    public mutating func expire(now: Date) -> Bool {
        guard moving, let lastFix, now.timeIntervalSince(lastFix) > staleAfter else { return false }
        moving = false
        return true
    }
}
