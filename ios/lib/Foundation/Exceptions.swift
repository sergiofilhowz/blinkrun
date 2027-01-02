// What Apple's libraries stop a program with. Swift doesn't catch one, so raising it ends the program here as there, unless a test
// is on: then it ends the test.

/// Who hears of one before it ends the program, and may end something else
public nonisolated(unsafe) var _hearsRaised: ((NSException) -> Void)?

@_foreign public struct NSExceptionName: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(_ name: String) { rawValue = name }
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let invalidArchiveOperationException = Self("NSInvalidArchiveOperationException"), invalidUnarchiveOperationException = Self("NSInvalidUnarchiveOperationException")
    public static let invocationOperationVoidResultException = Self("NSInvocationOperationVoidResultException"), invocationOperationCancelledException = Self("NSInvocationOperationCancelledException")
    public static let genericException = Self("NSGenericException"), rangeException = Self("NSRangeException"), invalidArgumentException = Self("NSInvalidArgumentException"), internalInconsistencyException = Self("NSInternalInconsistencyException")
    public static let mallocException = Self("NSMallocException"), objectInaccessibleException = Self("NSObjectInaccessibleException"), objectNotAvailableException = Self("NSObjectNotAvailableException"), destinationInvalidException = Self("NSDestinationInvalidException")
    public static let portTimeoutException = Self("NSPortTimeoutException"), invalidSendPortException = Self("NSInvalidSendPortException"), invalidReceivePortException = Self("NSInvalidReceivePortException"), portSendException = Self("NSPortSendException"), portReceiveException = Self("NSPortReceiveException")
    public static let oldStyleException = Self("NSOldStyleException"), characterConversionException = Self("NSCharacterConversionException"), parseErrorException = Self("NSParseErrorException"), inconsistentArchiveException = Self("NSArchiverArchiveInconsistency"), undefinedKeyException = Self("NSUnknownKeyException"), fileHandleOperationException = Self("NSFileHandleOperationException")
    public static let decimalNumberExactnessException = Self("NSDecimalNumberExactnessException"), decimalNumberOverflowException = Self("NSDecimalNumberOverflowException"), decimalNumberUnderflowException = Self("NSDecimalNumberUnderflowException"), decimalNumberDivideByZeroException = Self("NSDecimalNumberDivideByZeroException")
}

/// For a library that has nothing to go on with
public func _raise(_ name: NSExceptionName, _ reason: String) -> Never {
    NSException(name: name, reason: reason).raise()
    fatalError(reason)
}
/// What an array of Objective-C says of a place that it doesn't have
func beyond(_ i: Int, _ count: Int) -> Never { _raise(.rangeException, "*** __boundsFail: index \(i < 0 ? "\(UInt(bitPattern: i))" : "\(i)") beyond bounds \(count == 0 ? "for empty array" : "[0 .. \(count - 1)]")") }

open class NSException: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("an NSException from an archive") }
    open func encode(with c: NSCoder) { unready("an NSException in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    public let name: NSExceptionName, reason: String?, userInfo: [AnyHashable: Any]?
    public init(name: NSExceptionName, reason: String?, userInfo: [AnyHashable: Any]? = nil) { (self.name, self.reason, self.userInfo) = (name, reason, userInfo) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    /// Of one that was never raised.
    open var callStackSymbols: [String] { [] }
    open var callStackReturnAddresses: [NSNumber] { [] }
    open func raise() { _hearsRaised?(self); Uncaught.handler?(self); fatalError("*** Terminating app due to uncaught exception '\(name.rawValue)', reason: '\(reason ?? "(null)")'") }
    open class func raise(_ name: NSExceptionName, format: String, arguments: CVaListPointer) { NSException(name: name, reason: NSString(format: format, arguments: arguments) as String).raise() }
    open override var description: String { reason ?? name.rawValue }
    open override var debugDescription: String { "\(name.rawValue)\n\(reason ?? "(null)")" }
    open override func isEqual(_ o: Any?) -> Bool {
        guard let o = o as? NSException else { return false }
        return o === self || o.name == name && o.reason == reason && (o.userInfo.map { NSDictionary(dictionary: $0) } == userInfo.map { NSDictionary(dictionary: $0) })
    }
    open override var hash: Int { name.hashValue }
}
