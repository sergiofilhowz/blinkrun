// The names of errors that end in "Error", as older code has them, and the errors of the kernel.

extension CocoaError.Code {
    public static var coderReadCorruptError: Self { .coderReadCorrupt }
    public static var coderValueNotFoundError: Self { .coderValueNotFound }
    public static var executableArchitectureMismatchError: Self { .executableArchitectureMismatch }
    public static var executableLinkError: Self { .executableLink }
    public static var executableLoadError: Self { .executableLoad }
    public static var executableNotLoadableError: Self { .executableNotLoadable }
    public static var executableRuntimeMismatchError: Self { .executableRuntimeMismatch }
    public static var featureUnsupportedError: Self { .featureUnsupported }
    public static var fileLockingError: Self { .fileLocking }
    public static var fileNoSuchFileError: Self { .fileNoSuchFile }
    public static var fileReadCorruptFileError: Self { .fileReadCorruptFile }
    public static var fileReadInapplicableStringEncodingError: Self { .fileReadInapplicableStringEncoding }
    public static var fileReadInvalidFileNameError: Self { .fileReadInvalidFileName }
    public static var fileReadNoPermissionError: Self { .fileReadNoPermission }
    public static var fileReadNoSuchFileError: Self { .fileReadNoSuchFile }
    public static var fileReadTooLargeError: Self { .fileReadTooLarge }
    public static var fileReadUnknownError: Self { .fileReadUnknown }
    public static var fileReadUnknownStringEncodingError: Self { .fileReadUnknownStringEncoding }
    public static var fileReadUnsupportedSchemeError: Self { .fileReadUnsupportedScheme }
    public static var fileWriteFileExistsError: Self { .fileWriteFileExists }
    public static var fileWriteInapplicableStringEncodingError: Self { .fileWriteInapplicableStringEncoding }
    public static var fileWriteInvalidFileNameError: Self { .fileWriteInvalidFileName }
    public static var fileWriteNoPermissionError: Self { .fileWriteNoPermission }
    public static var fileWriteOutOfSpaceError: Self { .fileWriteOutOfSpace }
    public static var fileWriteUnknownError: Self { .fileWriteUnknown }
    public static var fileWriteUnsupportedSchemeError: Self { .fileWriteUnsupportedScheme }
    public static var fileWriteVolumeReadOnlyError: Self { .fileWriteVolumeReadOnly }
    public static var formattingError: Self { .formatting }
    public static var keyValueValidationError: Self { .keyValueValidation }
    public static var propertyListReadCorruptError: Self { .propertyListReadCorrupt }
    public static var propertyListReadStreamError: Self { .propertyListReadStream }
    public static var propertyListReadUnknownVersionError: Self { .propertyListReadUnknownVersion }
    public static var propertyListWriteInvalidError: Self { .propertyListWriteInvalid }
    public static var propertyListWriteStreamError: Self { .propertyListWriteStream }
    public static var ubiquitousFileNotUploadedDueToQuotaError: Self { .ubiquitousFileNotUploadedDueToQuota }
    public static var ubiquitousFileUnavailableError: Self { .ubiquitousFileUnavailable }
    public static var userActivityConnectionUnavailableError: Self { .userActivityConnectionUnavailable }
    public static var userActivityHandoffFailedError: Self { .userActivityHandoffFailed }
    public static var userActivityHandoffUserInfoTooLargeError: Self { .userActivityHandoffUserInfoTooLarge }
    public static var userActivityRemoteApplicationTimedOutError: Self { .userActivityRemoteApplicationTimedOut }
    public static var userCancelledError: Self { .userCancelled }
}
extension CocoaError {
    public static var coderReadCorruptError: Code { .coderReadCorrupt }
    public static var coderValueNotFoundError: Code { .coderValueNotFound }
    public static var executableArchitectureMismatchError: Code { .executableArchitectureMismatch }
    public static var executableLinkError: Code { .executableLink }
    public static var executableLoadError: Code { .executableLoad }
    public static var executableNotLoadableError: Code { .executableNotLoadable }
    public static var executableRuntimeMismatchError: Code { .executableRuntimeMismatch }
    public static var featureUnsupportedError: Code { .featureUnsupported }
    public static var fileLockingError: Code { .fileLocking }
    public static var fileNoSuchFileError: Code { .fileNoSuchFile }
    public static var fileReadCorruptFileError: Code { .fileReadCorruptFile }
    public static var fileReadInapplicableStringEncodingError: Code { .fileReadInapplicableStringEncoding }
    public static var fileReadInvalidFileNameError: Code { .fileReadInvalidFileName }
    public static var fileReadNoPermissionError: Code { .fileReadNoPermission }
    public static var fileReadNoSuchFileError: Code { .fileReadNoSuchFile }
    public static var fileReadTooLargeError: Code { .fileReadTooLarge }
    public static var fileReadUnknownError: Code { .fileReadUnknown }
    public static var fileReadUnknownStringEncodingError: Code { .fileReadUnknownStringEncoding }
    public static var fileReadUnsupportedSchemeError: Code { .fileReadUnsupportedScheme }
    public static var fileWriteFileExistsError: Code { .fileWriteFileExists }
    public static var fileWriteInapplicableStringEncodingError: Code { .fileWriteInapplicableStringEncoding }
    public static var fileWriteInvalidFileNameError: Code { .fileWriteInvalidFileName }
    public static var fileWriteNoPermissionError: Code { .fileWriteNoPermission }
    public static var fileWriteOutOfSpaceError: Code { .fileWriteOutOfSpace }
    public static var fileWriteUnknownError: Code { .fileWriteUnknown }
    public static var fileWriteUnsupportedSchemeError: Code { .fileWriteUnsupportedScheme }
    public static var fileWriteVolumeReadOnlyError: Code { .fileWriteVolumeReadOnly }
    public static var formattingError: Code { .formatting }
    public static var keyValueValidationError: Code { .keyValueValidation }
    public static var propertyListReadCorruptError: Code { .propertyListReadCorrupt }
    public static var propertyListReadStreamError: Code { .propertyListReadStream }
    public static var propertyListReadUnknownVersionError: Code { .propertyListReadUnknownVersion }
    public static var propertyListWriteInvalidError: Code { .propertyListWriteInvalid }
    public static var propertyListWriteStreamError: Code { .propertyListWriteStream }
    public static var ubiquitousFileNotUploadedDueToQuotaError: Code { .ubiquitousFileNotUploadedDueToQuota }
    public static var ubiquitousFileUnavailableError: Code { .ubiquitousFileUnavailable }
    public static var userActivityConnectionUnavailableError: Code { .userActivityConnectionUnavailable }
    public static var userActivityHandoffFailedError: Code { .userActivityHandoffFailed }
    public static var userActivityHandoffUserInfoTooLargeError: Code { .userActivityHandoffUserInfoTooLarge }
    public static var userActivityRemoteApplicationTimedOutError: Code { .userActivityRemoteApplicationTimedOut }
    public static var userCancelledError: Code { .userCancelled }
}

/// What the kernel answers
public struct MachError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NSMachErrorDomain }
    public struct Code: _ErrorCodeProtocol, RawRepresentable, Hashable, Sendable {
        public typealias _ErrorType = MachError
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static var invalidAddress: Code { Code(rawValue: 1) }
        public static var protectionFailure: Code { Code(rawValue: 2) }
        public static var noSpace: Code { Code(rawValue: 3) }
        public static var invalidArgument: Code { Code(rawValue: 4) }
        public static var failure: Code { Code(rawValue: 5) }
        public static var resourceShortage: Code { Code(rawValue: 6) }
        public static var notReceiver: Code { Code(rawValue: 7) }
        public static var noAccess: Code { Code(rawValue: 8) }
        public static var memoryFailure: Code { Code(rawValue: 9) }
        public static var memoryError: Code { Code(rawValue: 10) }
        public static var alreadyInSet: Code { Code(rawValue: 11) }
        public static var notInSet: Code { Code(rawValue: 12) }
        public static var nameExists: Code { Code(rawValue: 13) }
        public static var aborted: Code { Code(rawValue: 14) }
        public static var invalidName: Code { Code(rawValue: 15) }
        public static var invalidTask: Code { Code(rawValue: 16) }
        public static var invalidRight: Code { Code(rawValue: 17) }
        public static var invalidValue: Code { Code(rawValue: 18) }
        public static var userReferencesOverflow: Code { Code(rawValue: 19) }
        public static var invalidCapability: Code { Code(rawValue: 20) }
        public static var rightExists: Code { Code(rawValue: 21) }
        public static var invalidHost: Code { Code(rawValue: 22) }
        public static var memoryPresent: Code { Code(rawValue: 23) }
        public static var memoryDataMoved: Code { Code(rawValue: 24) }
        public static var memoryRestartCopy: Code { Code(rawValue: 25) }
        public static var invalidProcessorSet: Code { Code(rawValue: 26) }
        public static var policyLimit: Code { Code(rawValue: 27) }
        public static var invalidPolicy: Code { Code(rawValue: 28) }
        public static var invalidObject: Code { Code(rawValue: 29) }
        public static var alreadyWaiting: Code { Code(rawValue: 30) }
        public static var defaultSet: Code { Code(rawValue: 31) }
        public static var exceptionProtected: Code { Code(rawValue: 32) }
        public static var invalidLedger: Code { Code(rawValue: 33) }
        public static var invalidMemoryControl: Code { Code(rawValue: 34) }
        public static var invalidSecurity: Code { Code(rawValue: 35) }
        public static var notDepressed: Code { Code(rawValue: 36) }
        public static var terminated: Code { Code(rawValue: 37) }
        public static var lockSetDestroyed: Code { Code(rawValue: 38) }
        public static var lockUnstable: Code { Code(rawValue: 39) }
        public static var lockOwned: Code { Code(rawValue: 40) }
        public static var lockOwnedSelf: Code { Code(rawValue: 41) }
        public static var semaphoreDestroyed: Code { Code(rawValue: 42) }
        public static var rpcServerTerminated: Code { Code(rawValue: 43) }
        public static var rpcTerminateOrphan: Code { Code(rawValue: 44) }
        public static var rpcContinueOrphan: Code { Code(rawValue: 45) }
        public static var notSupported: Code { Code(rawValue: 46) }
        public static var nodeDown: Code { Code(rawValue: 47) }
        public static var notWaiting: Code { Code(rawValue: 48) }
        public static var operationTimedOut: Code { Code(rawValue: 49) }
        public static var codesignError: Code { Code(rawValue: 50) }
        public static var policyStatic: Code { Code(rawValue: 51) }
    }
    public static var invalidAddress: Code { .invalidAddress }
    public static var protectionFailure: Code { .protectionFailure }
    public static var noSpace: Code { .noSpace }
    public static var invalidArgument: Code { .invalidArgument }
    public static var failure: Code { .failure }
    public static var resourceShortage: Code { .resourceShortage }
    public static var notReceiver: Code { .notReceiver }
    public static var noAccess: Code { .noAccess }
    public static var memoryFailure: Code { .memoryFailure }
    public static var memoryError: Code { .memoryError }
    public static var alreadyInSet: Code { .alreadyInSet }
    public static var notInSet: Code { .notInSet }
    public static var nameExists: Code { .nameExists }
    public static var aborted: Code { .aborted }
    public static var invalidName: Code { .invalidName }
    public static var invalidTask: Code { .invalidTask }
    public static var invalidRight: Code { .invalidRight }
    public static var invalidValue: Code { .invalidValue }
    public static var userReferencesOverflow: Code { .userReferencesOverflow }
    public static var invalidCapability: Code { .invalidCapability }
    public static var rightExists: Code { .rightExists }
    public static var invalidHost: Code { .invalidHost }
    public static var memoryPresent: Code { .memoryPresent }
    public static var memoryDataMoved: Code { .memoryDataMoved }
    public static var memoryRestartCopy: Code { .memoryRestartCopy }
    public static var invalidProcessorSet: Code { .invalidProcessorSet }
    public static var policyLimit: Code { .policyLimit }
    public static var invalidPolicy: Code { .invalidPolicy }
    public static var invalidObject: Code { .invalidObject }
    public static var alreadyWaiting: Code { .alreadyWaiting }
    public static var defaultSet: Code { .defaultSet }
    public static var exceptionProtected: Code { .exceptionProtected }
    public static var invalidLedger: Code { .invalidLedger }
    public static var invalidMemoryControl: Code { .invalidMemoryControl }
    public static var invalidSecurity: Code { .invalidSecurity }
    public static var notDepressed: Code { .notDepressed }
    public static var terminated: Code { .terminated }
    public static var lockSetDestroyed: Code { .lockSetDestroyed }
    public static var lockUnstable: Code { .lockUnstable }
    public static var lockOwned: Code { .lockOwned }
    public static var lockOwnedSelf: Code { .lockOwnedSelf }
    public static var semaphoreDestroyed: Code { .semaphoreDestroyed }
    public static var rpcServerTerminated: Code { .rpcServerTerminated }
    public static var rpcTerminateOrphan: Code { .rpcTerminateOrphan }
    public static var rpcContinueOrphan: Code { .rpcContinueOrphan }
    public static var notSupported: Code { .notSupported }
    public static var nodeDown: Code { .nodeDown }
    public static var notWaiting: Code { .notWaiting }
    public static var operationTimedOut: Code { .operationTimedOut }
    public static var codesignError: Code { .codesignError }
    public static var policyStatic: Code { .policyStatic }
}

@_foreign("NSErrorUserInfoKey") public struct ErrorUserInfoKey: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let underlyingErrorKey = Self(rawValue: NSUnderlyingErrorKey), localizedDescriptionKey = Self(rawValue: NSLocalizedDescriptionKey), localizedFailureReasonErrorKey = Self(rawValue: NSLocalizedFailureReasonErrorKey)
    public static let localizedRecoverySuggestionErrorKey = Self(rawValue: NSLocalizedRecoverySuggestionErrorKey), localizedRecoveryOptionsErrorKey = Self(rawValue: NSLocalizedRecoveryOptionsErrorKey), recoveryAttempterErrorKey = Self(rawValue: NSRecoveryAttempterErrorKey)
    public static let helpAnchorErrorKey = Self(rawValue: NSHelpAnchorErrorKey), stringEncodingErrorKey = Self(rawValue: NSStringEncodingErrorKey), NSURLErrorKey = Self(rawValue: Foundation.NSURLErrorKey), filePathErrorKey = Self(rawValue: NSFilePathErrorKey)
}
extension NSError { public typealias UserInfoKey = NSString }
public typealias ErrorPointer = NSErrorPointer
public typealias NSErrorDomain = NSString
