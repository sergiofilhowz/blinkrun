import ARKit
import CarPlay
import CFNetwork
import ClassKit
import CoreMIDI
import CoreNFC
import GLKit
import Messages
import MusicKit
import QuickLookThumbnailing
import XCTest

/// Frameworks that few apps have, as far as they do something without hardware or an account
@MainActor final class RareTests: XCTestCase {
    func testTurnsOfGLKitAreThoseOfItsMatrices() {
        let q = GLKQuaternionMakeWithAngleAndAxis(.pi / 2, 0, 0, 1), v = GLKVector3Make(1, 2, 3)
        let a = GLKQuaternionRotateVector3(q, v), b = GLKMatrix3MultiplyVector3(GLKMatrix3MakeWithQuaternion(q), v), c = GLKMatrix4MultiplyVector3(GLKMatrix4MakeZRotation(.pi / 2), v)
        for r in [a, b, c] { XCTAssertEqual(r.x, -2, accuracy: 1e-5); XCTAssertEqual(r.y, 1, accuracy: 1e-5); XCTAssertEqual(r.z, 3, accuracy: 1e-5) }
        XCTAssertEqual(GLKQuaternionAngle(q), .pi / 2, accuracy: 1e-5)
        var can = false
        let m = GLKMatrix4Translate(GLKMatrix4MakeScale(2, 4, 8), 1, 2, 3), back = GLKMatrix4MultiplyVector3WithTranslation(GLKMatrix4Invert(m, &can), GLKMatrix4MultiplyVector3WithTranslation(m, v))
        XCTAssertTrue(can)
        XCTAssertEqual(back.y, 2, accuracy: 1e-5)
        XCTAssertEqual([m.m30, m.m31, m.m32], [2, 8, 24])
        _ = GLKMatrix4Invert(GLKMatrix4MakeScale(1, 0, 1), &can)
        XCTAssertFalse(can)
    }

    func testAMessageOfHTTPIsReadPieceByPiece() {
        let m = CFHTTPMessageCreateEmpty(nil, false).takeRetainedValue()
        for (i, piece) in ["HTTP/1.1 200 OK\r\nContent-Ty", "pe: text/plain\r\n\r\nab", "c"].enumerated() {
            let d = Data(piece.utf8)
            XCTAssertTrue(d.withUnsafeBytes { CFHTTPMessageAppendBytes(m, $0.baseAddress!.assumingMemoryBound(to: UInt8.self), d.count) })
            XCTAssertEqual(CFHTTPMessageIsHeaderComplete(m), i > 0)
        }
        XCTAssertEqual(CFHTTPMessageGetResponseStatusCode(m), 200)
        XCTAssertEqual(CFHTTPMessageCopyHeaderFieldValue(m, "content-type" as CFString)?.takeRetainedValue() as String?, "text/plain")
        XCTAssertEqual(CFHTTPMessageCopyBody(m)?.takeRetainedValue() as Data?, Data("abc".utf8))
    }

    func testNotesGoFromASourceToWhoIsConnected() {
        var client = MIDIClientRef(), port = MIDIPortRef(), source = MIDIEndpointRef()
        let heard = expectation(description: "heard")
        XCTAssertEqual(MIDIClientCreateWithBlock("Test" as CFString, &client, nil), 0)
        XCTAssertEqual(MIDISourceCreate(client, "Keys" as CFString, &source), 0)
        XCTAssertEqual(MIDIInputPortCreateWithBlock(client, "In" as CFString, &port) { l, _ in
            XCTAssertEqual(l.pointee.numPackets, 1)
            XCTAssertEqual([l.pointee.packet.data.0, l.pointee.packet.data.1, l.pointee.packet.data.2], [0x90, 60, 100])
            heard.fulfill()
        }, 0)
        XCTAssertEqual(MIDIPortConnectSource(port, source, nil), 0)
        var l = MIDIPacketList()
        _ = MIDIPacketListAdd(&l, MemoryLayout<MIDIPacketList>.size, MIDIPacketListInit(&l), 0, 3, [0x90, 60, 100])
        XCTAssertEqual(MIDIReceived(source, &l), 0)
        wait(for: [heard], timeout: 5)
        XCTAssertEqual(MIDIClientDispose(client), 0)
    }

    func testWhatATagSaysIsWrittenShort() throws {
        let link = try XCTUnwrap(NFCNDEFPayload.wellKnownTypeURIPayload(string: "https://www.example.com"))
        XCTAssertEqual(link.typeNameFormat, .nfcWellKnown)
        XCTAssertEqual(link.type, Data("U".utf8))
        XCTAssertEqual(link.payload, Data([2]) + Data("example.com".utf8))
        XCTAssertEqual(link.wellKnownTypeURIPayload()?.absoluteString, "https://www.example.com")
        XCTAssertFalse(NFCNDEFReaderSession.readingAvailable)
    }

    func testASimulatorHasNoRoomBeforeIt() {
        XCTAssertFalse(ARWorldTrackingConfiguration.isSupported)
        let v = ARSCNView(frame: CGRect(x: 0, y: 0, width: 100, height: 100)), ball = SCNNode(geometry: SCNSphere(radius: 0.1))
        v.scene.rootNode.addChildNode(ball)
        XCTAssertNil(v.session.currentFrame)
        XCTAssertNil(v.anchor(for: ball))
        var t = matrix_identity_float4x4
        t.columns.3.z = -0.5
        let a = ARAnchor(name: "ball", transform: t)
        XCTAssertEqual(a.name, "ball")
        XCTAssertEqual(a.transform.columns.3.z, -0.5)
    }

    func testPagesForACarHoldWhatIsPutInThem() {
        let a = CPListItem(text: "A", detailText: "B"), t = CPListTemplate(title: "Songs", sections: [CPListSection(items: [a, CPListItem(text: "C", detailText: nil)], header: "All", sectionIndexTitle: nil)])
        XCTAssertEqual(t.sectionCount, 1)
        XCTAssertEqual(t.itemCount, 2)
        XCTAssertEqual(t.sections[0].index(of: a), 0)
        a.setDetailText("D")
        XCTAssertEqual(a.detailText, "D")
        let tabs = CPTabBarTemplate(templates: [t])
        XCTAssertTrue(tabs.selectedTemplate === t)
    }

    func testALayoutOfAMessageIsCopied() {
        let t = MSMessageTemplateLayout(), m = MSMessage(session: MSSession())
        t.caption = "Your turn"
        m.layout = t
        m.url = URL(string: "https://example.com/?move=3")
        XCTAssertNotNil(m.session)
        XCTAssertEqual((t.copy() as? MSMessageTemplateLayout)?.caption, "Your turn")
        XCTAssertEqual((m.layout as? MSMessageTemplateLayout)?.caption, "Your turn")
    }

    func testAnActivityOfAClassIsCounted() {
        let c = CLSContext(type: .chapter, identifier: "one", title: "One"), a = c.createNewActivity()
        a.start()
        a.addProgressRange(fromStart: 0, toEnd: 0.5)
        a.stop()
        XCTAssertEqual(a.progress, 0.5)
        XCTAssertFalse(a.isStarted)
        XCTAssertTrue(c.currentActivity === a)
        let s = CLSScoreItem(identifier: "s", title: "Score", score: 3, maxScore: 4)
        XCTAssertEqual(s.normalizedScore, 0.75)
    }

    func testASongOfAppleMusicIsReadFromJSON() throws {
        let json = #"{"id":"1","type":"songs","attributes":{"name":"Rain","artistName":"B","albumName":"C","durationInMillis":61500,"genreNames":["Pop"],"artwork":{"url":"https://example.com/{w}x{h}.jpg","width":3000,"height":2000}}}"#
        let s = try JSONDecoder().decode(MusicKit.Song.self, from: Data(json.utf8))
        XCTAssertEqual(s.title, "Rain")
        XCTAssertEqual(s.duration, 61.5)
        XCTAssertEqual(s.artwork?.url(width: 30, height: 20)?.absoluteString, "https://example.com/30x20.jpg")
    }

    func testAPictureOfAPictureIsSmaller() async throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("wide.png"), f = UIGraphicsImageRendererFormat()
        f.scale = 1
        try UIGraphicsImageRenderer(size: CGSize(width: 300, height: 150), format: f).pngData { c in UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 300, height: 150)) }.write(to: u)
        let r = try await QLThumbnailGenerator.shared.generateBestRepresentation(for: .init(fileAt: u, size: CGSize(width: 60, height: 60), scale: 2, representationTypes: .thumbnail))
        XCTAssertEqual(r.type, .thumbnail)
        XCTAssertEqual(r.cgImage.width, 120)
        XCTAssertEqual(r.cgImage.height, 60)
    }
}
