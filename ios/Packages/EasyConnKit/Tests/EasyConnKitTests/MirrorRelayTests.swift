import XCTest
@testable import EasyConnKit

final class MirrorRelayTests: XCTestCase {
    func testConfigRoundTrip() {
        let c = RelayConfig(width: 800, height: 416, fps: 25, bitrate: 2_500_000, keyIntervalSec: 1)
        XCTAssertEqual(RelayConfig(c.encoded), c)
        XCTAssertNil(RelayConfig(Data([1, 2, 3])))
    }

    func testParserHandlesSplitAndJoinedMessages() {
        let a = RelayWire.pack(.keyFrame, Data([0, 0, 0, 1, 0x65]))
        let b = RelayWire.pack(.frame, Data(repeating: 7, count: 300))
        let all = a + b
        var p = RelayParser()
        var got = [(RelayKind, Data)]()
        for i in stride(from: 0, to: all.count, by: 7) {
            got += p.feed(all.subdata(in: i..<min(i + 7, all.count)))
        }
        XCTAssertEqual(got.count, 2)
        XCTAssertEqual(got[0].0, .keyFrame)
        XCTAssertEqual(got[0].1, Data([0, 0, 0, 1, 0x65]))
        XCTAssertEqual(got[1].0, .frame)
        XCTAssertEqual(got[1].1.count, 300)
    }

    func testParserRejectsGarbage() {
        var p = RelayParser()
        XCTAssertTrue(p.feed(Data("GET / HTTP/1.1\r\n".utf8)).isEmpty)
        XCTAssertTrue(p.broken)
    }

    func testServerAndClientExchangeFrames() throws {
        let cfg = RelayConfig(width: 800, height: 416, fps: 20, bitrate: 1_600_000, keyIntervalSec: 1)
        let server = MirrorRelayServer(port: 10951) { cfg }
        let attached = expectation(description: "attached")
        let received = expectation(description: "frames")
        let keyAsked = expectation(description: "key request")
        let pulled = expectation(description: "frame request")
        var frames = [(Data, Bool)]()
        let lock = NSLock()
        server.onClientChange = { on in if on { attached.fulfill() } }
        server.onAccessUnit = { au, key in
            lock.lock(); frames.append((au, key)); let n = frames.count; lock.unlock()
            if n == 2 { received.fulfill() }
        }
        try server.start()
        defer { server.stop() }

        let client = MirrorRelayClient()
        client.onKeyFrameRequest = { keyAsked.fulfill() }
        client.onFrameRequest = { pulled.fulfill() }
        let gotConfig = expectation(description: "config")
        client.connect(port: 10951) { c in
            XCTAssertEqual(c, cfg)
            gotConfig.fulfill()
        }
        wait(for: [gotConfig, attached], timeout: 5)
        client.send(Data([0, 0, 0, 1, 0x67]), key: true)
        client.send(Data([0, 0, 0, 1, 0x41]), key: false)
        wait(for: [received], timeout: 5)
        lock.lock()
        XCTAssertTrue(frames[0].1)
        XCTAssertFalse(frames[1].1)
        lock.unlock()
        server.requestKeyFrame()
        wait(for: [keyAsked], timeout: 5)
        server.requestFrame()
        wait(for: [pulled], timeout: 5)
        client.close()
    }

    func testClientFailsFastWithoutServer() {
        let done = expectation(description: "no server")
        let client = MirrorRelayClient()
        client.connect(port: 10959, timeout: 1) { c in
            XCTAssertNil(c)
            done.fulfill()
        }
        wait(for: [done], timeout: 4)
        client.close()
    }
}
