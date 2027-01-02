import AdSupport
import CallKit
import CoreBluetooth
import CoreTelephony
import DeviceCheck
import MobileCoreServices
import MultipeerConnectivity
import WatchConnectivity
import XCTest

/// What a phone without radio, watch, camera or account says of other things and other phones.
@MainActor final class NearTests: XCTestCase {
    private final class Peer: NSObject, MCSessionDelegate, MCNearbyServiceAdvertiserDelegate, MCNearbyServiceBrowserDelegate, @unchecked Sendable {
        let id: MCPeerID, session: MCSession
        var got: [String] = [], joined: XCTestExpectation?, heard: XCTestExpectation?, left: XCTestExpectation?, takes = true, slow: UInt32 = 0
        init(_ n: String) { id = MCPeerID(displayName: n); session = MCSession(peer: id, securityIdentity: nil, encryptionPreference: .none); super.init(); session.delegate = self }
        func session(_ s: MCSession, peer p: MCPeerID, didChange state: MCSessionState) { got.append("\(p.displayName) \(state.rawValue)"); if state == .connected { joined?.fulfill() } else if state == .notConnected { left?.fulfill() } }
        func session(_ s: MCSession, didReceive d: Data, fromPeer p: MCPeerID) { got.append("\(p.displayName): \(String(decoding: d, as: UTF8.self))"); heard?.fulfill() }
        func session(_ s: MCSession, didReceive i: InputStream, withName n: String, fromPeer p: MCPeerID) {
            i.open()
            // Meanwhile more comes than a stream holds.
            usleep(100_000)
            var all = 0, room = [UInt8](repeating: 0, count: 5000)
            while case let k = i.read(&room, maxLength: 5000), k > 0 { all += k; if slow > 0 { usleep(slow) } }
            got.append("\(n) of \(p.displayName): \(all)")
            heard?.fulfill()
        }
        func session(_ s: MCSession, didStartReceivingResourceWithName n: String, fromPeer p: MCPeerID, with: Progress) { got.append("\(n) begins") }
        func session(_ s: MCSession, didFinishReceivingResourceWithName n: String, fromPeer p: MCPeerID, at url: URL?, withError e: (any Error)?) { got.append("\(n): \(url.flatMap { try? Data(contentsOf: $0) }?.count ?? -1)"); heard?.fulfill() }
        func advertiser(_ a: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer p: MCPeerID, withContext c: Data?, invitationHandler f: @escaping (Bool, MCSession?) -> Void) { f(takes, takes ? session : nil) }
        func browser(_ b: MCNearbyServiceBrowser, foundPeer p: MCPeerID, withDiscoveryInfo i: [String: String]?) { b.invitePeer(p, to: session, withContext: nil, timeout: 10) }
        func browser(_ b: MCNearbyServiceBrowser, lostPeer: MCPeerID) {}
    }
    func testAWatchThatIsNotThereIsNotReached() throws {
        final class Ear: NSObject, WCSessionDelegate, @unchecked Sendable {
            var said: XCTestExpectation?, state = WCSessionActivationState.notActivated
            func session(_ s: WCSession, activationDidCompleteWith a: WCSessionActivationState, error: (any Error)?) { state = a; said?.fulfill() }
            func sessionDidBecomeInactive(_ s: WCSession) {}
            func sessionDidDeactivate(_ s: WCSession) {}
        }
        let e = Ear(), s = WCSession.default
        e.said = expectation(description: "open")
        s.delegate = e
        s.activate()
        wait(for: [e.said!], timeout: 5)
        XCTAssertEqual(e.state, .activated)
        XCTAssertFalse(s.isPaired || s.isReachable || s.isWatchAppInstalled)
        XCTAssertThrowsError(try s.updateApplicationContext(["a": 1])) { XCTAssertEqual(($0 as? WCError)?.code, .deviceNotPaired) }
    }
    func testBluetoothIsNotSupported() {
        final class Ear: NSObject, CBCentralManagerDelegate { var said: XCTestExpectation?; func centralManagerDidUpdateState(_ c: CBCentralManager) { XCTAssertEqual(c.state, .unsupported); said?.fulfill() } }
        let e = Ear()
        e.said = expectation(description: "state")
        let c = CBCentralManager(delegate: e, queue: nil)
        XCTAssertEqual(c.state, .unknown)
        wait(for: [e.said!], timeout: 5)
        XCTAssertEqual(CBUUID(string: "180d"), CBUUID(string: "0000180D-0000-1000-8000-00805F9B34FB"))
        XCTAssertEqual(CBUUID(string: "0000180D-0000-1000-8000-00805F9B34FB").uuidString, "0000180D-0000-1000-8000-00805F9B34FB")
        XCTAssertEqual(CBUUID(string: "180d").description, "Heart Rate")
        XCTAssertEqual(CBUUID(string: "71DA3FD1-7E10-41C1-B16F-4430B506CDE7").uuidString, "71DA3FD1-7E10-41C1-B16F-4430B506CDE7")
    }
    func testNobodyKnowsThePhone() async {
        XCTAssertNil(CTTelephonyNetworkInfo().currentRadioAccessTechnology)
        XCTAssertEqual(ASIdentifierManager.shared().advertisingIdentifier.uuidString, "00000000-0000-0000-0000-000000000000")
        XCTAssertFalse(DCDevice.current.isSupported)
        do { _ = try await DCDevice.current.generateToken(); XCTFail("a token") } catch { XCTAssertEqual((error as? DCError)?.code, .featureUnsupported) }
    }
    func testKindsOfFilesByTheirOldNames() {
        let png = UTTypeCreatePreferredIdentifierForTag(kUTTagClassFilenameExtension, "png" as CFString, nil)?.takeRetainedValue()
        XCTAssertEqual(png.map { $0 as String }, "public.png")
        XCTAssertTrue(UTTypeConformsTo(png!, kUTTypeImage))
        XCTAssertEqual(UTTypeCopyPreferredTagWithClass("public.jpeg" as CFString, kUTTagClassMIMEType)?.takeRetainedValue() as String?, "image/jpeg")
    }
    func testASimulatorTakesNoCalls() async throws {
        let p = CXProvider(configuration: CXProviderConfiguration()), c = CXCallController(), id = UUID()
        do { try await c.request(CXTransaction(action: CXStartCallAction(call: id, handle: CXHandle(type: .generic, value: "Ann")))); XCTFail("somebody is called") } catch { XCTAssertEqual((error as? CXErrorCodeRequestTransactionError)?.code, .unentitled) }
        do { try await p.reportNewIncomingCall(with: id, update: CXCallUpdate()); XCTFail("somebody calls") } catch { XCTAssertEqual((error as NSError).domain, CXErrorDomain) }
        XCTAssertTrue(c.callObserver.calls.isEmpty)
    }
    func testTwoPeersOfOneAppFindEachOther() throws {
        let a = Peer("Ann"), b = Peer("Ben")
        (a.joined, b.joined, b.heard) = (expectation(description: "a"), expectation(description: "b"), expectation(description: "heard"))
        let out = MCNearbyServiceAdvertiser(peer: b.id, discoveryInfo: nil, serviceType: "blink-test"), look = MCNearbyServiceBrowser(peer: a.id, serviceType: "blink-test")
        (out.delegate, look.delegate) = (b, a)
        out.startAdvertisingPeer()
        look.startBrowsingForPeers()
        wait(for: [a.joined!, b.joined!], timeout: 10)
        XCTAssertEqual(a.session.connectedPeers.map(\.displayName), ["Ben"])
        try a.session.send(Data("hello".utf8), toPeers: a.session.connectedPeers, with: .reliable)
        wait(for: [b.heard!], timeout: 5)
        XCTAssertEqual(b.got.last, "Ann: hello")
        XCTAssertEqual(a.got, ["Ben 1", "Ben 2"])
        out.stopAdvertisingPeer()
        look.stopBrowsingForPeers()
        a.session.disconnect()
    }
    /// What each of two hears, in the order of Apple's simulator.
    func testWhatTwoPeersHearInWhichOrder() throws {
        final class Log: @unchecked Sendable { var all: [String] = [], over: XCTestExpectation? }
        final class One: NSObject, MCSessionDelegate, MCNearbyServiceAdvertiserDelegate, MCNearbyServiceBrowserDelegate, @unchecked Sendable {
            let id: MCPeerID, session: MCSession, log: Log
            init(_ n: String, _ l: Log) { id = MCPeerID(displayName: n); session = MCSession(peer: id, securityIdentity: nil, encryptionPreference: .none); log = l; super.init(); session.delegate = self }
            private func say(_ t: String) { log.all.append("\(id.displayName): \(t)") }
            func session(_ s: MCSession, peer p: MCPeerID, didChange state: MCSessionState) { say("\(p.displayName) \(state.rawValue) of \(s.connectedPeers.count) main \(Thread.isMainThread)"); if state == .connected { log.over?.fulfill() } }
            func session(_ s: MCSession, didReceive d: Data, fromPeer p: MCPeerID) { say("got \(d.count) of \(p.displayName)"); log.over?.fulfill() }
            func session(_ s: MCSession, didReceive: InputStream, withName n: String, fromPeer: MCPeerID) {}
            func session(_ s: MCSession, didStartReceivingResourceWithName n: String, fromPeer: MCPeerID, with: Progress) {}
            func session(_ s: MCSession, didFinishReceivingResourceWithName n: String, fromPeer: MCPeerID, at u: URL?, withError e: (any Error)?) {}
            func advertiser(_ a: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer p: MCPeerID, withContext c: Data?, invitationHandler f: @escaping (Bool, MCSession?) -> Void) { say("invited by \(p.displayName) \(c?.count ?? -1)"); f(true, session) }
            func browser(_ b: MCNearbyServiceBrowser, foundPeer p: MCPeerID, withDiscoveryInfo i: [String: String]?) { say("found \(p.displayName) \(i ?? [:])"); b.invitePeer(p, to: session, withContext: Data([1, 2]), timeout: 10) }
            func browser(_ b: MCNearbyServiceBrowser, lostPeer p: MCPeerID) { say("lost \(p.displayName)"); log.over?.fulfill() }
        }
        let log = Log(), a = One("Ann", log), b = One("Ben", log)
        let out = MCNearbyServiceAdvertiser(peer: b.id, discoveryInfo: ["v": "1"], serviceType: "blink-test"), look = MCNearbyServiceBrowser(peer: a.id, serviceType: "blink-test")
        func waits(_ n: Int, _ body: () throws -> Void) rethrows { let e = expectation(description: "over"); e.expectedFulfillmentCount = n; log.over = e; try body(); wait(for: [e], timeout: 10); log.over = nil }
        (out.delegate, look.delegate) = (b, a)
        waits(2) { out.startAdvertisingPeer(); look.startBrowsingForPeers() }
        try waits(1) { try a.session.send(Data([1, 2, 3]), toPeers: a.session.connectedPeers, with: .reliable) }
        waits(1) { out.stopAdvertisingPeer(); b.session.disconnect() }
        func of(_ n: String) -> [String] { log.all.filter { $0.hasPrefix(n) } }
        XCTAssertEqual(of("Ann"), ["Ann: found Ben [\"v\": \"1\"]", "Ann: Ben 1 of 0 main false", "Ann: Ben 2 of 1 main false", "Ann: Ben 0 of 0 main false", "Ann: lost Ben"])
        XCTAssertEqual(of("Ben"), ["Ben: invited by Ann 2", "Ben: Ann 1 of 0 main false", "Ben: Ann 2 of 1 main false", "Ben: got 3 of Ann", "Ben: Ann 0 of 0 main false"])
        XCTAssertEqual(log.all.suffix(3), ["Ben: Ann 0 of 0 main false", "Ann: Ben 0 of 0 main false", "Ann: lost Ben"])
        XCTAssertEqual([a.session.connectedPeers, b.session.connectedPeers], [[], []])
        look.stopBrowsingForPeers()
    }
    private func join(_ a: Peer, _ others: [Peer]) -> (MCNearbyServiceBrowser, [MCNearbyServiceAdvertiser]) {
        let look = MCNearbyServiceBrowser(peer: a.id, serviceType: "blink-test"), out = others.map { MCNearbyServiceAdvertiser(peer: $0.id, discoveryInfo: nil, serviceType: "blink-test") }
        look.delegate = a
        for (one, b) in zip(out, others) { one.delegate = b; one.startAdvertisingPeer() }
        look.startBrowsingForPeers()
        return (look, out)
    }
    func testAFileAndAStreamGoToTheOther() throws {
        let a = Peer("Ann"), b = Peer("Ben")
        (a.joined, b.joined) = (expectation(description: "a"), expectation(description: "b"))
        let all = join(a, [b])
        wait(for: [a.joined!, b.joined!], timeout: 10)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("near.bin"), sent = expectation(description: "sent")
        try Data(repeating: 7, count: 300_000).write(to: file)
        b.heard = expectation(description: "file")
        let p = a.session.sendResource(at: file, withName: "film", toPeer: b.id) { e in XCTAssertNil(e); sent.fulfill() }
        wait(for: [b.heard!, sent], timeout: 10)
        XCTAssertEqual(p?.fractionCompleted, 1)
        XCTAssertEqual(b.got.suffix(2), ["film begins", "film: 300000"])
        a.heard = expectation(description: "stream")
        let o = try b.session.startStream(withName: "song", toPeer: a.id)
        o.open()
        let piece = [UInt8](repeating: 3, count: 10_000)
        var n = 0
        while n < 200_000 { n += o.write(piece, maxLength: min(10_000, 200_000 - n)) }
        o.close()
        wait(for: [a.heard!], timeout: 10)
        XCTAssertEqual(a.got.last, "song of Ben: 200000")
        XCTAssertThrowsError(try a.session.send(Data(), toPeers: [MCPeerID(displayName: "Nobody")], with: .reliable)) { e in
            let e = e as NSError
            XCTAssertEqual([e.domain, "\(e.code)", e.localizedDescription], ["MCSession", "1", "Peers (\n    Nobody\n) not connected"])
        }
        b.left = expectation(description: "left")
        a.session.disconnect()
        wait(for: [b.left!], timeout: 10)
        XCTAssertEqual(b.session.connectedPeers, [])
        withExtendedLifetime(all) {}
    }
    /// What is written faster than it is read waits, and none of it is lost: more than what lies between the two has room for.
    func testAStreamWaitsForWhoReadsSlowly() throws {
        let a = Peer("Ann"), b = Peer("Ben")
        a.slow = 500
        (a.joined, b.joined) = (expectation(description: "a"), expectation(description: "b"))
        let all = join(a, [b])
        wait(for: [a.joined!, b.joined!], timeout: 10)
        a.heard = expectation(description: "stream")
        let o = try b.session.startStream(withName: "song", toPeer: a.id)
        o.open()
        let piece = [UInt8](repeating: 3, count: 10_000)
        var n = 0
        while n < 400_000 { n += o.write(piece, maxLength: min(10_000, 400_000 - n)) }
        o.close()
        wait(for: [a.heard!], timeout: 10)
        XCTAssertEqual(a.got.last, "song of Ben: 400000")
        withExtendedLifetime(all) {}
    }
    /// Who joins is joined to all that are there, though nobody of them has asked for it.
    func testThreeAreAllJoinedAndOneDeclines() throws {
        let a = Peer("Ann"), b = Peer("Ben"), c = Peer("Cat"), d = Peer("Dan")
        d.takes = false
        for p in [a, b, c] { p.joined = expectation(description: p.id.displayName); p.joined!.expectedFulfillmentCount = 2 }
        a.left = expectation(description: "declined")
        let all = join(a, [b, c, d])
        wait(for: [a.joined!, b.joined!, c.joined!, a.left!], timeout: 10)
        XCTAssertEqual(Set(b.session.connectedPeers.map(\.displayName)), ["Ann", "Cat"])
        XCTAssertEqual(a.got.filter { $0.hasPrefix("Dan") }, ["Dan 0"])
        XCTAssertEqual(d.got, [])
        withExtendedLifetime(all) {}
    }
    func testTheSheetInvitesWhoIsPicked() async throws {
        final class Ear: NSObject, MCBrowserViewControllerDelegate {
            var said: [String] = []
            func browserViewControllerDidFinish(_ c: MCBrowserViewController) { said.append("done") }
            func browserViewControllerWasCancelled(_ c: MCBrowserViewController) { said.append("cancelled") }
            func browserViewController(_ c: MCBrowserViewController, shouldPresentNearbyPeer p: MCPeerID, withDiscoveryInfo i: [String: String]?) -> Bool { p.displayName != "Cat" }
        }
        let a = Peer("Ann"), b = Peer("Ben"), c = Peer("Cat"), e = Ear(), sheet = MCBrowserViewController(serviceType: "blink-sheet", session: a.session)
        let out = [b, c].map { MCNearbyServiceAdvertiser(peer: $0.id, discoveryInfo: nil, serviceType: "blink-sheet") }
        for (one, p) in zip(out, [b, c]) { one.delegate = p; one.startAdvertisingPeer() }
        sheet.delegate = e
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        w.rootViewController = sheet
        w.makeKeyAndVisible()
        defer { w.isHidden = true }
        let bar = try XCTUnwrap(sheet.children.first as? UINavigationController), item = try XCTUnwrap(bar.topViewController?.navigationItem), list = try XCTUnwrap(bar.topViewController?.view as? UITableView)
        for _ in 0..<200 where list.numberOfRows(inSection: 0) == 0 { try await Task.sleep(for: .milliseconds(20)) }
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(list.numberOfRows(inSection: 0), 1)
        XCTAssertEqual(item.rightBarButtonItem?.isEnabled, false)
        list.delegate?.tableView?(list, didSelectRowAt: IndexPath(row: 0, section: 0))
        for _ in 0..<200 where item.rightBarButtonItem?.isEnabled == false { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(a.session.connectedPeers.map(\.displayName), ["Ben"])
        let done = try XCTUnwrap(item.rightBarButtonItem), stop = try XCTUnwrap(item.leftBarButtonItem)
        for i in [done, stop] { UIApplication.shared.sendAction(i.action!, to: i.target, from: nil, for: nil) }
        XCTAssertEqual(e.said, ["done", "cancelled"])
    }
}
