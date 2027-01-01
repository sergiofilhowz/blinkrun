// What the keychain's dictionaries have for names and values, which are an iPhone's.

nonisolated(unsafe) public let kSecAttrAccessControl = "accc" as CFString, kSecAttrAccessGroup = "agrp" as CFString, kSecAttrAccessGroupToken = "com.apple.token" as CFString, kSecAttrAccessible = "pdmn" as CFString
nonisolated(unsafe) public let kSecAttrAccessibleAfterFirstUnlock = "ck" as CFString, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly = "cku" as CFString, kSecAttrAccessibleAlways = "dk" as CFString
nonisolated(unsafe) public let kSecAttrAccessibleAlwaysThisDeviceOnly = "dku" as CFString, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly = "akpu" as CFString, kSecAttrAccessibleWhenUnlocked = "ak" as CFString
nonisolated(unsafe) public let kSecAttrAccessibleWhenUnlockedThisDeviceOnly = "aku" as CFString, kSecAttrAccount = "acct" as CFString, kSecAttrApplicationTag = "atag" as CFString, kSecAttrAuthenticationType = "atyp" as CFString
nonisolated(unsafe) public let kSecAttrAuthenticationTypeDefault = "dflt" as CFString, kSecAttrAuthenticationTypeDPA = "dpaa" as CFString, kSecAttrAuthenticationTypeHTMLForm = "form" as CFString
nonisolated(unsafe) public let kSecAttrAuthenticationTypeHTTPBasic = "http" as CFString, kSecAttrAuthenticationTypeHTTPDigest = "httd" as CFString, kSecAttrAuthenticationTypeMSN = "msna" as CFString
nonisolated(unsafe) public let kSecAttrAuthenticationTypeNTLM = "ntlm" as CFString, kSecAttrAuthenticationTypeRPA = "rpaa" as CFString, kSecAttrCanDecrypt = "decr" as CFString, kSecAttrCanDerive = "drve" as CFString
nonisolated(unsafe) public let kSecAttrCanEncrypt = "encr" as CFString, kSecAttrCanSign = "sign" as CFString, kSecAttrCanUnwrap = "unwp" as CFString, kSecAttrCanVerify = "vrfy" as CFString, kSecAttrCanWrap = "wrap" as CFString
nonisolated(unsafe) public let kSecAttrCertificateEncoding = "cenc" as CFString, kSecAttrCertificateType = "ctyp" as CFString, kSecAttrComment = "icmt" as CFString, kSecAttrCreationDate = "cdat" as CFString
nonisolated(unsafe) public let kSecAttrCreator = "crtr" as CFString, kSecAttrDescription = "desc" as CFString, kSecAttrGeneric = "gena" as CFString, kSecAttrIsExtractable = "extr" as CFString, kSecAttrIsInvisible = "invi" as CFString
nonisolated(unsafe) public let kSecAttrIsNegative = "nega" as CFString, kSecAttrIsPermanent = "perm" as CFString, kSecAttrIsSensitive = "sens" as CFString, kSecAttrIssuer = "issr" as CFString, kSecAttrLabel = "labl" as CFString
nonisolated(unsafe) public let kSecAttrModificationDate = "mdat" as CFString, kSecAttrPath = "path" as CFString, kSecAttrPersistentReference = "persistref" as CFString, kSecAttrPort = "port" as CFString, kSecAttrProtocol = "ptcl" as CFString
nonisolated(unsafe) public let kSecAttrProtocolAFP = "afp " as CFString, kSecAttrProtocolAppleTalk = "atlk" as CFString, kSecAttrProtocolDAAP = "daap" as CFString, kSecAttrProtocolEPPC = "eppc" as CFString
nonisolated(unsafe) public let kSecAttrProtocolFTP = "ftp " as CFString, kSecAttrProtocolFTPAccount = "ftpa" as CFString, kSecAttrProtocolFTPProxy = "ftpx" as CFString, kSecAttrProtocolFTPS = "ftps" as CFString
nonisolated(unsafe) public let kSecAttrProtocolHTTP = "http" as CFString, kSecAttrProtocolHTTPProxy = "htpx" as CFString, kSecAttrProtocolHTTPS = "htps" as CFString, kSecAttrProtocolHTTPSProxy = "htsx" as CFString
nonisolated(unsafe) public let kSecAttrProtocolIMAP = "imap" as CFString, kSecAttrProtocolIMAPS = "imps" as CFString, kSecAttrProtocolIPP = "ipp " as CFString, kSecAttrProtocolIRC = "irc " as CFString, kSecAttrProtocolIRCS = "ircs" as CFString
nonisolated(unsafe) public let kSecAttrProtocolLDAP = "ldap" as CFString, kSecAttrProtocolLDAPS = "ldps" as CFString, kSecAttrProtocolNNTP = "nntp" as CFString, kSecAttrProtocolNNTPS = "ntps" as CFString
nonisolated(unsafe) public let kSecAttrProtocolPOP3 = "pop3" as CFString, kSecAttrProtocolPOP3S = "pops" as CFString, kSecAttrProtocolRTSP = "rtsp" as CFString, kSecAttrProtocolRTSPProxy = "rtsx" as CFString
nonisolated(unsafe) public let kSecAttrProtocolSMB = "smb " as CFString, kSecAttrProtocolSMTP = "smtp" as CFString, kSecAttrProtocolSOCKS = "sox " as CFString, kSecAttrProtocolSSH = "ssh " as CFString
nonisolated(unsafe) public let kSecAttrProtocolTelnet = "teln" as CFString, kSecAttrProtocolTelnetS = "tels" as CFString, kSecAttrPublicKeyHash = "pkhh" as CFString, kSecAttrSecurityDomain = "sdmn" as CFString
nonisolated(unsafe) public let kSecAttrSerialNumber = "slnr" as CFString, kSecAttrServer = "srvr" as CFString, kSecAttrService = "svce" as CFString, kSecAttrSubject = "subj" as CFString, kSecAttrSubjectKeyID = "skid" as CFString
nonisolated(unsafe) public let kSecAttrSynchronizable = "sync" as CFString, kSecAttrSynchronizableAny = "syna" as CFString, kSecAttrSyncViewHint = "vwht" as CFString, kSecAttrTokenID = "tkid" as CFString
nonisolated(unsafe) public let kSecAttrTokenIDSecureEnclave = "com.apple.setoken" as CFString, kSecAttrType = "type" as CFString, kSecClass = "class" as CFString, kSecClassCertificate = "cert" as CFString
nonisolated(unsafe) public let kSecClassGenericPassword = "genp" as CFString, kSecClassIdentity = "idnt" as CFString, kSecClassInternetPassword = "inet" as CFString, kSecClassKey = "keys" as CFString
nonisolated(unsafe) public let kSecMatchCaseInsensitive = "m_CaseInsensitive" as CFString, kSecMatchEmailAddressIfPresent = "m_EmailAddressIfPresent" as CFString, kSecMatchHostOrSubdomainOfHost = "m_HostOrSubdomainOfHost" as CFString
nonisolated(unsafe) public let kSecMatchIssuers = "m_Issuers" as CFString, kSecMatchItemList = "m_ItemList" as CFString, kSecMatchLimit = "m_Limit" as CFString, kSecMatchLimitAll = "m_LimitAll" as CFString
nonisolated(unsafe) public let kSecMatchLimitOne = "m_LimitOne" as CFString, kSecMatchPolicy = "m_Policy" as CFString, kSecMatchSearchList = "m_SearchList" as CFString, kSecMatchSubjectContains = "m_SubjectContains" as CFString
nonisolated(unsafe) public let kSecMatchTrustedOnly = "m_TrustedOnly" as CFString, kSecMatchValidOnDate = "m_ValidOnDate" as CFString, kSecReturnAttributes = "r_Attributes" as CFString, kSecReturnData = "r_Data" as CFString
nonisolated(unsafe) public let kSecReturnPersistentRef = "r_PersistentRef" as CFString, kSecReturnRef = "r_Ref" as CFString, kSecUseAuthenticationContext = "u_AuthCtx" as CFString, kSecUseAuthenticationUI = "u_AuthUI" as CFString
nonisolated(unsafe) public let kSecUseAuthenticationUIAllow = "u_AuthUIA" as CFString, kSecUseAuthenticationUIFail = "u_AuthUIF" as CFString, kSecUseAuthenticationUISkip = "u_AuthUIS" as CFString
nonisolated(unsafe) public let kSecUseDataProtectionKeychain = "nleg" as CFString, kSecUseItemList = "u_ItemList" as CFString, kSecUseNoAuthenticationUI = "u_NoAuthUI" as CFString, kSecUseOperationPrompt = "u_OpPrompt" as CFString
nonisolated(unsafe) public let kSecValueData = "v_Data" as CFString, kSecValuePersistentRef = "v_PersistentRef" as CFString, kSecValueRef = "v_Ref" as CFString
nonisolated(unsafe) public let kSecPrivateKeyAttrs = "private" as CFString, kSecPublicKeyAttrs = "public" as CFString

public let errSecUnimplemented: OSStatus = -4, errSecDiskFull: OSStatus = -34, errSecIO: OSStatus = -36, errSecOpWr: OSStatus = -49, errSecWrPerm: OSStatus = -61, errSecAllocate: OSStatus = -108, errSecUserCanceled: OSStatus = -128, errSecBadReq: OSStatus = -909, errSecInternalComponent: OSStatus = -2070, errSecCoreFoundationUnknown: OSStatus = -4960
public let errSecMissingEntitlement: OSStatus = -34018, errSecRestrictedAPI: OSStatus = -34020, errSecNotAvailable: OSStatus = -25291, errSecReadOnly: OSStatus = -25292, errSecAuthFailed: OSStatus = -25293, errSecDuplicateItem: OSStatus = -25299, errSecItemNotFound: OSStatus = -25300, errSecBufferTooSmall: OSStatus = -25301, errSecDataTooLarge: OSStatus = -25302
public let errSecNoSuchAttr: OSStatus = -25303, errSecInvalidItemRef: OSStatus = -25304, errSecInvalidSearchRef: OSStatus = -25305, errSecNoSuchClass: OSStatus = -25306, errSecInteractionNotAllowed: OSStatus = -25308, errSecReadOnlyAttr: OSStatus = -25309, errSecWrongSecVersion: OSStatus = -25310, errSecKeySizeNotAllowed: OSStatus = -25311
public let errSecInteractionRequired: OSStatus = -25315, errSecDataNotAvailable: OSStatus = -25316, errSecDataNotModifiable: OSStatus = -25317, errSecNoAccessForItem: OSStatus = -25243, errSecUnsupportedFormat: OSStatus = -25256, errSecUnknownFormat: OSStatus = -25257, errSecKeyIsSensitive: OSStatus = -25258, errSecPassphraseRequired: OSStatus = -25260, errSecPkcs12VerifyFailure: OSStatus = -25264

// MARK: Passwords of a website

public let kSecSharedPassword = "spwd" as CFString
/// Who may have them is said by the site, which Apple's servers ask.
public func SecAddSharedWebCredential(_ fqdn: CFString, _ account: CFString, _ password: CFString?, _ done: @escaping (CFError?) -> Void) { unready("SecAddSharedWebCredential") }
public func SecRequestSharedWebCredential(_ fqdn: CFString?, _ account: CFString?, _ done: @escaping (CFArray?, CFError?) -> Void) { unready("SecRequestSharedWebCredential") }
/// Four groups of three letters or digits
public func SecCreateSharedWebCredentialPassword() -> CFString? {
    let all = Array("abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    return (0..<4).map { _ in String((0..<3).map { _ in all.randomElement()! }) }.joined(separator: "-") as CFString
}
