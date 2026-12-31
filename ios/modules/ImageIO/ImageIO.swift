@_exported import CoreGraphics

private func key(_ s: String) -> CFString { s as CFString }
nonisolated(unsafe) public let kCGImageSourceShouldCache = key("kCGImageSourceShouldCache"), kCGImageSourceShouldCacheImmediately = key("kCGImageSourceShouldCacheImmediately"), kCGImageSourceTypeIdentifierHint = key("kCGImageSourceTypeIdentifierHint")
nonisolated(unsafe) public let kCGImageSourceCreateThumbnailFromImageAlways = key("kCGImageSourceCreateThumbnailFromImageAlways"), kCGImageSourceCreateThumbnailFromImageIfAbsent = key("kCGImageSourceCreateThumbnailFromImageIfAbsent")
nonisolated(unsafe) public let kCGImageSourceCreateThumbnailWithTransform = key("kCGImageSourceCreateThumbnailWithTransform"), kCGImageSourceThumbnailMaxPixelSize = key("kCGImageSourceThumbnailMaxPixelSize"), kCGImageSourceSubsampleFactor = key("kCGImageSourceSubsampleFactor")
nonisolated(unsafe) public let kCGImageDestinationLossyCompressionQuality = key("kCGImageDestinationLossyCompressionQuality"), kCGImageDestinationImageMaxPixelSize = key("kCGImageDestinationImageMaxPixelSize")
nonisolated(unsafe) public let kCGImagePropertyPixelWidth = key("PixelWidth"), kCGImagePropertyPixelHeight = key("PixelHeight"), kCGImagePropertyOrientation = key("Orientation"), kCGImagePropertyHasAlpha = key("HasAlpha"), kCGImagePropertyDPIWidth = key("DPIWidth"), kCGImagePropertyDPIHeight = key("DPIHeight")
nonisolated(unsafe) public let kCGImagePropertyExifDictionary = key("{Exif}"), kCGImagePropertyExifDateTimeOriginal = key("DateTimeOriginal"), kCGImagePropertyExifDateTimeDigitized = key("DateTimeDigitized"), kCGImagePropertyTIFFDictionary = key("{TIFF}"), kCGImagePropertyTIFFDateTime = key("DateTime"), kCGImagePropertyGPSDictionary = key("{GPS}")
nonisolated(unsafe) public let kCGImagePropertyGIFDictionary = key("{GIF}"), kCGImagePropertyGIFDelayTime = key("DelayTime"), kCGImagePropertyGIFUnclampedDelayTime = key("UnclampedDelayTime"), kCGImagePropertyGIFLoopCount = key("LoopCount")
nonisolated(unsafe) public let kCGImagePropertyPNGDictionary = key("{PNG}"), kCGImagePropertyPNGInterlaceType = key("InterlaceType"), kCGImagePropertyAPNGDelayTime = key("DelayTime"), kCGImagePropertyAPNGUnclampedDelayTime = key("UnclampedDelayTime"), kCGImagePropertyAPNGLoopCount = key("LoopCount")
nonisolated(unsafe) public let kCGImagePropertyWebPDictionary = key("{WebP}"), kCGImagePropertyWebPDelayTime = key("DelayTime"), kCGImagePropertyWebPUnclampedDelayTime = key("UnclampedDelayTime")
nonisolated(unsafe) public let kCGImagePropertyHEICSDictionary = key("{HEICS}"), kCGImagePropertyHEICSDelayTime = key("DelayTime"), kCGImagePropertyHEICSUnclampedDelayTime = key("UnclampedDelayTime")

public enum CGImagePropertyOrientation: UInt32, Sendable { case up = 1, upMirrored, down, downMirrored, leftMirrored, right, rightMirrored, left }
public enum CGImageSourceStatus: Int32, Sendable { case statusUnexpectedEOF = -5, statusInvalidData, statusUnknownType, statusReadingHeader, statusIncomplete, statusComplete }

/// The bytes of a picture. What kind it is can be told; its size and its pixels aren't read yet.
public final class CGImageSource: @unchecked Sendable {
    fileprivate var data: Data
    fileprivate init(_ data: Data) { self.data = data }
    fileprivate var kind: String? {
        func has(_ bytes: [UInt8], at: Int = 0) -> Bool { data.count >= at + bytes.count && data.dropFirst(at).prefix(bytes.count).elementsEqual(bytes) }
        func says(_ s: String, at: Int) -> Bool { has(Array(s.utf8), at: at) }
        return if has([0x89, 0x50, 0x4E, 0x47]) { "public.png" } else if has([0xFF, 0xD8, 0xFF]) { "public.jpeg" } else if says("GIF8", at: 0) { "com.compuserve.gif" } else if says("RIFF", at: 0), says("WEBP", at: 8) { "org.webmproject.webp" }
        else if says("ftyphei", at: 4) || says("ftypmif1", at: 4) || says("ftyphev", at: 4) { "public.heic" } else if says("ftypavi", at: 4) { "public.avif" } else if has([0x49, 0x49, 0x2A, 0]) || has([0x4D, 0x4D, 0, 0x2A]) { "public.tiff" } else if says("BM", at: 0) { "com.microsoft.bmp" }
        else { nil }
    }
}
public func CGImageSourceCreateWithData(_ data: CFData, _ options: CFDictionary?) -> CGImageSource? { CGImageSource(data as Data) }
public func CGImageSourceCreateWithURL(_ url: CFURL, _ options: CFDictionary?) -> CGImageSource? { (try? Data(contentsOf: url as URL)).map(CGImageSource.init) }
public func CGImageSourceCreateIncremental(_ options: CFDictionary?) -> CGImageSource { CGImageSource(Data()) }
public func CGImageSourceUpdateData(_ s: CGImageSource, _ data: CFData, _ final: Bool) { s.data = data as Data }
public func CGImageSourceGetType(_ s: CGImageSource) -> CFString? { s.kind.map { $0 as CFString } }
public func CGImageSourceGetCount(_ s: CGImageSource) -> Int { s.kind == nil ? 0 : unready("the pictures of an image file") }
public func CGImageSourceGetStatus(_ s: CGImageSource) -> CGImageSourceStatus { s.kind == nil ? .statusUnknownType : .statusComplete }
public func CGImageSourceCopyProperties(_ s: CGImageSource, _ options: CFDictionary?) -> CFDictionary? { s.kind == nil ? nil : unready("the size of an image file") }
public func CGImageSourceCopyPropertiesAtIndex(_ s: CGImageSource, _ at: Int, _ options: CFDictionary?) -> CFDictionary? { s.kind == nil ? nil : unready("the size of an image file") }
public func CGImageSourceCreateImageAtIndex(_ s: CGImageSource, _ at: Int, _ options: CFDictionary?) -> CGImage? { s.kind == nil ? nil : unready("the pixels of an image file") }
public func CGImageSourceCreateThumbnailAtIndex(_ s: CGImageSource, _ at: Int, _ options: CFDictionary?) -> CGImage? { s.kind == nil ? nil : unready("the pixels of an image file") }

public final class CGImageDestination: @unchecked Sendable { fileprivate init() {} }
public func CGImageDestinationCreateWithData(_ data: CFMutableData, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? { CGImageDestination() }
public func CGImageDestinationCreateWithURL(_ url: CFURL, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? { CGImageDestination() }
public func CGImageDestinationAddImage(_ d: CGImageDestination, _ image: CGImage, _ properties: CFDictionary?) { unready("writing an image file") }
public func CGImageDestinationAddImageFromSource(_ d: CGImageDestination, _ s: CGImageSource, _ at: Int, _ properties: CFDictionary?) { unready("writing an image file") }
public func CGImageDestinationSetProperties(_ d: CGImageDestination, _ properties: CFDictionary?) {}
@discardableResult public func CGImageDestinationFinalize(_ d: CGImageDestination) -> Bool { unready("writing an image file") }
