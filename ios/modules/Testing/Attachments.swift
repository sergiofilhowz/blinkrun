import Foundation
import CoreTransferable
import UIKit
import UniformTypeIdentifiers
import XCTest

// What a test puts by: each is a file in its folder (`blinkrun ios test --attachments`).

public protocol Attachable {
    var estimatedAttachmentByteCount: Int? { get }
    func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R
    func preferredName(for attachment: borrowing Attachment<Self>, basedOn suggestedName: String) -> String
}
public protocol AttachableWrapper<Wrapped>: Attachable { associatedtype Wrapped; var wrappedValue: Wrapped { get } }
public struct Attachment<AttachableValue: Attachable>: CustomStringConvertible {
    let value: AttachableValue, name: String?, sourceLocation: SourceLocation
    public init(_ v: AttachableValue, named n: String? = nil, sourceLocation l: SourceLocation = #_sourceLocation) { (value, name, sourceLocation) = (v, n, l) }
    public var preferredName: String { value.preferredName(for: self, basedOn: name.flatMap { $0.isEmpty ? nil : $0 } ?? "untitled") }
    @_disfavoredOverload public var attachableValue: AttachableValue { value }
    public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try value.withUnsafeBytes(for: self, body) }
    public var description: String { "\"\(preferredName)\": \(String(describingForTest: value))" }
    public static func record(_ a: Self, sourceLocation l: SourceLocation = #_sourceLocation) {
        // What can't be sent is made into bytes where it is, which another place is told for if it goes wrong.
        do { Running.attached(a.preferredName, try a.withUnsafeBytes { Data($0) }) } catch {
            var i = Issue(kind: .valueAttachmentFailed(error), severity: .warning, comments: [], sourceLocation: AttachableValue.self is any Sendable.Type ? a.sourceLocation : l)
            i.attached = a.preferredName
            i.record()
        }
    }
    public static func record(_ v: AttachableValue, named n: String? = nil, sourceLocation l: SourceLocation = #_sourceLocation) { record(Self(v, named: n, sourceLocation: l), sourceLocation: l) }
}
extension Attachment: Sendable where AttachableValue: Sendable {}
extension Attachment where AttachableValue: AttachableWrapper { public var attachableValue: AttachableValue.Wrapped { value.wrappedValue } }
extension Running {
    static func attached(_ name: String, _ data: Data) {
        guard let t = Around.now.test else { _keepBeside(data, name); return }
        say("⎙", "Attached '\(name)' to \(t.shown).")
        if let id = on?.id { _TestReport.keep(data, name, of: id) }
    }
}

extension Attachable {
    public var estimatedAttachmentByteCount: Int? { nil }
    public func preferredName(for attachment: borrowing Attachment<Self>, basedOn suggestedName: String) -> String { suggestedName }
}
extension Attachable where Self: Collection, Element == UInt8 { public var estimatedAttachmentByteCount: Int? { count } }
extension Attachable where Self: StringProtocol {
    public var estimatedAttachmentByteCount: Int? { utf8.count }
    public func preferredName(for attachment: borrowing Attachment<Self>, basedOn suggestedName: String) -> String { suggestedName.contains(".") ? suggestedName : "\(suggestedName).txt" }
}
extension Array<UInt8>: Attachable { public func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try withUnsafeBytes(body) } }
extension ContiguousArray<UInt8>: Attachable { public func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try withUnsafeBytes(body) } }
extension ArraySlice<UInt8>: Attachable { public func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try withUnsafeBytes(body) } }
extension String: Attachable { public func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try Array(utf8).withUnsafeBytes(body) } }
extension Substring: Attachable { public func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try Array(utf8).withUnsafeBytes(body) } }
extension Data: Attachable { public func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try withUnsafeBytes(body) } }

/// By the end of the name that it is to have
private enum Format {
    case usual, list(PropertyListSerialization.PropertyListFormat), json
    init(_ name: String) throws {
        let end = (name as NSString).pathExtension
        switch end.lowercased() {
        case "": self = .usual
        case "plist": self = .list(.binary)
        case "xml": self = .list(.xml)
        case "json": self = .json
        default: throw CocoaError(.propertyListWriteInvalid, userInfo: [NSLocalizedDescriptionKey: "The path extension '.\(end)' cannot be used to attach an instance of EncodingFormat to a test."])
        }
    }
}
extension Attachable where Self: Encodable {
    public func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R {
        switch try Format(attachment.preferredName) {
        case .list(let how): let e = PropertyListEncoder(); e.outputFormat = how; return try e.encode(self).withUnsafeBytes(body)
        default: return try JSONEncoder().encode(self).withUnsafeBytes(body)
        }
    }
}
extension Attachable where Self: NSSecureCoding {
    public func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try Self.coded(self, attachment.preferredName).withUnsafeBytes(body) }
    fileprivate static func coded(_ me: Self, _ name: String) throws -> Data {
        let format = try Format(name), data = try NSKeyedArchiver.archivedData(withRootObject: me, requiringSecureCoding: true)
        switch format {
        case .list(let how) where how != .binary: return try PropertyListSerialization.data(fromPropertyList: PropertyListSerialization.propertyList(from: data, format: nil), format: how, options: 0)
        case .json: throw CocoaError(.propertyListWriteInvalid, userInfo: [NSLocalizedDescriptionKey: "An instance of \(type(of: me)) cannot be encoded as JSON. Specify a property list format instead."])
        default: return data
        }
    }
}
extension Attachable where Self: Encodable & NSSecureCoding {
    public func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R {
        switch try Format(attachment.preferredName) {
        case .list(let how): let e = PropertyListEncoder(); e.outputFormat = how; return try e.encode(self).withUnsafeBytes(body)
        default: return try JSONEncoder().encode(self).withUnsafeBytes(body)
        }
    }
}

/// A file, or a folder as a zip
public struct _AttachableURLWrapper: AttachableWrapper, Sendable {
    public let wrappedValue: URL
    let data: Data, isFolder: Bool
    public var estimatedAttachmentByteCount: Int? { data.count }
    public func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try data.withUnsafeBytes(body) }
    public func preferredName(for attachment: borrowing Attachment<Self>, basedOn suggestedName: String) -> String {
        let end = isFolder ? "zip" : wrappedValue.pathExtension
        return end.isEmpty || (suggestedName as NSString).pathExtension.lowercased() == end.lowercased() ? suggestedName : "\(suggestedName).\(end)"
    }
}
extension Attachment where AttachableValue == _AttachableURLWrapper {
    public init(contentsOf url: URL, named n: String? = nil, sourceLocation l: SourceLocation = #_sourceLocation) async throws {
        guard url.isFileURL else { throw CocoaError(.featureUnsupported, userInfo: [NSLocalizedDescriptionKey: "Attaching downloaded files is not supported"]) }
        let at = url.resolvingSymlinksInPath(), isFolder = try at.resourceValues(forKeys: [.isDirectoryKey]).isDirectory ?? false
        self.init(_AttachableURLWrapper(wrappedValue: at, data: isFolder ? _zipped(at) ?? Data() : try Data(contentsOf: at), isFolder: isFolder), named: n ?? url.lastPathComponent, sourceLocation: l)
    }
}

/// What it is once it was made into something that can be carried
public struct _AttachableTransferableWrapper<T: Transferable>: AttachableWrapper, Sendable {
    public let wrappedValue: T
    let type: UTType, data: Data
    public func withUnsafeBytes<R>(for attachment: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try data.withUnsafeBytes(body) }
    public func preferredName(for attachment: borrowing Attachment<Self>, basedOn suggestedName: String) -> String { ((wrappedValue.suggestedFilename ?? suggestedName) as NSString).appendingPathExtension(for: type) }
}
private enum TransferableAttachmentError: Error, CustomStringConvertible { case suitableContentTypeNotFound; var description: String { "The value does not list any exported content types that conform to 'UTType.data'." } }
extension Attachment {
    public init<T: Transferable>(exporting v: T, as type: UTType? = nil, named n: String? = nil, sourceLocation l: SourceLocation = #_sourceLocation) async throws where AttachableValue == _AttachableTransferableWrapper<T> {
        guard let type = type ?? v.exportedContentTypes().first(where: { $0.conforms(to: .data) }) else { throw TransferableAttachmentError.suitableContentTypeNotFound }
        self.init(_AttachableTransferableWrapper(wrappedValue: v, type: type, data: try await v.exported(as: type)), named: n, sourceLocation: l)
    }
}

// MARK: Pictures

public struct AttachableImageFormat: Sendable, Hashable, CustomStringConvertible, CustomDebugStringConvertible {
    public let contentType: UTType, encodingQuality: Float
    public init(contentType t: UTType, encodingQuality q: Float = 1) {
        precondition(t.conforms(to: .image), "An image cannot be attached as an instance of type '\(t.identifier)'. Use a type that conforms to 'public.image' instead.")
        (contentType, encodingQuality) = (t, min(max(0, q), 1))
    }
    public init?(pathExtension e: String, encodingQuality q: Float = 1) {
        guard let t = UTType(filenameExtension: String(e.drop { $0 == "." }), conformingTo: .image), t.isDeclared else { return nil }
        self.init(contentType: t, encodingQuality: q)
    }
    public static var png: Self { Self(contentType: .png) }
    public static var jpeg: Self { Self(contentType: .jpeg) }
    public static func jpeg(withEncodingQuality q: Float) -> Self { Self(contentType: .jpeg, encodingQuality: q) }
    public var description: String { (contentType.localizedDescription ?? contentType.identifier) + (encodingQuality < 1 ? " at \(Int(encodingQuality * 100))% quality" : "") }
    public var debugDescription: String { (contentType.localizedDescription.map { "\($0) (\(contentType.identifier))" } ?? contentType.identifier) + " at quality \(encodingQuality)" }
}
public protocol AttachableAsImage { func withUnsafeBytes<R>(as imageFormat: AttachableImageFormat, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R }
private struct ImageError: Error, CustomStringConvertible { let description: String }
extension UIImage: AttachableAsImage {
    public func withUnsafeBytes<R>(as f: AttachableImageFormat, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R {
        guard f.contentType == .png || f.contentType == .jpeg else { unready("a picture of a test as \(f)") }
        guard let d = f.contentType == .png ? pngData() : jpegData(compressionQuality: CGFloat(f.encodingQuality)) else { throw ImageError(description: "Could not create the corresponding Core Graphics image.") }
        return try d.withUnsafeBytes(body)
    }
}
extension CGImage: AttachableAsImage { public func withUnsafeBytes<R>(as f: AttachableImageFormat, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try UIImage(cgImage: self).withUnsafeBytes(as: f, body) } }
public final class _AttachableImageWrapper<Image: AttachableAsImage>: AttachableWrapper, Sendable {
    public nonisolated(unsafe) let wrappedValue: Image
    let imageFormat: AttachableImageFormat?
    init(_ i: Image, _ f: AttachableImageFormat?) { (wrappedValue, imageFormat) = (i, f) }
    private func format(_ name: String) -> AttachableImageFormat {
        imageFormat ?? AttachableImageFormat(pathExtension: (name as NSString).pathExtension) ?? .png
    }
    public func withUnsafeBytes<R>(for attachment: borrowing Attachment<_AttachableImageWrapper>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try wrappedValue.withUnsafeBytes(as: format(attachment.preferredName), body) }
    public func preferredName(for attachment: borrowing Attachment<_AttachableImageWrapper>, basedOn suggestedName: String) -> String { (suggestedName as NSString).appendingPathExtension(for: format(suggestedName).contentType) }
}
extension Attachment {
    public init<T: AttachableAsImage>(_ image: T, named n: String? = nil, as f: AttachableImageFormat? = nil, sourceLocation l: SourceLocation = #_sourceLocation) where AttachableValue == _AttachableImageWrapper<T> { self.init(_AttachableImageWrapper(image, f), named: n, sourceLocation: l) }
    public static func record<T: AttachableAsImage>(_ image: T, named n: String? = nil, as f: AttachableImageFormat? = nil, sourceLocation l: SourceLocation = #_sourceLocation) where AttachableValue == _AttachableImageWrapper<T> { record(Self(image, named: n, as: f, sourceLocation: l), sourceLocation: l) }
    public var imageFormat: AttachableImageFormat? { (value as? any HasFormat)?.imageFormat }
}
private protocol HasFormat { var imageFormat: AttachableImageFormat? { get } }
extension _AttachableImageWrapper: HasFormat {}
