// The numbers and words of CFNetwork, and what a CFNetService says of itself, as Apple's.
import Foundation
nonisolated(unsafe) var only = ""
func tell(_ s: String) { Swift.print(s) }
func part(_ n: String, _ body: () async throws -> Void) async { if only.isEmpty || only == n { do { try await body() } catch { tell("thrown \(error)") } } }
func asks() async throws {
    await part("errors") {
        do { let all: [(String, CFNetServiceMonitorType)] = [("TXT", .TXT)]; for (n, e) in all { tell("CFNetServiceMonitorType.\(n) \(e.rawValue)") } }
        do { let all: [(String, CFNetServicesError)] = [("unknown", .unknown), ("collision", .collision), ("notFound", .notFound), ("inProgress", .inProgress), ("badArgument", .badArgument), ("cancel", .cancel), ("invalid", .invalid), ("timeout", .timeout), ("missingRequiredConfiguration", .missingRequiredConfiguration)]; for (n, e) in all { tell("CFNetServicesError.\(n) \(e.rawValue)") } }
        do { let all: [(String, CFNetworkErrors)] = [("cfHostErrorHostNotFound", .cfHostErrorHostNotFound), ("cfHostErrorUnknown", .cfHostErrorUnknown), ("cfsocksErrorUnknownClientVersion", .cfsocksErrorUnknownClientVersion), ("cfsocksErrorUnsupportedServerVersion", .cfsocksErrorUnsupportedServerVersion), ("cfsocks4ErrorRequestFailed", .cfsocks4ErrorRequestFailed), ("cfsocks4ErrorIdentdFailed", .cfsocks4ErrorIdentdFailed), ("cfsocks4ErrorIdConflict", .cfsocks4ErrorIdConflict), ("cfsocks4ErrorUnknownStatusCode", .cfsocks4ErrorUnknownStatusCode), ("cfsocks5ErrorBadState", .cfsocks5ErrorBadState), ("cfsocks5ErrorBadResponseAddr", .cfsocks5ErrorBadResponseAddr), ("cfsocks5ErrorBadCredentials", .cfsocks5ErrorBadCredentials), ("cfsocks5ErrorUnsupportedNegotiationMethod", .cfsocks5ErrorUnsupportedNegotiationMethod), ("cfsocks5ErrorNoAcceptableMethod", .cfsocks5ErrorNoAcceptableMethod), ("cfftpErrorUnexpectedStatusCode", .cfftpErrorUnexpectedStatusCode), ("cfErrorHTTPAuthenticationTypeUnsupported", .cfErrorHTTPAuthenticationTypeUnsupported), ("cfErrorHTTPBadCredentials", .cfErrorHTTPBadCredentials), ("cfErrorHTTPConnectionLost", .cfErrorHTTPConnectionLost), ("cfErrorHTTPParseFailure", .cfErrorHTTPParseFailure), ("cfErrorHTTPRedirectionLoopDetected", .cfErrorHTTPRedirectionLoopDetected), ("cfErrorHTTPBadURL", .cfErrorHTTPBadURL), ("cfErrorHTTPProxyConnectionFailure", .cfErrorHTTPProxyConnectionFailure), ("cfErrorHTTPBadProxyCredentials", .cfErrorHTTPBadProxyCredentials), ("cfErrorPACFileError", .cfErrorPACFileError), ("cfErrorPACFileAuth", .cfErrorPACFileAuth), ("cfErrorHTTPSProxyConnectionFailure", .cfErrorHTTPSProxyConnectionFailure), ("cfStreamErrorHTTPSProxyFailureUnexpectedResponseToCONNECTMethod", .cfStreamErrorHTTPSProxyFailureUnexpectedResponseToCONNECTMethod), ("cfurlErrorUnknown", .cfurlErrorUnknown), ("cfurlErrorCancelled", .cfurlErrorCancelled), ("cfurlErrorBadURL", .cfurlErrorBadURL), ("cfurlErrorTimedOut", .cfurlErrorTimedOut)]; for (n, e) in all { tell("CFNetworkErrors.\(n) \(e.rawValue)") } }
        do { let all: [(String, CFNetworkErrors)] = [("cfurlErrorUnsupportedURL", .cfurlErrorUnsupportedURL), ("cfurlErrorCannotFindHost", .cfurlErrorCannotFindHost), ("cfurlErrorCannotConnectToHost", .cfurlErrorCannotConnectToHost), ("cfurlErrorNetworkConnectionLost", .cfurlErrorNetworkConnectionLost), ("cfurlErrorDNSLookupFailed", .cfurlErrorDNSLookupFailed), ("cfurlErrorHTTPTooManyRedirects", .cfurlErrorHTTPTooManyRedirects), ("cfurlErrorResourceUnavailable", .cfurlErrorResourceUnavailable), ("cfurlErrorNotConnectedToInternet", .cfurlErrorNotConnectedToInternet), ("cfurlErrorRedirectToNonExistentLocation", .cfurlErrorRedirectToNonExistentLocation), ("cfurlErrorBadServerResponse", .cfurlErrorBadServerResponse), ("cfurlErrorUserCancelledAuthentication", .cfurlErrorUserCancelledAuthentication), ("cfurlErrorUserAuthenticationRequired", .cfurlErrorUserAuthenticationRequired), ("cfurlErrorZeroByteResource", .cfurlErrorZeroByteResource), ("cfurlErrorCannotDecodeRawData", .cfurlErrorCannotDecodeRawData), ("cfurlErrorCannotDecodeContentData", .cfurlErrorCannotDecodeContentData), ("cfurlErrorCannotParseResponse", .cfurlErrorCannotParseResponse), ("cfurlErrorInternationalRoamingOff", .cfurlErrorInternationalRoamingOff), ("cfurlErrorCallIsActive", .cfurlErrorCallIsActive), ("cfurlErrorDataNotAllowed", .cfurlErrorDataNotAllowed), ("cfurlErrorRequestBodyStreamExhausted", .cfurlErrorRequestBodyStreamExhausted), ("cfurlErrorFileDoesNotExist", .cfurlErrorFileDoesNotExist), ("cfurlErrorFileIsDirectory", .cfurlErrorFileIsDirectory), ("cfurlErrorNoPermissionsToReadFile", .cfurlErrorNoPermissionsToReadFile), ("cfurlErrorDataLengthExceedsMaximum", .cfurlErrorDataLengthExceedsMaximum), ("cfurlErrorSecureConnectionFailed", .cfurlErrorSecureConnectionFailed), ("cfurlErrorServerCertificateHasBadDate", .cfurlErrorServerCertificateHasBadDate), ("cfurlErrorServerCertificateUntrusted", .cfurlErrorServerCertificateUntrusted), ("cfurlErrorServerCertificateHasUnknownRoot", .cfurlErrorServerCertificateHasUnknownRoot), ("cfurlErrorServerCertificateNotYetValid", .cfurlErrorServerCertificateNotYetValid), ("cfurlErrorClientCertificateRejected", .cfurlErrorClientCertificateRejected)]; for (n, e) in all { tell("CFNetworkErrors.\(n) \(e.rawValue)") } }
        do { let all: [(String, CFNetworkErrors)] = [("cfurlErrorClientCertificateRequired", .cfurlErrorClientCertificateRequired), ("cfurlErrorCannotLoadFromNetwork", .cfurlErrorCannotLoadFromNetwork), ("cfurlErrorCannotCreateFile", .cfurlErrorCannotCreateFile), ("cfurlErrorCannotOpenFile", .cfurlErrorCannotOpenFile), ("cfurlErrorCannotCloseFile", .cfurlErrorCannotCloseFile), ("cfurlErrorCannotWriteToFile", .cfurlErrorCannotWriteToFile), ("cfurlErrorCannotRemoveFile", .cfurlErrorCannotRemoveFile), ("cfurlErrorCannotMoveFile", .cfurlErrorCannotMoveFile), ("cfurlErrorDownloadDecodingFailedMidStream", .cfurlErrorDownloadDecodingFailedMidStream), ("cfurlErrorDownloadDecodingFailedToComplete", .cfurlErrorDownloadDecodingFailedToComplete), ("cfhttpCookieCannotParseCookieFile", .cfhttpCookieCannotParseCookieFile), ("cfNetServiceErrorUnknown", .cfNetServiceErrorUnknown), ("cfNetServiceErrorCollision", .cfNetServiceErrorCollision), ("cfNetServiceErrorNotFound", .cfNetServiceErrorNotFound), ("cfNetServiceErrorInProgress", .cfNetServiceErrorInProgress), ("cfNetServiceErrorBadArgument", .cfNetServiceErrorBadArgument), ("cfNetServiceErrorCancel", .cfNetServiceErrorCancel), ("cfNetServiceErrorInvalid", .cfNetServiceErrorInvalid), ("cfNetServiceErrorTimeout", .cfNetServiceErrorTimeout), ("cfNetServiceErrorDNSServiceFailure", .cfNetServiceErrorDNSServiceFailure), ("cfurlErrorAppTransportSecurityRequiresSecureConnection", .cfurlErrorAppTransportSecurityRequiresSecureConnection), ("cfurlErrorBackgroundSessionInUseByAnotherProcess", .cfurlErrorBackgroundSessionInUseByAnotherProcess), ("cfurlErrorBackgroundSessionWasDisconnected", .cfurlErrorBackgroundSessionWasDisconnected), ("cfurlErrorFileOutsideSafeArea", .cfurlErrorFileOutsideSafeArea)]; for (n, e) in all { tell("CFNetworkErrors.\(n) \(e.rawValue)") } }
        do { let all: [(String, CFStreamErrorHTTP)] = [("parseFailure", .parseFailure), ("redirectionLoop", .redirectionLoop), ("badURL", .badURL)]; for (n, e) in all { tell("CFStreamErrorHTTP.\(n) \(e.rawValue)") } }
        tell("\(String(describing: CFNetworkErrors(rawValue: 5))) \(String(describing: CFStreamErrorHTTP(rawValue: 5)))")
        tell("\((CFNetworkErrors.cfurlErrorTimedOut as Any) is Error)")
    }
    await part("numbers") {
        tell("kCFStreamErrorDomainWinSock \(kCFStreamErrorDomainWinSock)")
        tell("kCFStreamErrorSOCKS4IdConflict \(kCFStreamErrorSOCKS4IdConflict)")
        tell("kCFStreamErrorSOCKS4IdentdFailed \(kCFStreamErrorSOCKS4IdentdFailed)")
        tell("kCFStreamErrorSOCKS4RequestFailed \(kCFStreamErrorSOCKS4RequestFailed)")
        tell("kCFStreamErrorSOCKS4SubDomainResponse \(kCFStreamErrorSOCKS4SubDomainResponse)")
        tell("kCFStreamErrorSOCKS5SubDomainMethod \(kCFStreamErrorSOCKS5SubDomainMethod)")
        tell("kCFStreamErrorSOCKS5SubDomainResponse \(kCFStreamErrorSOCKS5SubDomainResponse)")
        tell("kCFStreamErrorSOCKS5SubDomainUserPass \(kCFStreamErrorSOCKS5SubDomainUserPass)")
        tell("kCFStreamErrorSOCKSSubDomainNone \(kCFStreamErrorSOCKSSubDomainNone)")
        tell("kCFStreamErrorSOCKSSubDomainVersionCode \(kCFStreamErrorSOCKSSubDomainVersionCode)")
        tell("kSOCKS5NoAcceptableMethod \(kSOCKS5NoAcceptableMethod)")
        tell("kCFStreamErrorSOCKS5BadResponseAddr \(kCFStreamErrorSOCKS5BadResponseAddr)")
        tell("kCFStreamErrorSOCKS5BadState \(kCFStreamErrorSOCKS5BadState)")
        tell("kCFStreamErrorSOCKSUnknownClientVersion \(kCFStreamErrorSOCKSUnknownClientVersion)")
        tell("flags \(CFNetServiceBrowserFlags.moreComing.rawValue) \(CFNetServiceBrowserFlags.isDomain.rawValue) \(CFNetServiceBrowserFlags.isDefault.rawValue) \(CFNetServiceBrowserFlags.remove.rawValue) \(CFNetServiceRegisterFlags.noAutoRename.rawValue)")
    }
    await part("words") {
        tell("kCFURLErrorFailingURLErrorKey \(kCFURLErrorFailingURLErrorKey)")
        tell("kCFURLErrorFailingURLStringErrorKey \(kCFURLErrorFailingURLStringErrorKey)")
        tell("kCFGetAddrInfoFailureKey \(kCFGetAddrInfoFailureKey)")
        tell("kCFSOCKSStatusCodeKey \(kCFSOCKSStatusCodeKey)")
        tell("kCFSOCKSVersionKey \(kCFSOCKSVersionKey)")
        tell("kCFSOCKSNegotiationMethodKey \(kCFSOCKSNegotiationMethodKey)")
        tell("kCFDNSServiceFailureKey \(kCFDNSServiceFailureKey)")
        tell("kCFFTPStatusCodeKey \(kCFFTPStatusCodeKey)")
        tell("kCFErrorDomainWinSock \(kCFErrorDomainWinSock)")
        tell("kCFStreamNetworkServiceTypeBackground \(kCFStreamNetworkServiceTypeBackground)")
        tell("kCFStreamNetworkServiceTypeCallSignaling \(kCFStreamNetworkServiceTypeCallSignaling)")
        tell("kCFStreamNetworkServiceTypeVideo \(kCFStreamNetworkServiceTypeVideo)")
        tell("kCFStreamNetworkServiceTypeVoice \(kCFStreamNetworkServiceTypeVoice)")
        tell("kCFStreamPropertyConnectionIsCellular \(kCFStreamPropertyConnectionIsCellular)")
        tell("kCFStreamPropertyNoCellular \(kCFStreamPropertyNoCellular)")
        tell("kCFStreamPropertyProxyLocalBypass \(kCFStreamPropertyProxyLocalBypass)")
        tell("kCFStreamPropertySSLContext \(kCFStreamPropertySSLContext)")
        tell("kCFStreamPropertySocketExtendedBackgroundIdleMode \(kCFStreamPropertySocketExtendedBackgroundIdleMode)")
        tell("kCFStreamPropertySocketRemoteHost \(kCFStreamPropertySocketRemoteHost)")
        tell("kCFStreamPropertySocketRemoteNetService \(kCFStreamPropertySocketRemoteNetService)")
        tell("kCFStreamNetworkServiceTypeAVStreaming \(kCFStreamNetworkServiceTypeAVStreaming)")
        tell("kCFStreamNetworkServiceTypeResponsiveAV \(kCFStreamNetworkServiceTypeResponsiveAV)")
        tell("kCFStreamNetworkServiceTypeResponsiveData \(kCFStreamNetworkServiceTypeResponsiveData)")
        tell("kCFStreamPropertyAllowConstrainedNetworkAccess \(kCFStreamPropertyAllowConstrainedNetworkAccess)")
        tell("kCFStreamPropertyAllowExpensiveNetworkAccess \(kCFStreamPropertyAllowExpensiveNetworkAccess)")
        tell("kCFStreamPropertyConnectionIsExpensive \(kCFStreamPropertyConnectionIsExpensive)")
    }
    await part("service") {
        let s = CFNetServiceCreate(nil, "local." as CFString, "_blinkask._tcp" as CFString, "One" as CFString, 4242).takeRetainedValue()
        tell("\(CFNetServiceGetDomain(s).takeUnretainedValue()) \(CFNetServiceGetType(s).takeUnretainedValue()) \(CFNetServiceGetName(s).takeUnretainedValue()) \(CFNetServiceGetPortNumber(s))")
        tell("\(String(describing: CFNetServiceGetTargetHost(s)?.takeUnretainedValue())) \(String(describing: CFNetServiceGetAddressing(s)?.takeUnretainedValue())) \(String(describing: CFNetServiceGetTXTData(s)?.takeUnretainedValue()))")
        tell("\(CFNetServiceSetTXTData(s, Data([3, 97, 61, 98]) as CFData)) \(String(describing: CFNetServiceGetTXTData(s).map { Array($0.takeUnretainedValue() as Data) }))")
        let c = CFNetServiceCreateCopy(nil, s).takeRetainedValue()
        tell("\(CFNetServiceGetName(c).takeUnretainedValue()) \(CFNetServiceGetPortNumber(c)) \(CFEqual(c, s)) \(CFHash(c) == CFHash(s)) \(c === s) \(String(describing: CFNetServiceGetTXTData(c).map { Array($0.takeUnretainedValue() as Data) }))")
        tell("\(CFGetTypeID(s) == CFNetServiceGetTypeID()) \(CFCopyTypeIDDescription(CFNetServiceGetTypeID()) as String? ?? "nil") \(CFCopyTypeIDDescription(CFNetServiceBrowserGetTypeID()) as String? ?? "nil") \(CFCopyTypeIDDescription(CFNetServiceMonitorGetTypeID()) as String? ?? "nil")")
        // Without a client both wait; with a time of zero and a name that nobody has nothing is found.
        let noPort = CFNetServiceCreate(nil, "" as CFString, "_blinkask._tcp" as CFString, "" as CFString, 0).takeRetainedValue()
        tell("\(CFNetServiceGetDomain(noPort).takeUnretainedValue())| \(CFNetServiceGetName(noPort).takeUnretainedValue())| \(CFNetServiceGetPortNumber(noPort))")
        CFNetServiceCancel(s)
        tell("cancelled")
        tell("\(CFNetServiceSetClient(s, nil, nil))")
    }
    await part("text") {
        func bytes(_ d: [String: Any]) -> String { String(describing: CFNetServiceCreateTXTDataWithDictionary(nil, d as CFDictionary).map { Array($0.takeRetainedValue() as Data) }) }
        tell(bytes(["a": "b"])); tell(bytes(["a": Data([1, 2])])); tell(bytes(["a": ""])); tell(bytes([:])); tell(bytes(["a": 5])); tell(bytes(["": "x"]))
        tell(bytes(["a": String(repeating: "x", count: 300)]))
        func back(_ b: [UInt8]) -> String {
            guard let d = CFNetServiceCreateDictionaryWithTXTData(nil, Data(b) as CFData)?.takeRetainedValue() as? [String: Any] else { return "nil" }
            return d.sorted { $0.key < $1.key }.map { "\($0.key)=\(($0.value as? Data).map { "\(Array($0))" } ?? "\(type(of: $0.value)) \($0.value)")" }.joined(separator: " ")
        }
        tell(back([3, 97, 61, 98])); tell(back([1, 97])); tell(back([2, 97, 61])); tell(back([0])); tell(back([])); tell(back([9, 97])); tell(back([3, 97, 61, 98, 3, 97, 61, 99])); tell(back([2, 61, 98]))
    }
    await part("browser") {
        var context = CFNetServiceClientContext()
        tell("\(context.version) \(context.info == nil) \(context.retain == nil)")
        let b = CFNetServiceBrowserCreate(nil, { _, _, _, _, _ in }, &context).takeRetainedValue()
        tell("\(CFGetTypeID(b) == CFNetServiceBrowserGetTypeID())")
        var e = CFStreamError()
        CFNetServiceBrowserStopSearch(b, &e)
        tell("\(e.domain) \(e.error)")
        CFNetServiceBrowserInvalidate(b)
        let s = CFNetServiceCreate(nil, "local." as CFString, "_blinkask._tcp" as CFString, "One" as CFString, 0).takeRetainedValue()
        let m = CFNetServiceMonitorCreate(nil, s, { _, _, _, _, _, _ in }, &context).takeRetainedValue()
        tell("\(CFGetTypeID(m) == CFNetServiceMonitorGetTypeID())")
        CFNetServiceMonitorStop(m, &e)
        tell("\(e.domain) \(e.error)")
        CFNetServiceMonitorInvalidate(m)
    }
}
func question() async throws { try await asks() }
try await question()
