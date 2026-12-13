import Foundation
import CoreMedia
import CoreVideo

public protocol VideoEncoder: AnyObject {
    var onAccessUnit: ((Data, Bool) -> Void)? { get set }
    var isHardware: Bool { get }
    @discardableResult func encode(_ pixelBuffer: CVPixelBuffer, pts: CMTime) -> OSStatus
    func requestKeyFrame()
    func invalidate()
}

extension H264Encoder: VideoEncoder {
    public var isHardware: Bool { true }
}

public final class SoftwareH264Encoder: VideoEncoder {
    public let width: Int
    public let height: Int
    public var onAccessUnit: ((Data, Bool) -> Void)?
    public var isHardware: Bool { false }

    private let mbw: Int
    private let mbh: Int
    private var prev: [UInt8]
    private var cur: [UInt8]
    private var hasPrev = false
    private var forceKey = true
    private var frameNum = 0
    private var idrId = 0

    private var lastInput: CVPixelBuffer?
    private static let log2MaxFrameNum = 4

    public init(width: Int, height: Int) throws {
        guard width % 16 == 0, height % 16 == 0, width > 0, height > 0 else {
            throw EasyConnError.encoder("software encoder needs a multiple of 16, got \(width)x\(height)")
        }
        self.width = width
        self.height = height
        mbw = width / 16
        mbh = height / 16
        prev = [UInt8](repeating: 0, count: width * height * 4)
        cur = prev
    }

    public func requestKeyFrame() { forceKey = true }
    public func invalidate() { lastInput = nil }

    @discardableResult
    public func encode(_ pixelBuffer: CVPixelBuffer, pts: CMTime) -> OSStatus {
        guard CVPixelBufferGetPixelFormatType(pixelBuffer) == kCVPixelFormatType_32BGRA,
              CVPixelBufferGetWidth(pixelBuffer) == width, CVPixelBufferGetHeight(pixelBuffer) == height else {
            return kCVReturnInvalidPixelFormat
        }
        let key = forceKey || !hasPrev

        if !key, let last = lastInput,
           Unmanaged.passUnretained(last).toOpaque() == Unmanaged.passUnretained(pixelBuffer).toOpaque() {
            onAccessUnit?(encodeFrame(key: false, changed: { _, _ in false }), false)
            return noErr
        }
        lastInput = pixelBuffer
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        guard let base = CVPixelBufferGetBaseAddress(pixelBuffer) else {
            CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly)
            return kCVReturnInvalidArgument
        }
        let srcStride = CVPixelBufferGetBytesPerRow(pixelBuffer)
        let rowBytes = width * 4
        cur.withUnsafeMutableBytes { dst in
            for r in 0..<height {
                memcpy(dst.baseAddress! + r * rowBytes, base + r * srcStride, rowBytes)
            }
        }
        CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly)

        let au = encodeFrame(key: key) { mx, my in self.changed(mx, my) }
        swap(&prev, &cur)
        hasPrev = true
        onAccessUnit?(au, key)
        return noErr
    }

    private func changed(_ mx: Int, _ my: Int) -> Bool {
        let stride = width * 4
        return cur.withUnsafeBytes { c in
            prev.withUnsafeBytes { p in
                for r in 0..<16 {
                    let o = (my * 16 + r) * stride + mx * 64
                    if memcmp(c.baseAddress! + o, p.baseAddress! + o, 64) != 0 { return true }
                }
                return false
            }
        }
    }

    private func encodeFrame(key: Bool, changed: (Int, Int) -> Bool) -> Data {
        var b = BitWriter()
        b.ue(0)
        b.ue(key ? 7 : 5)
        b.ue(0)
        b.u(Self.log2MaxFrameNum, key ? 0 : frameNum)
        if key {
            b.ue(idrId)
            b.u(1, 0); b.u(1, 0)
        } else {
            b.u(1, 0)
            b.u(1, 0)
            b.u(1, 0)
        }
        b.se(0)
        b.ue(1)

        var skip = 0
        var mb = [UInt8](repeating: 0, count: 384)
        for my in 0..<mbh {
            for mx in 0..<mbw {
                if !key && !changed(mx, my) { skip += 1; continue }
                if key {
                    b.ue(25)
                } else {
                    b.ue(skip); skip = 0
                    b.ue(30)
                }
                b.alignZero()
                fillMacroblock(&mb, mx, my)
                b.raw(mb)
            }
        }
        if !key && skip > 0 { b.ue(skip) }
        var out = Data()
        if key {
            out.append(Self.nal(3, 7, sps()))
            out.append(Self.nal(3, 8, pps()))
            out.append(Self.nal(3, 5, b.trailing()))
            forceKey = false
            idrId = (idrId + 1) % 2
            frameNum = 1
        } else {
            out.append(Self.nal(2, 1, b.trailing()))
            frameNum = (frameNum + 1) % (1 << Self.log2MaxFrameNum)
        }
        return out
    }

    private func fillMacroblock(_ out: inout [UInt8], _ mx: Int, _ my: Int) {
        let stride: Int = width * 4
        for cj in 0..<8 {
            for ci in 0..<8 {
                var su: Int = 0
                var sv: Int = 0
                for dj in 0..<2 {
                    let row: Int = my * 16 + cj * 2 + dj
                    for di in 0..<2 {
                        let col: Int = mx * 16 + ci * 2 + di
                        let o: Int = row * stride + col * 4
                        let bb = Int(cur[o])
                        let gg = Int(cur[o + 1])
                        let rr = Int(cur[o + 2])
                        let yIndex: Int = (cj * 2 + dj) * 16 + ci * 2 + di
                        out[yIndex] = Self.luma(rr, gg, bb)
                        su += Self.cb(rr, gg, bb)
                        sv += Self.cr(rr, gg, bb)
                    }
                }
                out[256 + cj * 8 + ci] = UInt8((su + 2) >> 2)
                out[320 + cj * 8 + ci] = UInt8((sv + 2) >> 2)
            }
        }
    }

    @inline(__always) private static func luma(_ r: Int, _ g: Int, _ b: Int) -> UInt8 {
        let sum: Int = 66 * r + 129 * g + 25 * b + 128
        return UInt8((sum >> 8) + 16)
    }

    @inline(__always) private static func cb(_ r: Int, _ g: Int, _ b: Int) -> Int {
        let sum: Int = -38 * r - 74 * g + 112 * b + 128
        return (sum >> 8) + 128
    }

    @inline(__always) private static func cr(_ r: Int, _ g: Int, _ b: Int) -> Int {
        let sum: Int = 112 * r - 94 * g - 18 * b + 128
        return (sum >> 8) + 128
    }

    private func sps() -> [UInt8] {
        var b = BitWriter()
        b.u(8, 66); b.u(8, 0b1100_0000); b.u(8, 31)
        b.ue(0)
        b.ue(Self.log2MaxFrameNum - 4)
        b.ue(2)
        b.ue(1)
        b.u(1, 0)
        b.ue(mbw - 1); b.ue(mbh - 1)
        b.u(1, 1); b.u(1, 1)
        b.u(1, 0); b.u(1, 0)
        return b.trailing()
    }

    private func pps() -> [UInt8] {
        var b = BitWriter()
        b.ue(0); b.ue(0)
        b.u(1, 0); b.u(1, 0)
        b.ue(0)
        b.ue(0); b.ue(0)
        b.u(1, 0); b.u(2, 0)
        b.se(0); b.se(0); b.se(0)
        b.u(1, 1); b.u(1, 0); b.u(1, 0)
        return b.trailing()
    }

    static func nal(_ refIdc: UInt8, _ type: UInt8, _ rbsp: [UInt8]) -> Data {
        var out = [UInt8]()
        out.reserveCapacity(rbsp.count + rbsp.count / 64 + 8)
        out.append(contentsOf: [0, 0, 0, 1, (refIdc << 5) | type])
        var zeros = 0
        for v in rbsp {
            if zeros >= 2 && v <= 3 { out.append(3); zeros = 0 }
            out.append(v)
            zeros = v == 0 ? zeros + 1 : 0
        }
        return Data(out)
    }
}

struct BitWriter {
    private(set) var bytes = [UInt8]()
    private var cur: UInt8 = 0
    private var n = 0

    init() { bytes.reserveCapacity(1024) }

    mutating func u(_ bits: Int, _ value: Int) {
        var i = bits - 1
        while i >= 0 {
            cur = (cur << 1) | UInt8((value >> i) & 1)
            n += 1
            if n == 8 { bytes.append(cur); cur = 0; n = 0 }
            i -= 1
        }
    }

    mutating func ue(_ value: Int) {
        let v = value + 1
        let len = Int.bitWidth - v.leadingZeroBitCount
        u(len - 1, 0)
        u(len, v)
    }

    mutating func se(_ value: Int) { ue(value > 0 ? 2 * value - 1 : -2 * value) }

    mutating func alignZero() { while n != 0 { u(1, 0) } }

    mutating func raw(_ data: [UInt8]) {
        precondition(n == 0, "raw() needs byte alignment")
        bytes.append(contentsOf: data)
    }

    mutating func trailing() -> [UInt8] {
        u(1, 1)
        alignZero()
        return bytes
    }
}
