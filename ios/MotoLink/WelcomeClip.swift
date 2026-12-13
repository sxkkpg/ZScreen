import Foundation
import AVFoundation
import CoreGraphics
import CoreTransferable
import UniformTypeIdentifiers
import VideoToolbox

final class WelcomeClip {
    static let maxDuration: TimeInterval = 8

    static var url: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("welcome-clip.mov")
    }

    static var exists: Bool { FileManager.default.fileExists(atPath: url.path) }

    static func store(from source: URL) throws {
        let size = (try? FileManager.default.attributesOfItem(atPath: source.path)[.size] as? NSNumber)?.intValue ?? 0
        guard size > 0, size < 300_000_000 else { throw CocoaError(.fileReadTooLarge) }
        guard WelcomeClip(url: source) != nil else { throw CocoaError(.fileReadCorruptFile) }
        try? FileManager.default.removeItem(at: url)
        try FileManager.default.copyItem(at: source, to: url)
    }

    static func remove() {
        try? FileManager.default.removeItem(at: url)
    }

    let duration: TimeInterval
    private let reader: AVAssetReader
    private let output: AVAssetReaderTrackOutput
    private var current: CGImage?
    private var pending: CMSampleBuffer?

    init?(url: URL) {
        let asset = AVURLAsset(url: url)
        guard let track = asset.tracks(withMediaType: .video).first,
              let reader = try? AVAssetReader(asset: asset) else { return nil }
        let length = asset.duration.seconds
        guard length.isFinite, length > 0.2 else { return nil }
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        ])
        output.alwaysCopiesSampleData = false
        guard reader.canAdd(output) else { return nil }
        reader.add(output)
        reader.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: min(length, Self.maxDuration), preferredTimescale: 600))
        guard reader.startReading() else { return nil }
        self.reader = reader
        self.output = output
        self.duration = min(length, Self.maxDuration)
    }

    deinit {
        reader.cancelReading()
    }

    func image(at elapsed: TimeInterval) -> CGImage? {
        while true {
            if pending == nil {
                guard reader.status == .reading, let next = output.copyNextSampleBuffer() else { return current }
                pending = next
            }
            guard let sample = pending else { return current }
            let pts = CMSampleBufferGetPresentationTimeStamp(sample).seconds
            if pts.isFinite && pts > elapsed && current != nil { return current }
            pending = nil
            if let pb = CMSampleBufferGetImageBuffer(sample) {
                var img: CGImage?
                VTCreateCGImageFromCVPixelBuffer(pb, options: nil, imageOut: &img)
                if let img { current = img }
            }
        }
    }
}

struct PickedMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let copy = FileManager.default.temporaryDirectory.appendingPathComponent("pick-\(UUID().uuidString).mov")
            try FileManager.default.copyItem(at: received.file, to: copy)
            return PickedMovie(url: copy)
        }
    }
}
