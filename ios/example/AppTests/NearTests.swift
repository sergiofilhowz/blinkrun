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
        var got: [String] = [], joined: XCTestExpectation?, heard: XCTestExpectation?
        init(_ n: String) { id = MCPeerID(displayName: n); session = MCSession(peer: id, securityIdentity: nil, encryptionPreference: .none); super.init(); session.delegate = self }
        func session(_ s: MCSession, peer p: MCPeerID, didChange state: MCSessionState) { got.append("\(p.displayName) \(state.rawValue)"); if state == .connected { joined?.fulfill() } }
        func session(_ s: MCSession, didReceive d: Data, fromPeer p: MCPeerID) { got.append("\(p.displayName): \(String(decoding: d, as: UTF8.self))"); heard?.fulfill() }
        func session(_ s: MCSession, didReceive: InputStream, withName: String, fromPeer: MCPeerID) {}
        func session(_ s: MCSession, didStartReceivingResourceWithName: String, fromPeer: MCPeerID, with: Progress) {}
        func session(_ s: MCSession, didFinishReceivingResourceWithName: String, fromPeer: MCPeerID, at: URL?, withError: (any Error)?) {}
        func advertiser(_ a: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer p: MCPeerID, withContext c: Data?, invitationHandler f: @escaping (Bool, MCSession?) -> Void) { f(true, session) }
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
        XCTAssertEqual(CBUUID(string: "0000180D-0000-1000-8000-00805F9B34FB").uuidString, "180D")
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
    func testACallOfTheAppsOwnIsMadeAndEnded() async throws {
        final class Ear: NSObject, CXProviderDelegate, CXCallObserverDelegate, @unchecked Sendable {
            var said: [String] = []
            func providerDidReset(_ p: CXProvider) {}
            func provider(_ p: CXProvider, perform a: CXStartCallAction) { said.append("start \(a.handle.value)"); a.fulfill() }
            func provider(_ p: CXProvider, perform a: CXEndCallAction) { said.append("end"); a.fulfill() }
            func callObserver(_ o: CXCallObserver, callChanged c: CXCall) { said.append("out \(c.isOutgoing) on \(c.hasConnected) over \(c.hasEnded)") }
        }
        let p = CXProvider(configuration: CXProviderConfiguration()), e = Ear(), c = CXCallController(), id = UUID()
        p.setDelegate(e, queue: nil)
        c.callObserver.setDelegate(e, queue: nil)
        try await c.request(CXTransaction(action: CXStartCallAction(call: id, handle: CXHandle(type: .generic, value: "Ann"))))
        try await Task.sleep(for: .milliseconds(100))
        p.reportOutgoingCall(with: id, connectedAt: nil)
        try await c.request(CXTransaction(action: CXEndCallAction(call: id)))
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(e.said, ["out true on false over false", "start Ann", "out true on true over false", "end", "out true on true over true"])
        XCTAssertTrue(c.callObserver.calls.isEmpty)
        do { try await c.request(CXTransaction(action: CXEndCallAction(call: id))); XCTFail("ended twice") } catch { XCTAssertEqual((error as? CXErrorCodeRequestTransactionError)?.code, .unknownCallUUID) }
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
}
