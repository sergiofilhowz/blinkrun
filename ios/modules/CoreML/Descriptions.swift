import Foundation

// A model's file is a message of a protocol buffer. The numbers of its fields are in coremltools' format files (BSD 3-Clause,
// Copyright 2017 Apple Inc.), and what a model says of itself is read from it here.

/// A message of a protocol buffer: its fields are read when somebody asks for them.
struct Wire {
    final class Source: @unchecked Sendable { let data: NSData, base: UnsafeRawPointer; init(_ d: Data) { data = d as NSData; base = data.bytes } }
    struct Field {
        /// 0: a number, 1: eight bytes, 2: bytes, 5: four bytes
        let kind: Int, bits: UInt64, wire: Wire
        var int: Int { Int(Int64(bitPattern: bits)) }
        var double: Double { kind == 5 ? Double(Float(bitPattern: UInt32(truncatingIfNeeded: bits))) : Double(bitPattern: bits) }
        var float: Float { Float(bitPattern: UInt32(truncatingIfNeeded: bits)) }
        var isTrue: Bool { bits != 0 }
        var text: String { String(decoding: UnsafeRawBufferPointer(start: wire.source.base + wire.from, count: wire.count), as: UTF8.self) }
    }
    let source: Source, from: Int, to: Int
    var count: Int { to - from }
    var at: UnsafeRawPointer { source.base + from }
    init(_ d: Data) { source = Source(d); (from, to) = (0, d.count) }
    private init(_ s: Source, _ a: Int, _ b: Int) { (source, from, to) = (s, a, b) }
    private func number(_ i: inout Int) -> UInt64 {
        var v: UInt64 = 0, shift: UInt64 = 0
        while i < to, shift < 64 { let b = source.base.load(fromByteOffset: i, as: UInt8.self); i += 1; v |= UInt64(b & 127) << shift; if b < 128 { break }; shift += 7 }
        return v
    }
    /// Goes through the fields in order; false where the bytes are no message.
    @discardableResult func each(_ f: (Int, Field) -> Void) -> Bool {
        var i = from
        while i < to {
            let key = number(&i), n = Int(key >> 3)
            guard n > 0 else { return false }
            switch key & 7 {
            case 0: f(n, Field(kind: 0, bits: number(&i), wire: Wire(source, i, i)))
            case 1: guard i + 8 <= to else { return false }; f(n, Field(kind: 1, bits: source.base.loadUnaligned(fromByteOffset: i, as: UInt64.self), wire: Wire(source, i, i))); i += 8
            case 2:
                let long = Int(truncatingIfNeeded: number(&i))
                guard long >= 0, long <= to - i else { return false }
                f(n, Field(kind: 2, bits: 0, wire: Wire(source, i, i + long))); i += long
            case 5: guard i + 4 <= to else { return false }; f(n, Field(kind: 5, bits: UInt64(source.base.loadUnaligned(fromByteOffset: i, as: UInt32.self)), wire: Wire(source, i, i))); i += 4
            default: return false
            }
        }
        return true
    }
    /// What is wrong with bytes that are no message, in the words of Apple's reader
    var fault: String? {
        var i = from
        while i < to {
            let key = number(&i), n = Int(key >> 3)
            switch key & 7 {
            case 0: if i >= to { return "Failed to read VARINT for field number \(n)" }; _ = number(&i)
            case 1: if i + 8 > to { return "Failed to read FIXED64 for field number \(n)" }; i += 8
            case 2: let long = Int(truncatingIfNeeded: number(&i)); if long < 0 || long > to - i { return "Failed to read LENGTH_DELIMITED for field number \(n)" }; i += long
            case 5: if i + 4 > to { return "Failed to read FIXED32 for field number \(n)" }; i += 4
            default: return "Field number \(n) has wireType \(key & 7), which is not supported."
            }
        }
        return nil
    }
    /// The last one of a number counts, as in every reader.
    subscript(n: Int) -> Field? { var out: Field?; each { if $0 == n { out = $1 } }; return out }
    func all(_ n: Int) -> [Field] { var out: [Field] = []; each { if $0 == n { out.append($1) } }; return out }
    func int(_ n: Int, _ other: Int = 0) -> Int { self[n]?.int ?? other }
    func double(_ n: Int) -> Double { self[n]?.double ?? 0 }
    func float(_ n: Int, _ other: Float = 0) -> Float { self[n]?.float ?? other }
    func text(_ n: Int) -> String { self[n]?.text ?? "" }
    func has(_ n: Int) -> Bool { self[n] != nil }
    func isTrue(_ n: Int) -> Bool { self[n]?.isTrue ?? false }
    /// Numbers of a list, which are one after the other in one field or each in its own.
    func doubles(_ n: Int) -> [Double] {
        var out: [Double] = []
        each { if $0 == n { if $1.kind == 2 { let w = $1.wire; for k in 0..<w.count / 8 { out.append(w.at.loadUnaligned(fromByteOffset: k * 8, as: Double.self)) } } else { out.append($1.double) } } }
        return out
    }
    func floats(_ n: Int) -> [Float] {
        var out: [Float] = []
        each { if $0 == n { if $1.kind == 2 { let w = $1.wire; out.reserveCapacity(out.count + w.count / 4); for k in 0..<w.count / 4 { out.append(w.at.loadUnaligned(fromByteOffset: k * 4, as: Float.self)) } } else { out.append($1.float) } } }
        return out
    }
    func ints(_ n: Int) -> [Int] {
        var out: [Int] = []
        each { if $0 == n { if $1.kind == 2 { var i = $1.wire.from; while i < $1.wire.to { out.append(Int(Int64(bitPattern: $1.wire.number(&i)))) } } else { out.append($1.int) } } }
        return out
    }
    func texts(_ n: Int) -> [String] { all(n).map(\.text) }
    /// A vector of words or of numbers, each of which is a class of its own.
    func labels(_ words: Int, _ numbers: Int) -> [AnyHashable]? {
        if let w = self[words] { return w.wire.texts(1).map { AnyHashable($0) } }
        return self[numbers].map { $0.wire.ints(1).map { AnyHashable(Int64($0)) } }
    }
}

// MARK: What a value has to be

@_foreign public enum MLMultiArrayShapeConstraintType: Int, Sendable { case unspecified = 1, enumerated, range }
@_foreign public enum MLImageSizeConstraintType: Int, Sendable { case unspecified, enumerated = 2, range }
open class MLMultiArrayShapeConstraint: NSObject, @unchecked Sendable {
    public let type: MLMultiArrayShapeConstraintType, sizeRangeForDimension: [NSValue], enumeratedShapes: [[NSNumber]]
    init(_ t: MLMultiArrayShapeConstraintType, _ r: [NSRange], _ all: [[Int]]) { (type, sizeRangeForDimension, enumeratedShapes) = (t, r.map { NSValue(range: $0) }, all.map { $0.map { $0 as NSNumber } }) }
}
open class MLMultiArrayConstraint: NSObject, @unchecked Sendable {
    public let shape: [NSNumber], dataType: MLMultiArrayDataType, shapeConstraint: MLMultiArrayShapeConstraint
    init(_ w: Wire) {
        let s = w.ints(1)
        (shape, dataType) = (s.map { $0 as NSNumber }, MLMultiArrayDataType(rawValue: w.int(2)) ?? .double)
        shapeConstraint = if let e = w[21] { MLMultiArrayShapeConstraint(.enumerated, [], e.wire.all(1).map { $0.wire.ints(1) }) }
            else if let r = w[31] { MLMultiArrayShapeConstraint(.range, r.wire.all(1).map { limits($0.wire) }, []) }
            else { MLMultiArrayShapeConstraint(s.isEmpty ? .unspecified : .enumerated, s.map { NSRange(location: $0, length: 1) }, s.isEmpty ? [] : [s]) }
    }
    open override var description: String { ([dataType.word] + (shape.isEmpty ? [] : [shape.map { "\($0)" }.joined(separator: " × ")])).joined(separator: ", ") }
    func takes(_ s: [Int]) -> Bool {
        switch shapeConstraint.type {
        case .enumerated: shapeConstraint.enumeratedShapes.contains { $0.map(\.intValue) == s }
        case .range: shapeConstraint.sizeRangeForDimension.count == s.count && zip(shapeConstraint.sizeRangeForDimension, s).allSatisfy { NSLocationInRange($1, $0.rangeValue) }
        default: true
        }
    }
}
/// From the least to the most; -1 is without an end.
private func limits(_ w: Wire) -> NSRange { let a = w.int(1), b = w.int(2); return NSRange(location: a, length: b < 0 ? Int.max - a : b - a + 1) }
open class MLImageSize: NSObject, @unchecked Sendable { public let pixelsWide: Int, pixelsHigh: Int; init(_ w: Int, _ h: Int) { (pixelsWide, pixelsHigh) = (w, h) }; open override var description: String { "\(pixelsWide) x \(pixelsHigh)" } }
open class MLImageSizeConstraint: NSObject, @unchecked Sendable {
    public let type: MLImageSizeConstraintType, pixelsWideRange: NSRange, pixelsHighRange: NSRange, enumeratedImageSizes: [MLImageSize]
    init(_ t: MLImageSizeConstraintType, _ w: NSRange, _ h: NSRange, _ all: [MLImageSize]) { (type, pixelsWideRange, pixelsHighRange, enumeratedImageSizes) = (t, w, h, all) }
}
open class MLImageConstraint: NSObject, @unchecked Sendable {
    public let pixelsHigh: Int, pixelsWide: Int, pixelFormatType: OSType, sizeConstraint: MLImageSizeConstraint
    let isBlueFirst: Bool
    var isGrey: Bool { pixelFormatType != kCVPixelFormatType_32BGRA }
    init(_ w: Wire) {
        let (x, y) = (w.int(1), w.int(2))
        (pixelsWide, pixelsHigh, isBlueFirst) = (x, y, w.int(3) == 30)
        pixelFormatType = switch w.int(3) { case 10: kCVPixelFormatType_OneComponent8; case 40: kCVPixelFormatType_OneComponent16Half; default: kCVPixelFormatType_32BGRA }
        let own = (NSRange(location: x, length: 1), NSRange(location: y, length: 1))
        sizeConstraint = if let e = w[21] { MLImageSizeConstraint(.enumerated, NSRange(), NSRange(), e.wire.all(1).map { MLImageSize($0.wire.int(1), $0.wire.int(2)) }) }
            else if let r = w[31] { MLImageSizeConstraint(.range, r.wire[1].map { limits($0.wire) } ?? own.0, r.wire[2].map { limits($0.wire) } ?? own.1, []) }
            else { MLImageSizeConstraint(.enumerated, own.0, own.1, [MLImageSize(x, y)]) }
    }
}
open class MLDictionaryConstraint: NSObject, @unchecked Sendable { public let keyType: MLFeatureType; init(_ t: MLFeatureType) { keyType = t } }
open class MLSequenceConstraint: NSObject, @unchecked Sendable { public let valueDescription: MLFeatureDescription, countRange: NSRange; init(_ v: MLFeatureDescription, _ r: NSRange) { (valueDescription, countRange) = (v, r) } }
open class MLStateConstraint: NSObject, @unchecked Sendable { public let bufferShape: [Int], dataType: MLMultiArrayDataType; init(_ w: Wire) { (bufferShape, dataType) = (w.ints(1), MLMultiArrayDataType(rawValue: w.int(2)) ?? .float16) } }

open class MLFeatureDescription: NSObject, NSCopying, @unchecked Sendable {
    public let name: String, type: MLFeatureType, isOptional: Bool, multiArrayConstraint: MLMultiArrayConstraint?, imageConstraint: MLImageConstraint?, dictionaryConstraint: MLDictionaryConstraint?, sequenceConstraint: MLSequenceConstraint?, stateConstraint: MLStateConstraint?
    /// What its author wrote of it
    let about: String
    init(_ w: Wire) {
        let t = w[3]?.wire
        var kind = MLFeatureType.invalid, array: MLMultiArrayConstraint?, image: MLImageConstraint?, dictionary: MLDictionaryConstraint?, sequence: MLSequenceConstraint?, state: MLStateConstraint?, optional = false
        t?.each { n, f in
            switch n {
            case 1...8:
                kind = MLFeatureType(rawValue: [1, 2, 3, 4, 5, 6, 7, 8][n - 1]) ?? .invalid
                switch n {
                case 4: image = MLImageConstraint(f.wire)
                case 5: array = MLMultiArrayConstraint(f.wire)
                case 6: dictionary = MLDictionaryConstraint(f.wire.has(2) ? .string : .int64)
                case 7: sequence = MLSequenceConstraint(MLFeatureDescription("", f.wire.has(3) ? .string : .int64), f.wire[101].map { limits($0.wire) } ?? NSRange(location: 0, length: Int.max))
                case 8: state = f.wire[1].map { MLStateConstraint($0.wire) }
                default: break
                }
            case 1000: optional = f.isTrue
            default: break
            }
        }
        (name, about, type, isOptional) = (w.text(1), w.text(2), kind, optional)
        (multiArrayConstraint, imageConstraint, dictionaryConstraint, sequenceConstraint, stateConstraint) = (array, image, dictionary, sequence, state)
    }
    init(_ n: String, _ t: MLFeatureType) { (name, about, type, isOptional) = (n, "", t, false); (multiArrayConstraint, imageConstraint, dictionaryConstraint, sequenceConstraint, stateConstraint) = (nil, nil, nil, nil, nil) }
    open func isAllowedValue(_ v: MLFeatureValue) -> Bool {
        if v.isUndefined { return isOptional }
        guard v.type == type || type == .double && v.type == .int64 else { return false }
        switch type {
        case .multiArray: return v.multiArrayValue.map { multiArrayConstraint?.takes($0.sizes) ?? true } ?? false
        case .image:
            guard let b = v.imageBufferValue, let c = imageConstraint else { return false }
            let (w, h) = (CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b)), s = c.sizeConstraint
            return s.type == .range ? NSLocationInRange(w, s.pixelsWideRange) && NSLocationInRange(h, s.pixelsHighRange) : s.enumeratedImageSizes.contains { $0.pixelsWide == w && $0.pixelsHigh == h }
        default: return true
        }
    }
    open func copy(with z: NSZone? = nil) -> Any { self }
    open override var description: String {
        let more: String = switch type {
        case .multiArray: " (\(multiArrayConstraint!))"
        case .image: " (\(imageConstraint!.isGrey ? "Grayscale" : "Color"), \(imageConstraint!.pixelsWide) x \(imageConstraint!.pixelsHigh))"
        case .dictionary: " (\(dictionaryConstraint!.keyType == .int64 ? "Int64" : "String") → Double)"
        default: ""
        }
        return "\(name) : \(type.word)\(more)\(isOptional ? "?" : "")"
    }
}
public struct MLModelMetadataKey: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let description = Self(rawValue: "MLModelDescriptionKey"), versionString = Self(rawValue: "MLModelVersionStringKey"), author = Self(rawValue: "MLModelAuthorKey"), license = Self(rawValue: "MLModelLicenseKey"), creatorDefinedKey = Self(rawValue: "MLModelCreatorDefinedKey")
}
open class MLModelDescription: NSObject, @unchecked Sendable {
    public let inputDescriptionsByName: [String: MLFeatureDescription], outputDescriptionsByName: [String: MLFeatureDescription], stateDescriptionsByName: [String: MLFeatureDescription], trainingInputDescriptionsByName: [String: MLFeatureDescription]
    public let predictedFeatureName: String?, predictedProbabilitiesName: String?, metadata: [MLModelMetadataKey: Any], isUpdatable: Bool
    open internal(set) var classLabels: [Any]?
    open var parameterDescriptionsByKey: [MLParameterKey: MLParameterDescription] { [:] }
    /// In the order of the file, which those that are one after the other go by
    let inputs: [MLFeatureDescription], outputs: [MLFeatureDescription]
    @_spi(Modules) public var outputNames: [String] { outputs.map(\.name) }
    init(_ w: Wire, updatable: Bool) {
        // One of several functions: the one that is asked for where nothing is said
        let w = w.all(20).first { $0.wire.text(1) == w.text(21) }?.wire ?? w, about = w[100]?.wire, isFunction = w.has(3)
        func all(_ n: Int) -> [MLFeatureDescription] { w.all(n).map { MLFeatureDescription($0.wire) } }
        func named(_ d: [MLFeatureDescription]) -> [String: MLFeatureDescription] { d.reduce(into: [:]) { $0[$1.name] = $1 } }
        (inputs, outputs) = isFunction ? (all(2), all(3)) : (all(1), all(10))
        (inputDescriptionsByName, outputDescriptionsByName, stateDescriptionsByName, trainingInputDescriptionsByName) = (named(inputs), named(outputs), named(all(isFunction ? 6 : 13)), named(isFunction ? [] : all(50)))
        let (p, q) = isFunction ? (w.text(4), w.text(5)) : (w.text(11), w.text(12))
        (predictedFeatureName, predictedProbabilitiesName, isUpdatable) = (p.isEmpty ? nil : p, q.isEmpty ? nil : q, updatable)
        var own: [String: String] = [:]
        about?.all(100).forEach { own[$0.wire.text(1)] = $0.wire.text(2) }
        metadata = about == nil ? [:] : [.description: about?.text(1) ?? "", .versionString: about?.text(2) ?? "", .author: about?.text(3) ?? "", .license: about?.text(4) ?? "", .creatorDefinedKey: own as NSDictionary]
    }
    /// The old list of properties, as Apple's says it
    open override var description: String {
        func all(_ d: [MLFeatureDescription]) -> String { (d.map(\.description) as NSArray).description }
        let about = metadata.reduce(into: [String: Any]()) { $0[$1.key.rawValue] = $1.value }
        return """

        functionName: (null)
        inputs: \(all(inputs))
        outputs: \(all(outputs))
        states: \(all(stateDescriptionsByName.values.sorted { $0.name < $1.name }))
        predictedFeatureName: \(predictedFeatureName ?? "(null)")
        predictedProbabilitiesName: \(predictedProbabilitiesName ?? "(null)")
        classLabels: \(classLabels.map { ($0 as NSArray).description } ?? "(null)")
        updatable: \(isUpdatable ? "YES" : "NO")
        trainingInputs: \(all(trainingInputDescriptionsByName.values.sorted { $0.name < $1.name }))
        parameters: (
        )
        metadata: \((about as NSDictionary).description)
        """
    }
}
/// A class of a model, as its description lists it.
func listed(_ all: [AnyHashable]) -> [Any] { all.map { l in if let s = l.base as? String { s as NSString } else if let n = whole(l) { n as NSNumber } else { l.base } } }
open class MLKey: NSObject, NSCopying, @unchecked Sendable { public let name: String, scope: String?; init(_ n: String, _ s: String?) { (name, scope) = (n, s) }; open func copy(with z: NSZone? = nil) -> Any { self }; open override func isEqual(_ o: Any?) -> Bool { (o as? MLKey).map { $0.name == name && $0.scope == scope } ?? false }; open override var hash: Int { name.hashValue } }
open class MLParameterKey: MLKey, @unchecked Sendable {
    public class var learningRate: MLParameterKey { MLParameterKey("learningRate", nil) }; public class var momentum: MLParameterKey { MLParameterKey("momentum", nil) }; public class var miniBatchSize: MLParameterKey { MLParameterKey("miniBatchSize", nil) }
    public class var beta1: MLParameterKey { MLParameterKey("beta1", nil) }; public class var beta2: MLParameterKey { MLParameterKey("beta2", nil) }; public class var eps: MLParameterKey { MLParameterKey("eps", nil) }
    public class var epochs: MLParameterKey { MLParameterKey("epochs", nil) }; public class var shuffle: MLParameterKey { MLParameterKey("shuffle", nil) }; public class var seed: MLParameterKey { MLParameterKey("seed", nil) }
    public class var numberOfNeighbors: MLParameterKey { MLParameterKey("numberOfNeighbors", nil) }; public class var linkedModelFileName: MLParameterKey { MLParameterKey("linkedModelFileName", nil) }; public class var linkedModelSearchPath: MLParameterKey { MLParameterKey("linkedModelSearchPath", nil) }
    public class var weights: MLParameterKey { MLParameterKey("weights", nil) }; public class var biases: MLParameterKey { MLParameterKey("biases", nil) }
    open func scoped(to s: String) -> MLParameterKey { MLParameterKey(name, s) }
}
open class MLMetricKey: MLKey, @unchecked Sendable { public class var lossValue: MLMetricKey { MLMetricKey("loss", nil) }; public class var epochIndex: MLMetricKey { MLMetricKey("epochIndex", nil) }; public class var miniBatchIndex: MLMetricKey { MLMetricKey("miniBatchIndex", nil) } }
open class MLNumericConstraint: NSObject, @unchecked Sendable { public let minNumber: NSNumber, maxNumber: NSNumber, enumeratedNumbers: Set<NSNumber>?; init(_ a: NSNumber, _ b: NSNumber, _ e: Set<NSNumber>?) { (minNumber, maxNumber, enumeratedNumbers) = (a, b, e) } }
open class MLParameterDescription: NSObject, @unchecked Sendable { public let key: MLParameterKey, defaultValue: Any, numericConstraint: MLNumericConstraint?; init(_ k: MLParameterKey, _ v: Any, _ c: MLNumericConstraint?) { (key, defaultValue, numericConstraint) = (k, v, c) } }
