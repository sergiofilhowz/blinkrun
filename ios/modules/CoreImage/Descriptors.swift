import CoreGraphics
import Foundation

// What is in a code that a camera saw, and where a context may paint besides its own pictures.

open class CIBarcodeDescriptor: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    fileprivate override init() { super.init() }
    static let nothing = CIBarcodeDescriptor()
    public required init?(coder: NSCoder) { unready("a code's descriptor from an archive") }
    public func encode(with coder: NSCoder) { unready("a code's descriptor in an archive") }
    public class var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    fileprivate var parts: [AnyHashable] { [] }
    open override func isEqual(_ o: Any?) -> Bool { guard let o = o as? CIBarcodeDescriptor else { return false }; return type(of: o) == type(of: self) && o.parts == parts }
    open override var hash: Int { parts.hashValue }
}
open class CIQRCodeDescriptor: CIBarcodeDescriptor, @unchecked Sendable {
    @_foreign("CIQRCodeErrorCorrectionLevel") public enum ErrorCorrectionLevel: Int, Sendable { case levelL = 76, levelM = 77, levelQ = 81, levelH = 72 }
    public let errorCorrectedPayload: Data, symbolVersion: Int, maskPattern: UInt8, errorCorrectionLevel: ErrorCorrectionLevel
    public init?(payload: Data, symbolVersion: Int, maskPattern: UInt8, errorCorrectionLevel: ErrorCorrectionLevel) {
        guard (1...40).contains(symbolVersion), maskPattern < 8 else { return nil }
        (self.errorCorrectedPayload, self.symbolVersion, self.maskPattern, self.errorCorrectionLevel) = (payload, symbolVersion, maskPattern, errorCorrectionLevel)
        super.init()
    }
    public required init?(coder: NSCoder) { nil }
    fileprivate override var parts: [AnyHashable] { [errorCorrectedPayload, symbolVersion, maskPattern, errorCorrectionLevel] }
}
open class CIAztecCodeDescriptor: CIBarcodeDescriptor, @unchecked Sendable {
    public let errorCorrectedPayload: Data, isCompact: Bool, layerCount: Int, dataCodewordCount: Int
    public init?(payload: Data, isCompact: Bool, layerCount: Int, dataCodewordCount: Int) {
        guard (1...(isCompact ? 4 : 32)).contains(layerCount), (1...(isCompact ? 64 : 2048)).contains(dataCodewordCount) else { return nil }
        (self.errorCorrectedPayload, self.isCompact, self.layerCount, self.dataCodewordCount) = (payload, isCompact, layerCount, dataCodewordCount)
        super.init()
    }
    public required init?(coder: NSCoder) { nil }
    fileprivate override var parts: [AnyHashable] { [errorCorrectedPayload, isCompact, layerCount, dataCodewordCount] }
}
open class CIPDF417CodeDescriptor: CIBarcodeDescriptor, @unchecked Sendable {
    public let errorCorrectedPayload: Data, isCompact: Bool, rowCount: Int, columnCount: Int
    public init?(payload: Data, isCompact: Bool, rowCount: Int, columnCount: Int) {
        guard (3...90).contains(rowCount), (1...30).contains(columnCount) else { return nil }
        (self.errorCorrectedPayload, self.isCompact, self.rowCount, self.columnCount) = (payload, isCompact, rowCount, columnCount)
        super.init()
    }
    public required init?(coder: NSCoder) { nil }
    fileprivate override var parts: [AnyHashable] { [errorCorrectedPayload, isCompact, rowCount, columnCount] }
}
open class CIDataMatrixCodeDescriptor: CIBarcodeDescriptor, @unchecked Sendable {
    @_foreign("CIDataMatrixCodeECCVersion") public enum ECCVersion: Int, Sendable { case v000 = 0, v050 = 50, v080 = 80, v100 = 100, v140 = 140, v200 = 200 }
    public let errorCorrectedPayload: Data, rowCount: Int, columnCount: Int, eccVersion: ECCVersion
    public init?(payload: Data, rowCount: Int, columnCount: Int, eccVersion: ECCVersion) {
        guard (8...144).contains(rowCount), (8...144).contains(columnCount) else { return nil }
        (self.errorCorrectedPayload, self.rowCount, self.columnCount, self.eccVersion) = (payload, rowCount, columnCount, eccVersion)
        super.init()
    }
    public required init?(coder: NSCoder) { nil }
    fileprivate override var parts: [AnyHashable] { [errorCorrectedPayload, rowCount, columnCount, eccVersion] }
}
@_foreign public enum CIRenderDestinationAlphaMode: UInt, Sendable { case none, premultiplied, unpremultiplied }
