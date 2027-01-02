// What is known of a film and by what name: a name's space and its key make one word, and each kind of thing it may hold has a name too.

/// A key is a word, a number of four letters, or bytes: what isn't a plain letter goes as % and its two digits.
private let plain = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()")
public func CMMetadataCreateIdentifierForKeyAndKeySpace(allocator: CFAllocator?, key: CFTypeRef, keySpace: CFString, identifierOut out: UnsafeMutablePointer<CFString?>) -> OSStatus {
    let space = keySpace as String
    guard !space.isEmpty, !space.contains("/") else { return kCMMetadataIdentifierError_BadKeySpace }
    var bytes: [UInt8]
    if let s = key as? String { bytes = Array(s.utf8) } else if let d = key as? Data { bytes = [UInt8](d) } else if let n = key as? NSNumber {
        guard n.int64Value >= Int64(Int32.min), n.int64Value <= Int64(UInt32.max) else { return kCMMetadataIdentifierError_BadNumberKey }
        bytes = [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: n.int64Value >> $0) }
    } else { return kCMMetadataIdentifierError_BadKeyType }
    if bytes.isEmpty { return kCMMetadataIdentifierError_BadKeyLength }
    out.pointee = (space + "/" + bytes.map { $0 < 128 && plain.contains(Unicode.Scalar($0)) ? String(Unicode.Scalar($0)) : "%" + String(format: "%02X", Int32($0)) }.joined()) as CFString
    return 0
}
private func parts(_ id: CFString) -> (String, Data)? {
    let s = id as String
    guard let i = s.firstIndex(of: "/"), i > s.startIndex else { return nil }
    var d = Data(), u = Array(s[s.index(after: i)...].utf8)[...]
    while let c = u.popFirst() {
        guard c == 37 else { d.append(c); continue }
        guard u.count >= 2, let v = UInt8(String(decoding: u.prefix(2), as: UTF8.self), radix: 16) else { return nil }
        d.append(v)
        u = u.dropFirst(2)
    }
    return d.isEmpty ? nil : (String(s[..<i]), d)
}
public func CMMetadataCreateKeySpaceFromIdentifier(allocator: CFAllocator?, identifier: CFString, keySpaceOut: UnsafeMutablePointer<CFString?>) -> OSStatus { guard let p = parts(identifier) else { return kCMMetadataIdentifierError_BadIdentifier }; keySpaceOut.pointee = p.0 as CFString; return 0 }
public func CMMetadataCreateKeyFromIdentifierAsCFData(allocator: CFAllocator?, identifier: CFString, keyOut: UnsafeMutablePointer<CFData?>) -> OSStatus { guard let p = parts(identifier) else { return kCMMetadataIdentifierError_BadIdentifier }; keyOut.pointee = p.1 as CFData; return 0 }
/// A number where the space has numbers for keys, else a word
public func CMMetadataCreateKeyFromIdentifier(allocator: CFAllocator?, identifier: CFString, keyOut: UnsafeMutablePointer<CFTypeRef?>) -> OSStatus {
    guard let (space, d) = parts(identifier) else { return kCMMetadataIdentifierError_BadIdentifier }
    let numbers = [kCMMetadataKeySpace_QuickTimeUserData, kCMMetadataKeySpace_ISOUserData, kCMMetadataKeySpace_iTunes, kCMMetadataKeySpace_ID3].contains { ($0 as String) == space }
    if numbers, d.count <= 4 { keyOut.pointee = NSNumber(value: d.reduce(UInt32(0)) { $0 << 8 | UInt32($1) }) } else if let s = String(data: d, encoding: .utf8) { keyOut.pointee = s as CFString } else { keyOut.pointee = d as CFData }
    return 0
}

private final class Kinds: @unchecked Sendable {
    let lock = NSLock()
    static let base = [kCMMetadataBaseDataType_RawData, kCMMetadataBaseDataType_UTF8, kCMMetadataBaseDataType_UTF16, kCMMetadataBaseDataType_GIF, kCMMetadataBaseDataType_JPEG, kCMMetadataBaseDataType_PNG, kCMMetadataBaseDataType_BMP, kCMMetadataBaseDataType_Float32, kCMMetadataBaseDataType_Float64, kCMMetadataBaseDataType_SInt8, kCMMetadataBaseDataType_SInt16, kCMMetadataBaseDataType_SInt32, kCMMetadataBaseDataType_SInt64, kCMMetadataBaseDataType_UInt8,
                       kCMMetadataBaseDataType_UInt16, kCMMetadataBaseDataType_UInt32, kCMMetadataBaseDataType_UInt64, kCMMetadataBaseDataType_PointF32, kCMMetadataBaseDataType_DimensionsF32, kCMMetadataBaseDataType_RectF32, kCMMetadataBaseDataType_AffineTransformF64, kCMMetadataBaseDataType_PolygonF32, kCMMetadataBaseDataType_PolylineF32, kCMMetadataBaseDataType_JSON, kCMMetadataBaseDataType_PerspectiveTransformF64].map { $0 as String }
    var all: [String: (String, [String])] = Dictionary(uniqueKeysWithValues: base.map { ($0, ("", [])) })
    init() {
        for (k, b) in [(kCMMetadataDataType_QuickTimeMetadataLocation_ISO6709, kCMMetadataBaseDataType_UTF8), (kCMMetadataDataType_QuickTimeMetadataDirection, kCMMetadataBaseDataType_UTF8)] { all[k as String] = ("", [b as String]) }
    }
    static let shared = Kinds()
    subscript(k: CFString) -> (String, [String])? { lock.withLock { all[k as String] } }
}
public func CMMetadataDataTypeRegistryRegisterDataType(_ t: CFString, description: CFString, conformingDataTypes: CFArray) -> OSStatus {
    let name = t as String, to = conformingDataTypes as? [String] ?? []
    guard name.contains("."), name.unicodeScalars.allSatisfy({ plain.contains($0) }) else { return kCMMetadataDataTypeRegistryError_BadDataTypeIdentifier }
    let base = to.filter(Kinds.base.contains)
    if base.isEmpty { return kCMMetadataDataTypeRegistryError_RequiresConformingBaseType }
    if base.count > 1 { return kCMMetadataDataTypeRegistryError_MultipleConformingBaseTypes }
    return Kinds.shared.lock.withLock {
        if let was = Kinds.shared.all[name], was != (description as String, to) { return kCMMetadataDataTypeRegistryError_DataTypeAlreadyRegistered }
        Kinds.shared.all[name] = (description as String, to)
        return 0
    }
}
public func CMMetadataDataTypeRegistryDataTypeIsRegistered(_ t: CFString) -> Bool { Kinds.shared[t] != nil }
public func CMMetadataDataTypeRegistryGetDataTypeDescription(_ t: CFString) -> CFString { (Kinds.shared[t]?.0 ?? "") as CFString }
public func CMMetadataDataTypeRegistryGetConformingDataTypes(_ t: CFString) -> CFArray { (Kinds.shared[t]?.1 ?? []) as CFArray }
public func CMMetadataDataTypeRegistryDataTypeConformsToDataType(_ t: CFString, conformsTo o: CFString) -> Bool { let k = Kinds.shared[t]; return k != nil && (t as String == o as String || k!.1.contains(o as String)) }
public func CMMetadataDataTypeRegistryDataTypeIsBaseDataType(_ t: CFString) -> Bool { Kinds.base.contains(t as String) }
public func CMMetadataDataTypeRegistryGetBaseDataTypeForConformingDataType(_ t: CFString) -> CFString { (Kinds.base.contains(t as String) ? t as String : Kinds.shared[t]?.1.first(where: Kinds.base.contains) ?? "") as CFString }
public func CMMetadataDataTypeRegistryGetBaseDataTypes() -> CFArray? { Kinds.base as CFArray }
