import Foundation
import Native

// What a connection says of itself: how it was made, and what went over it while somebody counted. The numbers are the system's own
// (`TCP_INFO`) and the clock's; a connection that nobody asks about only keeps when it began.
//
// Steps are told in whole milliseconds, as there: one within this machine took none, and its trips one. UNMEASURED: the numbers of a path
// to another computer, and what the lines of `debugDescription` are like.

extension NWConnection {
    public struct EstablishmentReport: Sendable, CustomDebugStringConvertible {
        public struct Resolution: Sendable {
            public enum Source: Sendable { case query, cache, expiredCache }
            public enum DNSProtocol: Sendable { case unknown, udp, tcp, tls, https }
            public let source: Source, duration: TimeInterval, endpointCount: Int, successfulEndpoint: NWEndpoint, preferredEndpoint: NWEndpoint
            public internal(set) var dnsProtocol = DNSProtocol.udp
        }
        public struct Handshake: Sendable { public let definition: NWProtocolDefinition, handshakeDuration: TimeInterval, handshakeRTT: TimeInterval }
        public let duration: TimeInterval, attemptStartedAfterInterval: TimeInterval, previousAttemptCount: Int
        public internal(set) var usedProxy = false, proxyConfigured = false, proxyEndpoint: NWEndpoint?
        public let resolutions: [Resolution], handshakes: [Handshake]
        public var debugDescription: String { "Establishment Report: duration \(duration)s, attempt started after \(attemptStartedAfterInterval)s, previous attempt count \(previousAttemptCount), resolutions: \(resolutions), handshakes: \(handshakes)" }
    }
    public struct DataTransferReport: Sendable, CustomDebugStringConvertible {
        public struct PathReport: Sendable {
            public let interface: NWInterface
            public internal(set) var radioType: NWInterface.RadioType?
            public internal(set) var receivedIPPacketCount: UInt64 = 0, sentIPPacketCount: UInt64 = 0, receivedTransportByteCount: UInt64 = 0, receivedTransportDuplicateByteCount: UInt64 = 0, receivedTransportOutOfOrderByteCount: UInt64 = 0
            public internal(set) var sentTransportByteCount: UInt64 = 0, retransmittedTransportByteCount: UInt64 = 0, transportSmoothedRTT: TimeInterval = 0, transportMinimumRTT: TimeInterval = 0, transportRTTVariance: TimeInterval = 0
            public internal(set) var receivedApplicationByteCount: UInt64 = 0, sentApplicationByteCount: UInt64 = 0
            init(_ i: NWInterface) { interface = i }
        }
        public let duration: TimeInterval, aggregatePathReport: PathReport, pathReports: [PathReport]
        public var debugDescription: String { "Data Transfer Report: duration \(duration)s, paths: \(pathReports)" }
    }
    public class PendingDataTransferReport: @unchecked Sendable {
        private let connection: NWConnection, began = _now(0)
        private var from: Counts, collected = false
        init(_ c: NWConnection) { (connection, from) = (c, c.counts) }
        /// Ends the counting; once only.
        public func collect(queue: DispatchQueue, completion: @escaping @Sendable (DataTransferReport) -> Void) {
            guard !collected else { return }
            collected = true
            let now = connection.counts, seconds = Double(_now(0) - began) / 1e9
            var p = DataTransferReport.PathReport(connection.isNear ? .loopback : connection.currentPath?.availableInterfaces.first ?? .loopback)
            (p.receivedApplicationByteCount, p.sentApplicationByteCount) = (now.took - from.took, now.gave - from.gave)
            let (a, b) = (from.net, now.net)
            (p.receivedTransportByteCount, p.sentTransportByteCount, p.retransmittedTransportByteCount) = (b.came - a.came, b.sent - a.sent, b.again - a.again)
            (p.receivedIPPacketCount, p.sentIPPacketCount, p.receivedTransportOutOfOrderByteCount) = (b.packetsIn - a.packetsIn, b.packetsOut - a.packetsOut, b.disordered - a.disordered)
            (p.transportSmoothedRTT, p.transportMinimumRTT, p.transportRTTVariance) = (whole(b.trip, .up), whole(b.least, .up), whole(b.varies, .down))
            let r = DataTransferReport(duration: seconds, aggregatePathReport: p, pathReports: now.isOpen ? [p] : [])
            queue.async { completion(r) }
        }
    }
    /// What has gone over it since it began: as the app has it, and as the net has it
    struct Counts { var took: UInt64 = 0, gave: UInt64 = 0, net = _Traffic(), isOpen = false }

    public func startDataTransferReport() -> PendingDataTransferReport { PendingDataTransferReport(self) }
    /// Nothing for one that was never ready
    public func requestEstablishmentReport(queue: DispatchQueue, completion: @escaping @Sendable (EstablishmentReport?) -> Void) { let r = report; queue.async { completion(r) } }
}

/// Seconds, in whole milliseconds
func whole(_ t: TimeInterval, _ r: FloatingPointRoundingRule) -> TimeInterval { (t * 1000).rounded(r) / 1000 }
