// The numbers and names of errors. What they say is in Errors.swift.

extension CocoaError {
    public struct Code: _ErrorCodeProtocol, RawRepresentable, Hashable, Sendable {
        public typealias _ErrorType = CocoaError
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static var fileNoSuchFile: Code { Code(rawValue: 4) }
        public static var fileLocking: Code { Code(rawValue: 255) }
        public static var fileReadUnknown: Code { Code(rawValue: 256) }
        public static var fileReadNoPermission: Code { Code(rawValue: 257) }
        public static var fileReadInvalidFileName: Code { Code(rawValue: 258) }
        public static var fileReadCorruptFile: Code { Code(rawValue: 259) }
        public static var fileReadNoSuchFile: Code { Code(rawValue: 260) }
        public static var fileReadInapplicableStringEncoding: Code { Code(rawValue: 261) }
        public static var fileReadUnsupportedScheme: Code { Code(rawValue: 262) }
        public static var fileReadTooLarge: Code { Code(rawValue: 263) }
        public static var fileReadUnknownStringEncoding: Code { Code(rawValue: 264) }
        public static var fileWriteUnknown: Code { Code(rawValue: 512) }
        public static var fileWriteNoPermission: Code { Code(rawValue: 513) }
        public static var fileWriteInvalidFileName: Code { Code(rawValue: 514) }
        public static var fileWriteFileExists: Code { Code(rawValue: 516) }
        public static var fileWriteInapplicableStringEncoding: Code { Code(rawValue: 517) }
        public static var fileWriteUnsupportedScheme: Code { Code(rawValue: 518) }
        public static var fileWriteOutOfSpace: Code { Code(rawValue: 640) }
        public static var fileWriteVolumeReadOnly: Code { Code(rawValue: 642) }
        public static var fileManagerUnmountUnknown: Code { Code(rawValue: 768) }
        public static var fileManagerUnmountBusy: Code { Code(rawValue: 769) }
        public static var keyValueValidation: Code { Code(rawValue: 1024) }
        public static var formatting: Code { Code(rawValue: 2048) }
        public static var userCancelled: Code { Code(rawValue: 3072) }
        public static var featureUnsupported: Code { Code(rawValue: 3328) }
        public static var executableNotLoadable: Code { Code(rawValue: 3584) }
        public static var executableArchitectureMismatch: Code { Code(rawValue: 3585) }
        public static var executableRuntimeMismatch: Code { Code(rawValue: 3586) }
        public static var executableLoad: Code { Code(rawValue: 3587) }
        public static var executableLink: Code { Code(rawValue: 3588) }
        public static var propertyListReadCorrupt: Code { Code(rawValue: 3840) }
        public static var propertyListReadUnknownVersion: Code { Code(rawValue: 3841) }
        public static var propertyListReadStream: Code { Code(rawValue: 3842) }
        public static var propertyListWriteStream: Code { Code(rawValue: 3851) }
        public static var propertyListWriteInvalid: Code { Code(rawValue: 3852) }
        public static var xpcConnectionInterrupted: Code { Code(rawValue: 4097) }
        public static var xpcConnectionInvalid: Code { Code(rawValue: 4099) }
        public static var xpcConnectionReplyInvalid: Code { Code(rawValue: 4101) }
        public static var ubiquitousFileUnavailable: Code { Code(rawValue: 4353) }
        public static var ubiquitousFileNotUploadedDueToQuota: Code { Code(rawValue: 4354) }
        public static var ubiquitousFileUbiquityServerNotAvailable: Code { Code(rawValue: 4355) }
        public static var userActivityHandoffFailed: Code { Code(rawValue: 4608) }
        public static var userActivityConnectionUnavailable: Code { Code(rawValue: 4609) }
        public static var userActivityRemoteApplicationTimedOut: Code { Code(rawValue: 4610) }
        public static var userActivityHandoffUserInfoTooLarge: Code { Code(rawValue: 4611) }
        public static var coderReadCorrupt: Code { Code(rawValue: 4864) }
        public static var coderValueNotFound: Code { Code(rawValue: 4865) }
        public static var coderInvalidValue: Code { Code(rawValue: 4866) }
    }
    public static var fileNoSuchFile: Code { .fileNoSuchFile }
    public static var fileLocking: Code { .fileLocking }
    public static var fileReadUnknown: Code { .fileReadUnknown }
    public static var fileReadNoPermission: Code { .fileReadNoPermission }
    public static var fileReadInvalidFileName: Code { .fileReadInvalidFileName }
    public static var fileReadCorruptFile: Code { .fileReadCorruptFile }
    public static var fileReadNoSuchFile: Code { .fileReadNoSuchFile }
    public static var fileReadInapplicableStringEncoding: Code { .fileReadInapplicableStringEncoding }
    public static var fileReadUnsupportedScheme: Code { .fileReadUnsupportedScheme }
    public static var fileReadTooLarge: Code { .fileReadTooLarge }
    public static var fileReadUnknownStringEncoding: Code { .fileReadUnknownStringEncoding }
    public static var fileWriteUnknown: Code { .fileWriteUnknown }
    public static var fileWriteNoPermission: Code { .fileWriteNoPermission }
    public static var fileWriteInvalidFileName: Code { .fileWriteInvalidFileName }
    public static var fileWriteFileExists: Code { .fileWriteFileExists }
    public static var fileWriteInapplicableStringEncoding: Code { .fileWriteInapplicableStringEncoding }
    public static var fileWriteUnsupportedScheme: Code { .fileWriteUnsupportedScheme }
    public static var fileWriteOutOfSpace: Code { .fileWriteOutOfSpace }
    public static var fileWriteVolumeReadOnly: Code { .fileWriteVolumeReadOnly }
    public static var fileManagerUnmountUnknown: Code { .fileManagerUnmountUnknown }
    public static var fileManagerUnmountBusy: Code { .fileManagerUnmountBusy }
    public static var keyValueValidation: Code { .keyValueValidation }
    public static var formatting: Code { .formatting }
    public static var userCancelled: Code { .userCancelled }
    public static var featureUnsupported: Code { .featureUnsupported }
    public static var executableNotLoadable: Code { .executableNotLoadable }
    public static var executableArchitectureMismatch: Code { .executableArchitectureMismatch }
    public static var executableRuntimeMismatch: Code { .executableRuntimeMismatch }
    public static var executableLoad: Code { .executableLoad }
    public static var executableLink: Code { .executableLink }
    public static var propertyListReadCorrupt: Code { .propertyListReadCorrupt }
    public static var propertyListReadUnknownVersion: Code { .propertyListReadUnknownVersion }
    public static var propertyListReadStream: Code { .propertyListReadStream }
    public static var propertyListWriteStream: Code { .propertyListWriteStream }
    public static var propertyListWriteInvalid: Code { .propertyListWriteInvalid }
    public static var xpcConnectionInterrupted: Code { .xpcConnectionInterrupted }
    public static var xpcConnectionInvalid: Code { .xpcConnectionInvalid }
    public static var xpcConnectionReplyInvalid: Code { .xpcConnectionReplyInvalid }
    public static var ubiquitousFileUnavailable: Code { .ubiquitousFileUnavailable }
    public static var ubiquitousFileNotUploadedDueToQuota: Code { .ubiquitousFileNotUploadedDueToQuota }
    public static var ubiquitousFileUbiquityServerNotAvailable: Code { .ubiquitousFileUbiquityServerNotAvailable }
    public static var userActivityHandoffFailed: Code { .userActivityHandoffFailed }
    public static var userActivityConnectionUnavailable: Code { .userActivityConnectionUnavailable }
    public static var userActivityRemoteApplicationTimedOut: Code { .userActivityRemoteApplicationTimedOut }
    public static var userActivityHandoffUserInfoTooLarge: Code { .userActivityHandoffUserInfoTooLarge }
    public static var coderReadCorrupt: Code { .coderReadCorrupt }
    public static var coderValueNotFound: Code { .coderValueNotFound }
    public static var coderInvalidValue: Code { .coderInvalidValue }
}

extension URLError {
    public struct Code: _ErrorCodeProtocol, RawRepresentable, Hashable, Sendable {
        public typealias _ErrorType = URLError
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static var unknown: Code { Code(rawValue: -1) }
        public static var backgroundSessionRequiresSharedContainer: Code { Code(rawValue: -995) }
        public static var backgroundSessionInUseByAnotherProcess: Code { Code(rawValue: -996) }
        public static var backgroundSessionWasDisconnected: Code { Code(rawValue: -997) }
        public static var cancelled: Code { Code(rawValue: -999) }
        public static var badURL: Code { Code(rawValue: -1000) }
        public static var timedOut: Code { Code(rawValue: -1001) }
        public static var unsupportedURL: Code { Code(rawValue: -1002) }
        public static var cannotFindHost: Code { Code(rawValue: -1003) }
        public static var cannotConnectToHost: Code { Code(rawValue: -1004) }
        public static var networkConnectionLost: Code { Code(rawValue: -1005) }
        public static var dnsLookupFailed: Code { Code(rawValue: -1006) }
        public static var httpTooManyRedirects: Code { Code(rawValue: -1007) }
        public static var resourceUnavailable: Code { Code(rawValue: -1008) }
        public static var notConnectedToInternet: Code { Code(rawValue: -1009) }
        public static var redirectToNonExistentLocation: Code { Code(rawValue: -1010) }
        public static var badServerResponse: Code { Code(rawValue: -1011) }
        public static var userCancelledAuthentication: Code { Code(rawValue: -1012) }
        public static var userAuthenticationRequired: Code { Code(rawValue: -1013) }
        public static var zeroByteResource: Code { Code(rawValue: -1014) }
        public static var cannotDecodeRawData: Code { Code(rawValue: -1015) }
        public static var cannotDecodeContentData: Code { Code(rawValue: -1016) }
        public static var cannotParseResponse: Code { Code(rawValue: -1017) }
        public static var internationalRoamingOff: Code { Code(rawValue: -1018) }
        public static var callIsActive: Code { Code(rawValue: -1019) }
        public static var dataNotAllowed: Code { Code(rawValue: -1020) }
        public static var requestBodyStreamExhausted: Code { Code(rawValue: -1021) }
        public static var appTransportSecurityRequiresSecureConnection: Code { Code(rawValue: -1022) }
        public static var fileDoesNotExist: Code { Code(rawValue: -1100) }
        public static var fileIsDirectory: Code { Code(rawValue: -1101) }
        public static var noPermissionsToReadFile: Code { Code(rawValue: -1102) }
        public static var dataLengthExceedsMaximum: Code { Code(rawValue: -1103) }
        public static var secureConnectionFailed: Code { Code(rawValue: -1201) }
        public static var serverCertificateHasBadDate: Code { Code(rawValue: -1202) }
        public static var serverCertificateUntrusted: Code { Code(rawValue: -1203) }
        public static var serverCertificateHasUnknownRoot: Code { Code(rawValue: -1204) }
        public static var serverCertificateNotYetValid: Code { Code(rawValue: -1205) }
        public static var clientCertificateRejected: Code { Code(rawValue: -1206) }
        public static var clientCertificateRequired: Code { Code(rawValue: -1207) }
        public static var cannotLoadFromNetwork: Code { Code(rawValue: -2000) }
        public static var cannotCreateFile: Code { Code(rawValue: -3000) }
        public static var cannotOpenFile: Code { Code(rawValue: -3001) }
        public static var cannotCloseFile: Code { Code(rawValue: -3002) }
        public static var cannotWriteToFile: Code { Code(rawValue: -3003) }
        public static var cannotRemoveFile: Code { Code(rawValue: -3004) }
        public static var cannotMoveFile: Code { Code(rawValue: -3005) }
        public static var downloadDecodingFailedMidStream: Code { Code(rawValue: -3006) }
        public static var downloadDecodingFailedToComplete: Code { Code(rawValue: -3007) }
    }
    public static var unknown: Code { .unknown }
    public static var backgroundSessionRequiresSharedContainer: Code { .backgroundSessionRequiresSharedContainer }
    public static var backgroundSessionInUseByAnotherProcess: Code { .backgroundSessionInUseByAnotherProcess }
    public static var backgroundSessionWasDisconnected: Code { .backgroundSessionWasDisconnected }
    public static var cancelled: Code { .cancelled }
    public static var badURL: Code { .badURL }
    public static var timedOut: Code { .timedOut }
    public static var unsupportedURL: Code { .unsupportedURL }
    public static var cannotFindHost: Code { .cannotFindHost }
    public static var cannotConnectToHost: Code { .cannotConnectToHost }
    public static var networkConnectionLost: Code { .networkConnectionLost }
    public static var dnsLookupFailed: Code { .dnsLookupFailed }
    public static var httpTooManyRedirects: Code { .httpTooManyRedirects }
    public static var resourceUnavailable: Code { .resourceUnavailable }
    public static var notConnectedToInternet: Code { .notConnectedToInternet }
    public static var redirectToNonExistentLocation: Code { .redirectToNonExistentLocation }
    public static var badServerResponse: Code { .badServerResponse }
    public static var userCancelledAuthentication: Code { .userCancelledAuthentication }
    public static var userAuthenticationRequired: Code { .userAuthenticationRequired }
    public static var zeroByteResource: Code { .zeroByteResource }
    public static var cannotDecodeRawData: Code { .cannotDecodeRawData }
    public static var cannotDecodeContentData: Code { .cannotDecodeContentData }
    public static var cannotParseResponse: Code { .cannotParseResponse }
    public static var internationalRoamingOff: Code { .internationalRoamingOff }
    public static var callIsActive: Code { .callIsActive }
    public static var dataNotAllowed: Code { .dataNotAllowed }
    public static var requestBodyStreamExhausted: Code { .requestBodyStreamExhausted }
    public static var appTransportSecurityRequiresSecureConnection: Code { .appTransportSecurityRequiresSecureConnection }
    public static var fileDoesNotExist: Code { .fileDoesNotExist }
    public static var fileIsDirectory: Code { .fileIsDirectory }
    public static var noPermissionsToReadFile: Code { .noPermissionsToReadFile }
    public static var dataLengthExceedsMaximum: Code { .dataLengthExceedsMaximum }
    public static var secureConnectionFailed: Code { .secureConnectionFailed }
    public static var serverCertificateHasBadDate: Code { .serverCertificateHasBadDate }
    public static var serverCertificateUntrusted: Code { .serverCertificateUntrusted }
    public static var serverCertificateHasUnknownRoot: Code { .serverCertificateHasUnknownRoot }
    public static var serverCertificateNotYetValid: Code { .serverCertificateNotYetValid }
    public static var clientCertificateRejected: Code { .clientCertificateRejected }
    public static var clientCertificateRequired: Code { .clientCertificateRequired }
    public static var cannotLoadFromNetwork: Code { .cannotLoadFromNetwork }
    public static var cannotCreateFile: Code { .cannotCreateFile }
    public static var cannotOpenFile: Code { .cannotOpenFile }
    public static var cannotCloseFile: Code { .cannotCloseFile }
    public static var cannotWriteToFile: Code { .cannotWriteToFile }
    public static var cannotRemoveFile: Code { .cannotRemoveFile }
    public static var cannotMoveFile: Code { .cannotMoveFile }
    public static var downloadDecodingFailedMidStream: Code { .downloadDecodingFailedMidStream }
    public static var downloadDecodingFailedToComplete: Code { .downloadDecodingFailedToComplete }
}

public let NSCocoaErrorDomain = "NSCocoaErrorDomain"
public let NSCoderReadCorruptError = 4864
public let NSCoderValueNotFoundError = 4865
public let NSDebugDescriptionErrorKey = "NSDebugDescription"
public let NSExecutableArchitectureMismatchError = 3585
public let NSExecutableLinkError = 3588
public let NSExecutableLoadError = 3587
public let NSExecutableNotLoadableError = 3584
public let NSExecutableRuntimeMismatchError = 3586
public let NSFeatureUnsupportedError = 3328
public let NSFileLockingError = 255
public let NSFileManagerUnmountBusyError = 769
public let NSFileManagerUnmountUnknownError = 768
public let NSFileNoSuchFileError = 4
public let NSFilePathErrorKey = "NSFilePath"
public let NSFileReadCorruptFileError = 259
public let NSFileReadInapplicableStringEncodingError = 261
public let NSFileReadInvalidFileNameError = 258
public let NSFileReadNoPermissionError = 257
public let NSFileReadNoSuchFileError = 260
public let NSFileReadTooLargeError = 263
public let NSFileReadUnknownError = 256
public let NSFileReadUnknownStringEncodingError = 264
public let NSFileReadUnsupportedSchemeError = 262
public let NSFileWriteFileExistsError = 516
public let NSFileWriteInapplicableStringEncodingError = 517
public let NSFileWriteInvalidFileNameError = 514
public let NSFileWriteNoPermissionError = 513
public let NSFileWriteOutOfSpaceError = 640
public let NSFileWriteUnknownError = 512
public let NSFileWriteUnsupportedSchemeError = 518
public let NSFileWriteVolumeReadOnlyError = 642
public let NSFormattingError = 2048
public let NSHelpAnchorErrorKey = "NSHelpAnchor"
public let NSKeyValueValidationError = 1024
public let NSLocalizedDescriptionKey = "NSLocalizedDescription"
public let NSLocalizedFailureReasonErrorKey = "NSLocalizedFailureReason"
public let NSLocalizedRecoveryOptionsErrorKey = "NSLocalizedRecoveryOptions"
public let NSLocalizedRecoverySuggestionErrorKey = "NSLocalizedRecoverySuggestion"
public let NSMachErrorDomain = "NSMachErrorDomain"
public let NSOSStatusErrorDomain = "NSOSStatusErrorDomain"
public let NSPOSIXErrorDomain = "NSPOSIXErrorDomain"
public let NSPropertyListReadCorruptError = 3840
public let NSPropertyListReadStreamError = 3842
public let NSPropertyListReadUnknownVersionError = 3841
public let NSPropertyListWriteInvalidError = 3852
public let NSPropertyListWriteStreamError = 3851
public let NSRecoveryAttempterErrorKey = "NSRecoveryAttempter"
public let NSStringEncodingErrorKey = "NSStringEncodingErrorKey"
public let NSURLErrorAppTransportSecurityRequiresSecureConnection = -1022
public let NSURLErrorBackgroundSessionInUseByAnotherProcess = -996
public let NSURLErrorBackgroundSessionRequiresSharedContainer = -995
public let NSURLErrorBackgroundSessionWasDisconnected = -997
public let NSURLErrorBackgroundTaskCancelledReasonKey = "NSURLErrorBackgroundTaskCancelledReasonKey"
public let NSURLErrorBadServerResponse = -1011
public let NSURLErrorBadURL = -1000
public let NSURLErrorCallIsActive = -1019
public let NSURLErrorCancelled = -999
public let NSURLErrorCancelledReasonBackgroundUpdatesDisabled = 1
public let NSURLErrorCancelledReasonInsufficientSystemResources = 2
public let NSURLErrorCancelledReasonUserForceQuitApplication = 0
public let NSURLErrorCannotCloseFile = -3002
public let NSURLErrorCannotConnectToHost = -1004
public let NSURLErrorCannotCreateFile = -3000
public let NSURLErrorCannotDecodeContentData = -1016
public let NSURLErrorCannotDecodeRawData = -1015
public let NSURLErrorCannotFindHost = -1003
public let NSURLErrorCannotLoadFromNetwork = -2000
public let NSURLErrorCannotMoveFile = -3005
public let NSURLErrorCannotOpenFile = -3001
public let NSURLErrorCannotParseResponse = -1017
public let NSURLErrorCannotRemoveFile = -3004
public let NSURLErrorCannotWriteToFile = -3003
public let NSURLErrorClientCertificateRejected = -1206
public let NSURLErrorClientCertificateRequired = -1207
public let NSURLErrorDNSLookupFailed = -1006
public let NSURLErrorDataLengthExceedsMaximum = -1103
public let NSURLErrorDataNotAllowed = -1020
public let NSURLErrorDomain = "NSURLErrorDomain"
public let NSURLErrorDownloadDecodingFailedMidStream = -3006
public let NSURLErrorDownloadDecodingFailedToComplete = -3007
public let NSURLErrorFailingURLErrorKey = "NSErrorFailingURLKey"
public let NSURLErrorFailingURLPeerTrustErrorKey = "NSURLErrorFailingURLPeerTrustErrorKey"
public let NSURLErrorFailingURLStringErrorKey = "NSErrorFailingURLStringKey"
public let NSURLErrorFileDoesNotExist = -1100
public let NSURLErrorFileIsDirectory = -1101
public let NSURLErrorHTTPTooManyRedirects = -1007
public let NSURLErrorInternationalRoamingOff = -1018
public let NSURLErrorKey = "NSURL"
public let NSURLErrorNetworkConnectionLost = -1005
public let NSURLErrorNoPermissionsToReadFile = -1102
public let NSURLErrorNotConnectedToInternet = -1009
public let NSURLErrorRedirectToNonExistentLocation = -1010
public let NSURLErrorRequestBodyStreamExhausted = -1021
public let NSURLErrorResourceUnavailable = -1008
public let NSURLErrorSecureConnectionFailed = -1201
public let NSURLErrorServerCertificateHasBadDate = -1202
public let NSURLErrorServerCertificateHasUnknownRoot = -1204
public let NSURLErrorServerCertificateNotYetValid = -1205
public let NSURLErrorServerCertificateUntrusted = -1203
public let NSURLErrorTimedOut = -1001
public let NSURLErrorUnknown = -1
public let NSURLErrorUnsupportedURL = -1002
public let NSURLErrorUserAuthenticationRequired = -1013
public let NSURLErrorUserCancelledAuthentication = -1012
public let NSURLErrorZeroByteResource = -1014
public let NSUbiquitousFileNotUploadedDueToQuotaError = 4354
public let NSUbiquitousFileUbiquityServerNotAvailable = 4355
public let NSUbiquitousFileUnavailableError = 4353
public let NSUnderlyingErrorKey = "NSUnderlyingError"
public let NSUserActivityConnectionUnavailableError = 4609
public let NSUserActivityHandoffFailedError = 4608
public let NSUserActivityHandoffUserInfoTooLargeError = 4611
public let NSUserActivityRemoteApplicationTimedOutError = 4610
public let NSUserCancelledError = 3072
public let NSLocalizedFailureErrorKey = "NSLocalizedFailure"
public let NSMultipleUnderlyingErrorsKey = "NSMultipleUnderlyingErrorsKey"

/// With the numbers that Apple's systems have, which from 35 on aren't Linux's.
public enum POSIXErrorCode: Int32, Hashable, Sendable {
    case EPERM = 1, ENOENT = 2, ESRCH = 3, EINTR = 4, EIO = 5, ENXIO = 6, E2BIG = 7, ENOEXEC = 8, EBADF = 9, ECHILD = 10, EDEADLK = 11, ENOMEM = 12, EACCES = 13, EFAULT = 14, ENOTBLK = 15, EBUSY = 16
    case EEXIST = 17, EXDEV = 18, ENODEV = 19, ENOTDIR = 20, EISDIR = 21, EINVAL = 22, ENFILE = 23, EMFILE = 24, ENOTTY = 25, ETXTBSY = 26, EFBIG = 27, ENOSPC = 28, ESPIPE = 29, EROFS = 30
    case EMLINK = 31, EPIPE = 32, EDOM = 33, ERANGE = 34, EAGAIN = 35, EINPROGRESS = 36, EALREADY = 37, ENOTSOCK = 38, EDESTADDRREQ = 39, EMSGSIZE = 40, EPROTOTYPE = 41, ENOPROTOOPT = 42
    case EPROTONOSUPPORT = 43, ESOCKTNOSUPPORT = 44, ENOTSUP = 45, EPFNOSUPPORT = 46, EAFNOSUPPORT = 47, EADDRINUSE = 48, EADDRNOTAVAIL = 49, ENETDOWN = 50, ENETUNREACH = 51, ENETRESET = 52
    case ECONNABORTED = 53, ECONNRESET = 54, ENOBUFS = 55, EISCONN = 56, ENOTCONN = 57, ESHUTDOWN = 58, ETOOMANYREFS = 59, ETIMEDOUT = 60, ECONNREFUSED = 61, ELOOP = 62, ENAMETOOLONG = 63
    case EHOSTDOWN = 64, EHOSTUNREACH = 65, ENOTEMPTY = 66, EPROCLIM = 67, EUSERS = 68, EDQUOT = 69, ESTALE = 70, EREMOTE = 71, EBADRPC = 72, ERPCMISMATCH = 73, EPROGUNAVAIL = 74, EPROGMISMATCH = 75
    case EPROCUNAVAIL = 76, ENOLCK = 77, ENOSYS = 78, EFTYPE = 79, EAUTH = 80, ENEEDAUTH = 81, EPWROFF = 82, EDEVERR = 83, EOVERFLOW = 84, EBADEXEC = 85, EBADARCH = 86, ESHLIBVERS = 87
    case EBADMACHO = 88, ECANCELED = 89, EIDRM = 90, ENOMSG = 91, EILSEQ = 92, ENOATTR = 93, EBADMSG = 94, EMULTIHOP = 95, ENODATA = 96, ENOLINK = 97, ENOSR = 98, ENOSTR = 99, EPROTO = 100
    case ETIME = 101, EOPNOTSUPP = 102, ENOPOLICY = 103, ENOTRECOVERABLE = 104, EOWNERDEAD = 105, EQFULL = 106
    public static var EWOULDBLOCK: POSIXErrorCode { .EAGAIN }
}
extension POSIXError {
    public static var EPERM: POSIXErrorCode { .EPERM }
    public static var ENOENT: POSIXErrorCode { .ENOENT }
    public static var ESRCH: POSIXErrorCode { .ESRCH }
    public static var EINTR: POSIXErrorCode { .EINTR }
    public static var EIO: POSIXErrorCode { .EIO }
    public static var ENXIO: POSIXErrorCode { .ENXIO }
    public static var E2BIG: POSIXErrorCode { .E2BIG }
    public static var ENOEXEC: POSIXErrorCode { .ENOEXEC }
    public static var EBADF: POSIXErrorCode { .EBADF }
    public static var ECHILD: POSIXErrorCode { .ECHILD }
    public static var EDEADLK: POSIXErrorCode { .EDEADLK }
    public static var ENOMEM: POSIXErrorCode { .ENOMEM }
    public static var EACCES: POSIXErrorCode { .EACCES }
    public static var EFAULT: POSIXErrorCode { .EFAULT }
    public static var ENOTBLK: POSIXErrorCode { .ENOTBLK }
    public static var EBUSY: POSIXErrorCode { .EBUSY }
    public static var EEXIST: POSIXErrorCode { .EEXIST }
    public static var EXDEV: POSIXErrorCode { .EXDEV }
    public static var ENODEV: POSIXErrorCode { .ENODEV }
    public static var ENOTDIR: POSIXErrorCode { .ENOTDIR }
    public static var EISDIR: POSIXErrorCode { .EISDIR }
    public static var EINVAL: POSIXErrorCode { .EINVAL }
    public static var ENFILE: POSIXErrorCode { .ENFILE }
    public static var EMFILE: POSIXErrorCode { .EMFILE }
    public static var ENOTTY: POSIXErrorCode { .ENOTTY }
    public static var ETXTBSY: POSIXErrorCode { .ETXTBSY }
    public static var EFBIG: POSIXErrorCode { .EFBIG }
    public static var ENOSPC: POSIXErrorCode { .ENOSPC }
    public static var ESPIPE: POSIXErrorCode { .ESPIPE }
    public static var EROFS: POSIXErrorCode { .EROFS }
    public static var EMLINK: POSIXErrorCode { .EMLINK }
    public static var EPIPE: POSIXErrorCode { .EPIPE }
    public static var EDOM: POSIXErrorCode { .EDOM }
    public static var ERANGE: POSIXErrorCode { .ERANGE }
    public static var EAGAIN: POSIXErrorCode { .EAGAIN }
    public static var EINPROGRESS: POSIXErrorCode { .EINPROGRESS }
    public static var EALREADY: POSIXErrorCode { .EALREADY }
    public static var ENOTSOCK: POSIXErrorCode { .ENOTSOCK }
    public static var EDESTADDRREQ: POSIXErrorCode { .EDESTADDRREQ }
    public static var EMSGSIZE: POSIXErrorCode { .EMSGSIZE }
    public static var EPROTOTYPE: POSIXErrorCode { .EPROTOTYPE }
    public static var ENOPROTOOPT: POSIXErrorCode { .ENOPROTOOPT }
    public static var EPROTONOSUPPORT: POSIXErrorCode { .EPROTONOSUPPORT }
    public static var ESOCKTNOSUPPORT: POSIXErrorCode { .ESOCKTNOSUPPORT }
    public static var ENOTSUP: POSIXErrorCode { .ENOTSUP }
    public static var EPFNOSUPPORT: POSIXErrorCode { .EPFNOSUPPORT }
    public static var EAFNOSUPPORT: POSIXErrorCode { .EAFNOSUPPORT }
    public static var EADDRINUSE: POSIXErrorCode { .EADDRINUSE }
    public static var EADDRNOTAVAIL: POSIXErrorCode { .EADDRNOTAVAIL }
    public static var ENETDOWN: POSIXErrorCode { .ENETDOWN }
    public static var ENETUNREACH: POSIXErrorCode { .ENETUNREACH }
    public static var ENETRESET: POSIXErrorCode { .ENETRESET }
    public static var ECONNABORTED: POSIXErrorCode { .ECONNABORTED }
    public static var ECONNRESET: POSIXErrorCode { .ECONNRESET }
    public static var ENOBUFS: POSIXErrorCode { .ENOBUFS }
    public static var EISCONN: POSIXErrorCode { .EISCONN }
    public static var ENOTCONN: POSIXErrorCode { .ENOTCONN }
    public static var ESHUTDOWN: POSIXErrorCode { .ESHUTDOWN }
    public static var ETOOMANYREFS: POSIXErrorCode { .ETOOMANYREFS }
    public static var ETIMEDOUT: POSIXErrorCode { .ETIMEDOUT }
    public static var ECONNREFUSED: POSIXErrorCode { .ECONNREFUSED }
    public static var ELOOP: POSIXErrorCode { .ELOOP }
    public static var ENAMETOOLONG: POSIXErrorCode { .ENAMETOOLONG }
    public static var EHOSTDOWN: POSIXErrorCode { .EHOSTDOWN }
    public static var EHOSTUNREACH: POSIXErrorCode { .EHOSTUNREACH }
    public static var ENOTEMPTY: POSIXErrorCode { .ENOTEMPTY }
    public static var EPROCLIM: POSIXErrorCode { .EPROCLIM }
    public static var EUSERS: POSIXErrorCode { .EUSERS }
    public static var EDQUOT: POSIXErrorCode { .EDQUOT }
    public static var ESTALE: POSIXErrorCode { .ESTALE }
    public static var EREMOTE: POSIXErrorCode { .EREMOTE }
    public static var EBADRPC: POSIXErrorCode { .EBADRPC }
    public static var ERPCMISMATCH: POSIXErrorCode { .ERPCMISMATCH }
    public static var EPROGUNAVAIL: POSIXErrorCode { .EPROGUNAVAIL }
    public static var EPROGMISMATCH: POSIXErrorCode { .EPROGMISMATCH }
    public static var EPROCUNAVAIL: POSIXErrorCode { .EPROCUNAVAIL }
    public static var ENOLCK: POSIXErrorCode { .ENOLCK }
    public static var ENOSYS: POSIXErrorCode { .ENOSYS }
    public static var EFTYPE: POSIXErrorCode { .EFTYPE }
    public static var EAUTH: POSIXErrorCode { .EAUTH }
    public static var ENEEDAUTH: POSIXErrorCode { .ENEEDAUTH }
    public static var EPWROFF: POSIXErrorCode { .EPWROFF }
    public static var EDEVERR: POSIXErrorCode { .EDEVERR }
    public static var EOVERFLOW: POSIXErrorCode { .EOVERFLOW }
    public static var EBADEXEC: POSIXErrorCode { .EBADEXEC }
    public static var EBADARCH: POSIXErrorCode { .EBADARCH }
    public static var ESHLIBVERS: POSIXErrorCode { .ESHLIBVERS }
    public static var EBADMACHO: POSIXErrorCode { .EBADMACHO }
    public static var ECANCELED: POSIXErrorCode { .ECANCELED }
    public static var EIDRM: POSIXErrorCode { .EIDRM }
    public static var ENOMSG: POSIXErrorCode { .ENOMSG }
    public static var EILSEQ: POSIXErrorCode { .EILSEQ }
    public static var ENOATTR: POSIXErrorCode { .ENOATTR }
    public static var EBADMSG: POSIXErrorCode { .EBADMSG }
    public static var EMULTIHOP: POSIXErrorCode { .EMULTIHOP }
    public static var ENODATA: POSIXErrorCode { .ENODATA }
    public static var ENOLINK: POSIXErrorCode { .ENOLINK }
    public static var ENOSR: POSIXErrorCode { .ENOSR }
    public static var ENOSTR: POSIXErrorCode { .ENOSTR }
    public static var EPROTO: POSIXErrorCode { .EPROTO }
    public static var ETIME: POSIXErrorCode { .ETIME }
    public static var EOPNOTSUPP: POSIXErrorCode { .EOPNOTSUPP }
    public static var ENOPOLICY: POSIXErrorCode { .ENOPOLICY }
    public static var ENOTRECOVERABLE: POSIXErrorCode { .ENOTRECOVERABLE }
    public static var EOWNERDEAD: POSIXErrorCode { .EOWNERDEAD }
    public static var EQFULL: POSIXErrorCode { .EQFULL }
    public static var EWOULDBLOCK: POSIXErrorCode { .EAGAIN }
}
/// What `strerror` says there, one line for each number from 0.
let posixTexts = """
    Undefined error: 0
    Operation not permitted
    No such file or directory
    No such process
    Interrupted system call
    Input/output error
    Device not configured
    Argument list too long
    Exec format error
    Bad file descriptor
    No child processes
    Resource deadlock avoided
    Cannot allocate memory
    Permission denied
    Bad address
    Block device required
    Resource busy
    File exists
    Cross-device link
    Operation not supported by device
    Not a directory
    Is a directory
    Invalid argument
    Too many open files in system
    Too many open files
    Inappropriate ioctl for device
    Text file busy
    File too large
    No space left on device
    Illegal seek
    Read-only file system
    Too many links
    Broken pipe
    Numerical argument out of domain
    Result too large
    Resource temporarily unavailable
    Operation now in progress
    Operation already in progress
    Socket operation on non-socket
    Destination address required
    Message too long
    Protocol wrong type for socket
    Protocol not available
    Protocol not supported
    Socket type not supported
    Operation not supported
    Protocol family not supported
    Address family not supported by protocol family
    Address already in use
    Can't assign requested address
    Network is down
    Network is unreachable
    Network dropped connection on reset
    Software caused connection abort
    Connection reset by peer
    No buffer space available
    Socket is already connected
    Socket is not connected
    Can't send after socket shutdown
    Too many references: can't splice
    Operation timed out
    Connection refused
    Too many levels of symbolic links
    File name too long
    Host is down
    No route to host
    Directory not empty
    Too many processes
    Too many users
    Disc quota exceeded
    Stale NFS file handle
    Too many levels of remote in path
    RPC struct is bad
    RPC version wrong
    RPC prog. not avail
    Program version wrong
    Bad procedure for program
    No locks available
    Function not implemented
    Inappropriate file type or format
    Authentication error
    Need authenticator
    Device power is off
    Device error
    Value too large to be stored in data type
    Bad executable (or shared library)
    Bad CPU type in executable
    Shared library version mismatch
    Malformed Mach-o file
    Operation canceled
    Identifier removed
    No message of desired type
    Illegal byte sequence
    Attribute not found
    Bad message
    EMULTIHOP (Reserved)
    No message available on STREAM
    ENOLINK (Reserved)
    No STREAM resources
    Not a STREAM
    Protocol error
    STREAM ioctl timeout
    Operation not supported on socket
    Policy not found
    State not recoverable
    Previous owner died
    Interface output queue is full
    """
