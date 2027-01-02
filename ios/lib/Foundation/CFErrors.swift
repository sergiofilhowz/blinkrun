// CFNetwork's errors and the names of what its streams know. (The numbers are Apple's, as its documentation and headers have them.)

@_foreign public enum CFNetworkErrors: Int32, Sendable {
    case cfHostErrorHostNotFound = 1, cfHostErrorUnknown = 2
    case cfsocksErrorUnknownClientVersion = 100, cfsocksErrorUnsupportedServerVersion = 101
    case cfsocks4ErrorRequestFailed = 110, cfsocks4ErrorIdentdFailed = 111, cfsocks4ErrorIdConflict = 112, cfsocks4ErrorUnknownStatusCode = 113
    case cfsocks5ErrorBadState = 120, cfsocks5ErrorBadResponseAddr = 121, cfsocks5ErrorBadCredentials = 122, cfsocks5ErrorUnsupportedNegotiationMethod = 123, cfsocks5ErrorNoAcceptableMethod = 124
    case cfftpErrorUnexpectedStatusCode = 200
    case cfErrorHTTPAuthenticationTypeUnsupported = 300, cfErrorHTTPBadCredentials = 301, cfErrorHTTPConnectionLost = 302, cfErrorHTTPParseFailure = 303, cfErrorHTTPRedirectionLoopDetected = 304, cfErrorHTTPBadURL = 305
    case cfErrorHTTPProxyConnectionFailure = 306, cfErrorHTTPBadProxyCredentials = 307, cfErrorPACFileError = 308, cfErrorPACFileAuth = 309, cfErrorHTTPSProxyConnectionFailure = 310
    case cfStreamErrorHTTPSProxyFailureUnexpectedResponseToCONNECTMethod = 311
    case cfurlErrorBackgroundSessionInUseByAnotherProcess = -996, cfurlErrorBackgroundSessionWasDisconnected = -997, cfurlErrorUnknown = -998, cfurlErrorCancelled = -999, cfurlErrorBadURL = -1000, cfurlErrorTimedOut = -1001
    case cfurlErrorUnsupportedURL = -1002, cfurlErrorCannotFindHost = -1003, cfurlErrorCannotConnectToHost = -1004, cfurlErrorNetworkConnectionLost = -1005, cfurlErrorDNSLookupFailed = -1006, cfurlErrorHTTPTooManyRedirects = -1007
    case cfurlErrorResourceUnavailable = -1008, cfurlErrorNotConnectedToInternet = -1009, cfurlErrorRedirectToNonExistentLocation = -1010, cfurlErrorBadServerResponse = -1011, cfurlErrorUserCancelledAuthentication = -1012
    case cfurlErrorUserAuthenticationRequired = -1013, cfurlErrorZeroByteResource = -1014, cfurlErrorCannotDecodeRawData = -1015, cfurlErrorCannotDecodeContentData = -1016, cfurlErrorCannotParseResponse = -1017
    case cfurlErrorInternationalRoamingOff = -1018, cfurlErrorCallIsActive = -1019, cfurlErrorDataNotAllowed = -1020, cfurlErrorRequestBodyStreamExhausted = -1021, cfurlErrorAppTransportSecurityRequiresSecureConnection = -1022
    case cfurlErrorFileDoesNotExist = -1100, cfurlErrorFileIsDirectory = -1101, cfurlErrorNoPermissionsToReadFile = -1102, cfurlErrorDataLengthExceedsMaximum = -1103, cfurlErrorFileOutsideSafeArea = -1104
    case cfurlErrorSecureConnectionFailed = -1200, cfurlErrorServerCertificateHasBadDate = -1201, cfurlErrorServerCertificateUntrusted = -1202, cfurlErrorServerCertificateHasUnknownRoot = -1203, cfurlErrorServerCertificateNotYetValid = -1204
    case cfurlErrorClientCertificateRejected = -1205, cfurlErrorClientCertificateRequired = -1206
    case cfurlErrorCannotLoadFromNetwork = -2000
    case cfurlErrorCannotCreateFile = -3000, cfurlErrorCannotOpenFile = -3001, cfurlErrorCannotCloseFile = -3002, cfurlErrorCannotWriteToFile = -3003, cfurlErrorCannotRemoveFile = -3004, cfurlErrorCannotMoveFile = -3005
    case cfurlErrorDownloadDecodingFailedMidStream = -3006, cfurlErrorDownloadDecodingFailedToComplete = -3007
    case cfhttpCookieCannotParseCookieFile = -4000
    case cfNetServiceErrorUnknown = -72000, cfNetServiceErrorCollision = -72001, cfNetServiceErrorNotFound = -72002, cfNetServiceErrorInProgress = -72003, cfNetServiceErrorBadArgument = -72004, cfNetServiceErrorCancel = -72005
    case cfNetServiceErrorInvalid = -72006, cfNetServiceErrorTimeout = -72007, cfNetServiceErrorDNSServiceFailure = -73000
}
@_foreign public enum CFStreamErrorHTTP: Int32, Sendable { case parseFailure = -1, redirectionLoop = -2, badURL = -3 }
@_foreign public enum CFNetServicesError: Int32, Sendable { case unknown = -72000, collision = -72001, notFound = -72002, inProgress = -72003, badArgument = -72004, cancel = -72005, invalid = -72006, timeout = -72007, missingRequiredConfiguration = -72008 }

public let kCFURLErrorFailingURLErrorKey = "NSErrorFailingURLKey" as CFString, kCFURLErrorFailingURLStringErrorKey = "NSErrorFailingURLStringKey" as CFString, kCFGetAddrInfoFailureKey = "kCFGetAddrInfoFailureKey" as CFString, kCFSOCKSStatusCodeKey = "kCFSOCKSStatusCodeKey" as CFString
public let kCFSOCKSVersionKey = "kCFSOCKSVersionKey" as CFString, kCFSOCKSNegotiationMethodKey = "kCFSOCKSNegotiationMethodKey" as CFString, kCFDNSServiceFailureKey = "kCFDNSServiceFailureKey" as CFString, kCFFTPStatusCodeKey = "kCFFTPStatusCodeKey" as CFString
public let kCFErrorDomainWinSock = "kCFErrorDomainWinSock" as CFString
public let kCFStreamNetworkServiceTypeBackground = "kCFStreamNetworkServiceTypeBackground" as CFString, kCFStreamNetworkServiceTypeCallSignaling = "kCFStreamNetworkServiceTypeCallSignaling" as CFString, kCFStreamNetworkServiceTypeVideo = "kCFStreamNetworkServiceTypeVideo" as CFString, kCFStreamNetworkServiceTypeVoice = "kCFStreamNetworkServiceTypeVoice" as CFString
public let kCFStreamPropertyConnectionIsCellular = "kCFStreamPropertyConnectionIsCellular" as CFString, kCFStreamPropertyNoCellular = "kCFStreamPropertyNoCellular" as CFString, kCFStreamPropertyProxyLocalBypass = "kCFStreamPropertyProxyLocalBypass" as CFString, kCFStreamPropertySSLContext = "kCFStreamPropertySSLContext" as CFString
public let kCFStreamPropertySocketExtendedBackgroundIdleMode = "kCFStreamPropertySocketExtendedBackgroundIdleMode" as CFString, kCFStreamPropertySocketRemoteHost = "kCFStreamPropertySocketRemoteHost" as CFString, kCFStreamPropertySocketRemoteNetService = "kCFStreamPropertySocketRemoteNetService" as CFString, kCFStreamNetworkServiceTypeAVStreaming = "kCFStreamNetworkServiceTypeAVStreaming" as CFString
public let kCFStreamNetworkServiceTypeResponsiveAV = "kCFStreamNetworkServiceTypeResponsiveAV" as CFString, kCFStreamNetworkServiceTypeResponsiveData = "kCFStreamNetworkServiceTypeResponsiveData" as CFString, kCFStreamPropertyAllowConstrainedNetworkAccess = "kCFStreamPropertyAllowConstrainedNetworkAccess" as CFString, kCFStreamPropertyAllowExpensiveNetworkAccess = "kCFStreamPropertyAllowExpensiveNetworkAccess" as CFString
public let kCFStreamPropertyConnectionIsExpensive = "kCFStreamPropertyConnectionIsExpensive" as CFString
public let kCFStreamErrorDomainWinSock = 13
public let kCFStreamErrorSOCKSSubDomainNone = 0, kCFStreamErrorSOCKSSubDomainVersionCode = 1, kCFStreamErrorSOCKS4SubDomainResponse = 2, kCFStreamErrorSOCKS5SubDomainUserPass = 3, kCFStreamErrorSOCKS5SubDomainMethod = 4, kCFStreamErrorSOCKS5SubDomainResponse = 5
public let kCFStreamErrorSOCKS5BadResponseAddr = 1, kCFStreamErrorSOCKS5BadState = 2, kCFStreamErrorSOCKSUnknownClientVersion = 3, kCFStreamErrorSOCKS4RequestFailed = 91, kCFStreamErrorSOCKS4IdentdFailed = 92, kCFStreamErrorSOCKS4IdConflict = 93, kSOCKS5NoAcceptableMethod = 0xFF
/// An error of SOCKS says in its upper half where it is from.
public func CFSocketStreamSOCKSGetErrorSubdomain(_ e: UnsafePointer<CFStreamError>) -> Int32 { e.pointee.error >> 16 & 0xFFFF }
public func CFSocketStreamSOCKSGetError(_ e: UnsafePointer<CFStreamError>) -> Int32 { e.pointee.error & 0xFFFF }

// MARK: What is wrong with a connection, as the system says it

public typealias CFNetDiagnosticStatus = CFIndex
@_foreign public enum CFNetDiagnosticStatusValues: Int32, Sendable { case noErr = 0, err = -66560, connectionUp = -66559, connectionIndeterminate = -66558, connectionDown = -66557 }
public final class CFNetDiagnostic: @unchecked Sendable { fileprivate init() {} }
public func CFNetDiagnosticCreateWithStreams(_ a: CFAllocator?, _ read: CFReadStream?, _ write: CFWriteStream?) -> Unmanaged<CFNetDiagnostic> { .passRetained(CFNetDiagnostic()) }
public func CFNetDiagnosticCreateWithURL(_ a: CFAllocator, _ url: CFURL) -> Unmanaged<CFNetDiagnostic> { .passRetained(CFNetDiagnostic()) }
public func CFNetDiagnosticSetName(_ d: CFNetDiagnostic, _ name: CFString) {}
/// A phone has no such window.
public func CFNetDiagnosticDiagnoseProblemInteractively(_ d: CFNetDiagnostic) -> CFNetDiagnosticStatus { CFIndex(CFNetDiagnosticStatusValues.err.rawValue) }
public func CFNetDiagnosticCopyNetworkStatusPassively(_ d: CFNetDiagnostic, _ description: UnsafeMutablePointer<Unmanaged<CFString>?>?) -> CFNetDiagnosticStatus { unready("CFNetDiagnosticCopyNetworkStatusPassively") }
