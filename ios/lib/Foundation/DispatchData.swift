import Dispatch

extension DispatchData: DataProtocol {
    public struct Region: DataProtocol, ContiguousBytes {
        let bytes: UnsafeRawBufferPointer, from: Int, owner: DispatchData
        public var startIndex: Int { from }
        public var endIndex: Int { from + bytes.count }
        public var regions: CollectionOfOne<Region> { CollectionOfOne(self) }
        public subscript(at: Int) -> UInt8 { precondition(at >= startIndex && at < endIndex, "Index out of range"); return bytes[at - from] }
        public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try withExtendedLifetime(owner) { try body(bytes) } }
    }
    public var regions: [Region] { _pieces.map { Region(bytes: $0.0, from: $0.1, owner: self) } }
}

/// How C has it
public typealias dispatch_data_t = __DispatchData
public final class __DispatchData: NSObject, @unchecked Sendable { public let _data: DispatchData; init(_ d: DispatchData) { _data = d } }
extension DispatchData: ObjectBridged { public func _bridgeToObjectiveC() -> __DispatchData { __DispatchData(self) }; public static func from(_ o: __DispatchData) -> DispatchData? { o._data } }
