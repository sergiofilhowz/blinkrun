@_exported import Foundation

// A picture in memory that others may have too. Here it's the app's alone.

public struct IOSurfacePropertyKey: RawRepresentable, Hashable, Sendable {
    public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let allocSize = Self(rawValue: "IOSurfaceAllocSize"), width = Self(rawValue: "IOSurfaceWidth"), height = Self(rawValue: "IOSurfaceHeight"), bytesPerRow = Self(rawValue: "IOSurfaceBytesPerRow"), bytesPerElement = Self(rawValue: "IOSurfaceBytesPerElement"), elementWidth = Self(rawValue: "IOSurfaceElementWidth"), elementHeight = Self(rawValue: "IOSurfaceElementHeight"), offset = Self(rawValue: "IOSurfaceOffset"), pixelFormat = Self(rawValue: "IOSurfacePixelFormat"), name = Self(rawValue: "IOSurfaceName")
}
public struct IOSurfaceLockOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let readOnly = Self(rawValue: 1), avoidSync = Self(rawValue: 2) }
open class IOSurface: NSObject, @unchecked Sendable {
    public let width: Int, height: Int, bytesPerRow: Int, bytesPerElement: Int, pixelFormat: OSType, allocationSize: Int, baseAddress: UnsafeMutableRawPointer
    open private(set) var seed: UInt32 = 0
    private var notes: [String: Any] = [:]
    /// Each with its own rows; the memory is that of who is kept, if anybody.
    @_spi(Modules) public let planes: [(UnsafeMutableRawPointer, Int, Int, Int)]
    private let kept: AnyObject?
    @_spi(Modules) public init(_ at: UnsafeMutableRawPointer, _ size: Int, _ w: Int, _ h: Int, _ row: Int, _ element: Int, _ f: OSType, _ planes: [(UnsafeMutableRawPointer, Int, Int, Int)], keeping: AnyObject) {
        (baseAddress, allocationSize, width, height, bytesPerRow, bytesPerElement, pixelFormat, self.planes, kept) = (at, size, w, h, row, element, f, planes, keeping)
    }
    public init?(properties p: [IOSurfacePropertyKey: Any]) {
        func number(_ k: IOSurfacePropertyKey) -> Int? { (p[k] as? NSNumber)?.intValue }
        guard let w = number(.width), let h = number(.height), w > 0, h > 0 else { return nil }
        let e = number(.bytesPerElement) ?? 4, row = number(.bytesPerRow) ?? (w * e + 63) / 64 * 64, n = max(number(.allocSize) ?? 0, row * h)
        (width, height, bytesPerElement, bytesPerRow, pixelFormat, allocationSize) = (w, h, e, row, OSType(truncatingIfNeeded: number(.pixelFormat) ?? 0), n)
        (planes, kept) = ([], nil)
        baseAddress = .allocate(byteCount: n, alignment: 64); baseAddress.initializeMemory(as: UInt8.self, repeating: 0, count: n)
    }
    deinit { if kept == nil { baseAddress.deallocate() } }
    open var planeCount: Int { planes.count }
    open func widthOfPlane(at i: Int) -> Int { planes[i].1 }
    open func heightOfPlane(at i: Int) -> Int { planes[i].2 }
    open func bytesPerRowOfPlane(at i: Int) -> Int { planes[i].3 }
    open func baseAddressOfPlane(at i: Int) -> UnsafeMutableRawPointer { planes[i].0 }
    @discardableResult open func lock(options o: IOSurfaceLockOptions = [], seed s: UnsafeMutablePointer<UInt32>?) -> kern_return_t { s?.pointee = seed; return 0 }
    @discardableResult open func unlock(options o: IOSurfaceLockOptions = [], seed s: UnsafeMutablePointer<UInt32>?) -> kern_return_t { if !o.contains(.readOnly) { seed += 1 }; s?.pointee = seed; return 0 }
    open func attachment(forKey k: String) -> Any? { notes[k] }
    open func setAttachment(_ v: Any, forKey k: String) { notes[k] = v }
    open func removeAttachment(forKey k: String) { notes[k] = nil }
    open func allAttachments() -> [String: Any]? { notes }
    open var isInUse: Bool { false }
}
public typealias IOSurfaceRef = IOSurface
public typealias IOSurfaceID = UInt32
public func IOSurfaceGetWidth(_ s: IOSurfaceRef) -> Int { s.width }
public func IOSurfaceGetHeight(_ s: IOSurfaceRef) -> Int { s.height }
public func IOSurfaceGetBytesPerRow(_ s: IOSurfaceRef) -> Int { s.bytesPerRow }
public func IOSurfaceGetBaseAddress(_ s: IOSurfaceRef) -> UnsafeMutableRawPointer { s.baseAddress }
public func IOSurfaceGetPixelFormat(_ s: IOSurfaceRef) -> OSType { s.pixelFormat }
public func IOSurfaceLock(_ s: IOSurfaceRef, _ o: IOSurfaceLockOptions, _ p: UnsafeMutablePointer<UInt32>?) -> kern_return_t { s.lock(options: o, seed: p) }
public func IOSurfaceUnlock(_ s: IOSurfaceRef, _ o: IOSurfaceLockOptions, _ p: UnsafeMutablePointer<UInt32>?) -> kern_return_t { s.unlock(options: o, seed: p) }
