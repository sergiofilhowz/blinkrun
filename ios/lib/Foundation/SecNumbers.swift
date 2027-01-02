// Security's numbers that nothing here gives: why something in a keychain, a module or a signature didn't work, by Apple's names, and the
// suites of TLS as its registry numbers them. What each number says in words is in SecTexts.swift.

public let errSecInternalError: OSStatus = -67671, errSecNoSuchKeychain: OSStatus = -25294, errSecInvalidKeychain: OSStatus = -25295, errSecDuplicateKeychain: OSStatus = -25296, errSecDuplicateCallback: OSStatus = -25297
public let errSecInvalidCallback: OSStatus = -25298, errSecNoDefaultKeychain: OSStatus = -25307, errSecNoStorageModule: OSStatus = -25312, errSecNoCertificateModule: OSStatus = -25313, errSecNoPolicyModule: OSStatus = -25314
public let errSecInvalidPrefsDomain: OSStatus = -25319, errSecInDarkWake: OSStatus = -25320, errSecUnknownCriticalExtensionFlag: OSStatus = -67603, errSecCertificateCannotOperate: OSStatus = -67817
public let errSecCertificateNotValidYet: OSStatus = -67819, errSecCertificateRevoked: OSStatus = -67820, errSecCertificateSuspended: OSStatus = -67821, errSecInvalidCertAuthority: OSStatus = -67826
public let errSecInvalidCertificateGroup: OSStatus = -67691, errSecInvalidCertificateRef: OSStatus = -67690, errSecCertificateNameNotAllowed: OSStatus = -67900, errSecCertificatePolicyNotAllowed: OSStatus = -67899
public let errSecACLAddFailed: OSStatus = -67698, errSecACLChangeFailed: OSStatus = -67699, errSecACLDeleteFailed: OSStatus = -67696, errSecACLNotSimple: OSStatus = -25240, errSecACLReplaceFailed: OSStatus = -67697
public let errSecAppleAddAppACLSubject: OSStatus = -67589, errSecInvalidBaseACLs: OSStatus = -67851, errSecInvalidACL: OSStatus = -67702, errSecCRLExpired: OSStatus = -67613, errSecCRLNotValidYet: OSStatus = -67614
public let errSecCRLNotFound: OSStatus = -67615, errSecCRLServerDown: OSStatus = -67616, errSecCRLBadURI: OSStatus = -67617, errSecCRLNotTrusted: OSStatus = -67620, errSecUnknownCertExtension: OSStatus = -67618
public let errSecUnknownCRLExtension: OSStatus = -67619, errSecCRLPolicyFailed: OSStatus = -67621, errSecCRLAlreadySigned: OSStatus = -67684, errSecIDPFailure: OSStatus = -67622, errSecInvalidCRLEncoding: OSStatus = -67828
public let errSecInvalidCRLType: OSStatus = -67829, errSecInvalidCRL: OSStatus = -67830, errSecInvalidCRLGroup: OSStatus = -67816, errSecInvalidCRLIndex: OSStatus = -67858, errSecSMIMEEmailAddressesNotFound: OSStatus = -67623
public let errSecSMIMEBadExtendedKeyUsage: OSStatus = -67624, errSecSMIMEBadKeyUsage: OSStatus = -67625, errSecSMIMEKeyUsageNotCritical: OSStatus = -67626, errSecSMIMENoEmailAddress: OSStatus = -67627
public let errSecSMIMESubjAltNameNotCritical: OSStatus = -67628, errSecSSLBadExtendedKeyUsage: OSStatus = -67629, errSecOCSPBadResponse: OSStatus = -67630, errSecOCSPBadRequest: OSStatus = -67631, errSecOCSPUnavailable: OSStatus = -67632
public let errSecOCSPStatusUnrecognized: OSStatus = -67633, errSecEndOfData: OSStatus = -67634, errSecIncompleteCertRevocationCheck: OSStatus = -67635, errSecNetworkFailure: OSStatus = -67636, errSecOCSPNotTrustedToAnchor: OSStatus = -67637
public let errSecRecordModified: OSStatus = -67638, errSecOCSPSignatureError: OSStatus = -67639, errSecOCSPNoSigner: OSStatus = -67640, errSecOCSPResponderMalformedReq: OSStatus = -67641, errSecOCSPResponderInternalError: OSStatus = -67642
public let errSecOCSPResponderTryLater: OSStatus = -67643, errSecOCSPResponderSignatureRequired: OSStatus = -67644, errSecOCSPResponderUnauthorized: OSStatus = -67645, errSecOCSPResponseNonceMismatch: OSStatus = -67646
public let errSecCodeSigningBadCertChainLength: OSStatus = -67647, errSecCodeSigningNoBasicConstraints: OSStatus = -67648, errSecCodeSigningBadPathLengthConstraint: OSStatus = -67649, errSecCodeSigningNoExtendedKeyUsage: OSStatus = -67650
public let errSecCodeSigningDevelopment: OSStatus = -67651, errSecResourceSignBadCertChainLength: OSStatus = -67652, errSecResourceSignBadExtKeyUsage: OSStatus = -67653, errSecTrustSettingDeny: OSStatus = -67654
public let errSecInvalidSubjectName: OSStatus = -67655, errSecUnknownQualifiedCertStatement: OSStatus = -67656, errSecMobileMeRequestQueued: OSStatus = -67657, errSecMobileMeRequestRedirected: OSStatus = -67658
public let errSecMobileMeServerError: OSStatus = -67659, errSecMobileMeServerNotAvailable: OSStatus = -67660, errSecMobileMeServerAlreadyExists: OSStatus = -67661, errSecMobileMeServerServiceErr: OSStatus = -67662
public let errSecMobileMeRequestAlreadyPending: OSStatus = -67663, errSecMobileMeNoRequestPending: OSStatus = -67664, errSecMobileMeCSRVerifyFailure: OSStatus = -67665, errSecMobileMeFailedConsistencyCheck: OSStatus = -67666
public let errSecKeyUsageIncorrect: OSStatus = -67731, errSecKeyBlobTypeIncorrect: OSStatus = -67732, errSecKeyHeaderInconsistent: OSStatus = -67733, errSecUnsupportedKeyFormat: OSStatus = -67734, errSecUnsupportedKeySize: OSStatus = -67735
public let errSecInvalidKeyUsageMask: OSStatus = -67736, errSecUnsupportedKeyUsageMask: OSStatus = -67737, errSecInvalidKeyAttributeMask: OSStatus = -67738, errSecUnsupportedKeyAttributeMask: OSStatus = -67739
public let errSecInvalidKeyLabel: OSStatus = -67740, errSecUnsupportedKeyLabel: OSStatus = -67741, errSecInvalidKeyFormat: OSStatus = -67742, errSecInvalidKeyBlob: OSStatus = -67599, errSecInvalidKeyHierarchy: OSStatus = -67713
public let errSecInvalidKeyRef: OSStatus = -67712, errSecInvalidKeyUsageForPolicy: OSStatus = -67608, errSecInvalidAttributeKey: OSStatus = -67748, errSecInvalidAttributeInitVector: OSStatus = -67750
public let errSecInvalidAttributeSalt: OSStatus = -67752, errSecInvalidAttributePadding: OSStatus = -67754, errSecInvalidAttributeRandom: OSStatus = -67756, errSecInvalidAttributeSeed: OSStatus = -67758
public let errSecInvalidAttributePassphrase: OSStatus = -67760, errSecInvalidAttributeKeyLength: OSStatus = -67762, errSecInvalidAttributeBlockSize: OSStatus = -67764, errSecInvalidAttributeOutputSize: OSStatus = -67766
public let errSecInvalidAttributeRounds: OSStatus = -67768, errSecInvalidAlgorithmParms: OSStatus = -67770, errSecInvalidAttributeLabel: OSStatus = -67772, errSecInvalidAttributeKeyType: OSStatus = -67774
public let errSecInvalidAttributeMode: OSStatus = -67776, errSecInvalidAttributeEffectiveBits: OSStatus = -67778, errSecInvalidAttributeStartDate: OSStatus = -67780, errSecInvalidAttributeEndDate: OSStatus = -67782
public let errSecInvalidAttributeVersion: OSStatus = -67784, errSecInvalidAttributePrime: OSStatus = -67786, errSecInvalidAttributeBase: OSStatus = -67788, errSecInvalidAttributeSubprime: OSStatus = -67790
public let errSecInvalidAttributeIterationCount: OSStatus = -67792, errSecInvalidAttributeDLDBHandle: OSStatus = -67794, errSecInvalidAttributeAccessCredentials: OSStatus = -67796, errSecInvalidAttributePublicKeyFormat: OSStatus = -67798
public let errSecInvalidAttributePrivateKeyFormat: OSStatus = -67800, errSecInvalidAttributeSymmetricKeyFormat: OSStatus = -67802, errSecInvalidAttributeWrappedKeyFormat: OSStatus = -67804, errSecMissingAttributeKey: OSStatus = -67749
public let errSecMissingAttributeInitVector: OSStatus = -67751, errSecMissingAttributeSalt: OSStatus = -67753, errSecMissingAttributePadding: OSStatus = -67755, errSecMissingAttributeRandom: OSStatus = -67757
public let errSecMissingAttributeSeed: OSStatus = -67759, errSecMissingAttributePassphrase: OSStatus = -67761, errSecMissingAttributeKeyLength: OSStatus = -67763, errSecMissingAttributeBlockSize: OSStatus = -67765
public let errSecMissingAttributeOutputSize: OSStatus = -67767, errSecMissingAttributeRounds: OSStatus = -67769, errSecMissingAlgorithmParms: OSStatus = -67771, errSecMissingAttributeLabel: OSStatus = -67773
public let errSecMissingAttributeKeyType: OSStatus = -67775, errSecMissingAttributeMode: OSStatus = -67777, errSecMissingAttributeEffectiveBits: OSStatus = -67779, errSecMissingAttributeStartDate: OSStatus = -67781
public let errSecMissingAttributeEndDate: OSStatus = -67783, errSecMissingAttributeVersion: OSStatus = -67785, errSecMissingAttributePrime: OSStatus = -67787, errSecMissingAttributeBase: OSStatus = -67789
public let errSecMissingAttributeSubprime: OSStatus = -67791, errSecMissingAttributeIterationCount: OSStatus = -67793, errSecMissingAttributeDLDBHandle: OSStatus = -67795, errSecMissingAttributeAccessCredentials: OSStatus = -67797
public let errSecMissingAttributePublicKeyFormat: OSStatus = -67799, errSecMissingAttributePrivateKeyFormat: OSStatus = -67801, errSecMissingAttributeSymmetricKeyFormat: OSStatus = -67803
public let errSecMissingAttributeWrappedKeyFormat: OSStatus = -67805, errSecTimestampMissing: OSStatus = -67882, errSecTimestampInvalid: OSStatus = -67883, errSecTimestampNotTrusted: OSStatus = -67884
public let errSecTimestampServiceNotAvailable: OSStatus = -67885, errSecTimestampBadAlg: OSStatus = -67886, errSecTimestampBadRequest: OSStatus = -67887, errSecTimestampBadDataFormat: OSStatus = -67888
public let errSecTimestampTimeNotAvailable: OSStatus = -67889, errSecTimestampUnacceptedPolicy: OSStatus = -67890, errSecTimestampUnacceptedExtension: OSStatus = -67891, errSecTimestampAddInfoNotAvailable: OSStatus = -67892
public let errSecTimestampSystemFailure: OSStatus = -67893, errSecSigningTimeMissing: OSStatus = -67894, errSecTimestampRejection: OSStatus = -67895, errSecTimestampWaiting: OSStatus = -67896
public let errSecTimestampRevocationWarning: OSStatus = -67897, errSecTimestampRevocationNotification: OSStatus = -67898, errSecInvalidAction: OSStatus = -67823, errSecInvalidAddinFunctionTable: OSStatus = -67716
public let errSecInvalidAlgorithm: OSStatus = -67747, errSecInvalidAuthority: OSStatus = -67824, errSecInvalidAuthorityKeyID: OSStatus = -67606, errSecInvalidBundleInfo: OSStatus = -67857, errSecInvalidContext: OSStatus = -67746
public let errSecInvalidDBList: OSStatus = -67681, errSecInvalidDBLocation: OSStatus = -67875, errSecInvalidData: OSStatus = -67673, errSecInvalidDatabaseBlob: OSStatus = -67598, errSecInvalidDigestAlgorithm: OSStatus = -67815
public let errSecInvalidEncoding: OSStatus = -67853, errSecInvalidFormType: OSStatus = -67831, errSecInvalidGUID: OSStatus = -67679, errSecInvalidHandle: OSStatus = -67680, errSecInvalidHandleUsage: OSStatus = -67668
public let errSecInvalidID: OSStatus = -67832, errSecInvalidIDLinkage: OSStatus = -67610, errSecInvalidIdentifier: OSStatus = -67833, errSecInvalidIndex: OSStatus = -67834, errSecInvalidIndexInfo: OSStatus = -67877
public let errSecInvalidInputVector: OSStatus = -67744, errSecInvalidLoginName: OSStatus = -67813, errSecInvalidModifyMode: OSStatus = -67879, errSecInvalidName: OSStatus = -67689, errSecInvalidNetworkAddress: OSStatus = -67683
public let errSecInvalidNewOwner: OSStatus = -67878, errSecInvalidNumberOfFields: OSStatus = -67685, errSecInvalidOutputVector: OSStatus = -67745, errSecInvalidOwnerEdit: OSStatus = -25244, errSecInvalidPVC: OSStatus = -67708
public let errSecInvalidParsingModule: OSStatus = -67868, errSecInvalidPassthroughID: OSStatus = -67682, errSecInvalidPasswordRef: OSStatus = -25261, errSecInvalidPointer: OSStatus = -67675, errSecInvalidPolicyIdentifiers: OSStatus = -67835
public let errSecInvalidQuery: OSStatus = -67693, errSecInvalidReason: OSStatus = -67837, errSecInvalidRecord: OSStatus = -67701, errSecInvalidRequestInputs: OSStatus = -67838, errSecInvalidRequestor: OSStatus = -67855
public let errSecInvalidResponseVector: OSStatus = -67839, errSecInvalidRoot: OSStatus = -67612, errSecInvalidSampleValue: OSStatus = -67703, errSecInvalidScope: OSStatus = -67706, errSecInvalidServiceMask: OSStatus = -67717
public let errSecInvalidSignature: OSStatus = -67688, errSecInvalidStopOnPolicy: OSStatus = -67840, errSecInvalidSubServiceID: OSStatus = -67719, errSecInvalidSubjectKeyID: OSStatus = -67607, errSecInvalidTimeString: OSStatus = -67836
public let errSecInvalidTrustSetting: OSStatus = -25242, errSecInvalidTrustSettings: OSStatus = -25262, errSecInvalidTuple: OSStatus = -67841, errSecInvalidTupleGroup: OSStatus = -67850, errSecInvalidValidityPeriod: OSStatus = -67854
public let errSecInvalidValue: OSStatus = -67694, errSecUnsupportedAddressType: OSStatus = -67848, errSecUnsupportedFieldFormat: OSStatus = -67860, errSecUnsupportedIndexInfo: OSStatus = -67861, errSecUnsupportedLocality: OSStatus = -67862
public let errSecUnsupportedNumAttributes: OSStatus = -67863, errSecUnsupportedNumIndexes: OSStatus = -67864, errSecUnsupportedNumRecordTypes: OSStatus = -67865, errSecUnsupportedNumSelectionPreds: OSStatus = -67873
public let errSecUnsupportedOperator: OSStatus = -67874, errSecUnsupportedQueryLimits: OSStatus = -67872, errSecUnsupportedService: OSStatus = -67849, errSecUnsupportedVectorOfBuffers: OSStatus = -67743
public let errSecAppleInvalidKeyEndDate: OSStatus = -67593, errSecAppleInvalidKeyStartDate: OSStatus = -67592, errSecApplePublicKeyIncomplete: OSStatus = -67590, errSecAppleSSLv2Rollback: OSStatus = -67595
public let errSecAppleSignatureMismatch: OSStatus = -67591, errSecEMMLoadFailed: OSStatus = -67709, errSecEMMUnloadFailed: OSStatus = -67710, errSecModuleManagerInitializeFailed: OSStatus = -67721
public let errSecModuleManagerNotFound: OSStatus = -67722, errSecModuleManifestVerifyFailed: OSStatus = -67678, errSecModuleNotLoaded: OSStatus = -67718, errSecAddinLoadFailed: OSStatus = -67711, errSecAddinUnloadFailed: OSStatus = -67714
public let errSecAlgorithmMismatch: OSStatus = -67730, errSecAlreadyLoggedIn: OSStatus = -67814, errSecAttachHandleBusy: OSStatus = -67728, errSecAttributeNotInContext: OSStatus = -67720, errSecBlockSizeMismatch: OSStatus = -67810
public let errSecCallbackFailed: OSStatus = -67695, errSecConversionError: OSStatus = -67594, errSecDatabaseLocked: OSStatus = -67869, errSecDatastoreIsOpen: OSStatus = -67870, errSecDeviceError: OSStatus = -67727
public let errSecDeviceFailed: OSStatus = -67588, errSecDeviceReset: OSStatus = -67587, errSecDeviceVerifyFailed: OSStatus = -67812, errSecEventNotificationCallbackNotFound: OSStatus = -67723
public let errSecExtendedKeyUsageNotCritical: OSStatus = -67881, errSecFieldSpecifiedMultiple: OSStatus = -67866, errSecFileTooBig: OSStatus = -67597, errSecFunctionFailed: OSStatus = -67677, errSecFunctionIntegrityFail: OSStatus = -67670
public let errSecIncompatibleDatabaseBlob: OSStatus = -67600, errSecIncompatibleFieldFormat: OSStatus = -67867, errSecIncompatibleKeyBlob: OSStatus = -67601, errSecIncompatibleVersion: OSStatus = -67704
public let errSecInputLengthError: OSStatus = -67724, errSecInsufficientClientID: OSStatus = -67586, errSecInsufficientCredentials: OSStatus = -67822, errSecInvalidAccessCredentials: OSStatus = -67700
public let errSecInvalidAccessRequest: OSStatus = -67876, errSecLibraryReferenceNotFound: OSStatus = -67715, errSecMDSError: OSStatus = -67674, errSecMemoryError: OSStatus = -67672, errSecMissingRequiredExtension: OSStatus = -67880
public let errSecMissingValue: OSStatus = -67871, errSecMultiplePrivKeys: OSStatus = -25259, errSecMultipleValuesUnsupported: OSStatus = -67842, errSecNoBasicConstraints: OSStatus = -67604, errSecNoBasicConstraintsCA: OSStatus = -67605
public let errSecNoDefaultAuthority: OSStatus = -67844, errSecNoFieldValues: OSStatus = -67859, errSecNoTrustSettings: OSStatus = -25263, errSecNotInitialized: OSStatus = -67667, errSecNotLoggedIn: OSStatus = -67729
public let errSecNotSigner: OSStatus = -26267, errSecOutputLengthError: OSStatus = -67725, errSecPVCAlreadyConfigured: OSStatus = -67707, errSecPVCReferentNotFound: OSStatus = -67669, errSecPathLengthConstraintExceeded: OSStatus = -67611
public let errSecPolicyNotFound: OSStatus = -25241, errSecPrivilegeNotGranted: OSStatus = -67705, errSecPrivilegeNotSupported: OSStatus = -67726, errSecPublicKeyInconsistent: OSStatus = -67811, errSecQuerySizeUnknown: OSStatus = -67809
public let errSecQuotaExceeded: OSStatus = -67596, errSecRejectedForm: OSStatus = -67845, errSecRequestDescriptor: OSStatus = -67856, errSecRequestLost: OSStatus = -67846, errSecRequestRejected: OSStatus = -67847
public let errSecSelfCheckFailed: OSStatus = -67676, errSecServiceNotAvailable: OSStatus = -67585, errSecStagedOperationInProgress: OSStatus = -67806, errSecStagedOperationNotStarted: OSStatus = -67807, errSecTagNotFound: OSStatus = -67692
public let errSecTrustNotAvailable: OSStatus = -25245, errSecUnknownTag: OSStatus = -67687, errSecVerificationFailure: OSStatus = -67686, errSecVerifyActionFailed: OSStatus = -67825, errSSLEarlyDataRejected: OSStatus = -9890
public let errSecCertificateDuplicateExtension: OSStatus = -67903, errSecCertificateIsCA: OSStatus = -67902, errSecInvalidCRLAuthority: OSStatus = -67827, errSecInvalidTupleCredentials: OSStatus = -67852, errSSLATSViolation: OSStatus = -9880
public let errSSLATSMinimumVersionViolation: OSStatus = -9881, errSSLATSCiphersuiteViolation: OSStatus = -9882, errSSLATSMinimumKeySizeViolation: OSStatus = -9883, errSSLATSLeafCertificateHashAlgorithmViolation: OSStatus = -9884
public let errSSLATSCertificateHashAlgorithmViolation: OSStatus = -9885, errSSLATSCertificateTrustViolation: OSStatus = -9886, errSSLBadCert: OSStatus = -9808, errSSLBadCertificateStatusResponse: OSStatus = -9862
public let errSSLCertExpired: OSStatus = -9814, errSSLCertNotYetValid: OSStatus = -9815, errSSLCertificateRequired: OSStatus = -9863, errSSLClientCertRequested: OSStatus = -9842, errSSLHostNameMismatch: OSStatus = -9843
public let errSSLNoRootCert: OSStatus = -9813, errSSLPeerBadCert: OSStatus = -9825, errSSLPeerCertExpired: OSStatus = -9828, errSSLPeerCertRevoked: OSStatus = -9827, errSSLPeerCertUnknown: OSStatus = -9829
public let errSSLPeerUnsupportedCert: OSStatus = -9826, errSSLUnknownRootCert: OSStatus = -9812, errSSLXCertChainInvalid: OSStatus = -9807, errSSLPeerUnknownCA: OSStatus = -9831, errSSLClientHelloReceived: OSStatus = -9851
public let errSSLClosedAbort: OSStatus = -9806, errSSLClosedGraceful: OSStatus = -9805, errSSLClosedNoNotify: OSStatus = -9816, errSSLConnectionRefused: OSStatus = -9844, errSSLPeerAuthCompleted: OSStatus = -9841
public let errSSLWouldBlock: OSStatus = -9803, errSSLCrypto: OSStatus = -9809, errSSLDecryptionFail: OSStatus = -9845, errSSLPeerDecryptError: OSStatus = -9834, errSSLPeerDecryptionFail: OSStatus = -9821
public let errSSLWeakPeerEphemeralDHKey: OSStatus = -9850, errSSLBadCipherSuite: OSStatus = -9818, errSSLBadConfiguration: OSStatus = -9848, errSSLBadRecordMac: OSStatus = -9846, errSSLBufferOverflow: OSStatus = -9817
public let errSSLConfigurationFailed: OSStatus = -9854, errSSLDecodeError: OSStatus = -9859, errSSLDecompressFail: OSStatus = -9857, errSSLFatalAlert: OSStatus = -9802, errSSLHandshakeFail: OSStatus = -9858
public let errSSLIllegalParam: OSStatus = -9830, errSSLInappropriateFallback: OSStatus = -9860, errSSLInternal: OSStatus = -9810, errSSLMissingExtension: OSStatus = -9861, errSSLModuleAttach: OSStatus = -9811
public let errSSLNegotiation: OSStatus = -9801, errSSLNetworkTimeout: OSStatus = -9853, errSSLPeerAccessDenied: OSStatus = -9832, errSSLPeerBadRecordMac: OSStatus = -9820, errSSLPeerDecodeError: OSStatus = -9833
public let errSSLPeerDecompressFail: OSStatus = -9823, errSSLPeerExportRestriction: OSStatus = -9835, errSSLPeerHandshakeFail: OSStatus = -9824, errSSLPeerInsufficientSecurity: OSStatus = -9837, errSSLPeerInternalError: OSStatus = -9838
public let errSSLPeerNoRenegotiation: OSStatus = -9840, errSSLPeerProtocolVersion: OSStatus = -9836, errSSLPeerRecordOverflow: OSStatus = -9822, errSSLPeerUnexpectedMsg: OSStatus = -9819, errSSLPeerUserCancelled: OSStatus = -9839
public let errSSLProtocol: OSStatus = -9800, errSSLRecordOverflow: OSStatus = -9847, errSSLSessionNotFound: OSStatus = -9804, errSSLTransportReset: OSStatus = -9852, errSSLUnexpectedMessage: OSStatus = -9856
public let errSSLUnexpectedRecord: OSStatus = -9849, errSSLUnknownPSKIdentity: OSStatus = -9864, errSSLUnrecognizedName: OSStatus = -9865, errSSLUnsupportedExtension: OSStatus = -9855, errSecMissingQualifiedCertStatement: OSStatus = -67904

public typealias SSLCipherSuite = UInt16
public let TLS_PSK_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0x00A8, TLS_PSK_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0x00A9
public let TLS_AES_128_GCM_SHA256: SSLCipherSuite = 0x1301, TLS_AES_256_GCM_SHA384: SSLCipherSuite = 0x1302, TLS_CHACHA20_POLY1305_SHA256: SSLCipherSuite = 0x1303
public let TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0xC02B, TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0xC02C, TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0xC02F
public let TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0xC030, TLS_ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256: SSLCipherSuite = 0xCCA8, TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256: SSLCipherSuite = 0xCCA9
public let SSL_DHE_DSS_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite = 0x0011, SSL_DHE_DSS_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x0013, SSL_DHE_DSS_WITH_DES_CBC_SHA: SSLCipherSuite = 0x0012
public let SSL_DHE_RSA_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite = 0x0014, SSL_DHE_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x0016, SSL_DHE_RSA_WITH_DES_CBC_SHA: SSLCipherSuite = 0x0015
public let SSL_DH_DSS_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite = 0x000B, SSL_DH_DSS_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x000D, SSL_DH_DSS_WITH_DES_CBC_SHA: SSLCipherSuite = 0x000C
public let SSL_DH_RSA_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite = 0x000E, SSL_DH_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x0010, SSL_DH_RSA_WITH_DES_CBC_SHA: SSLCipherSuite = 0x000F
public let SSL_DH_anon_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite = 0x0019, SSL_DH_anon_EXPORT_WITH_RC4_40_MD5: SSLCipherSuite = 0x0017, SSL_DH_anon_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x001B
public let SSL_DH_anon_WITH_DES_CBC_SHA: SSLCipherSuite = 0x001A, SSL_DH_anon_WITH_RC4_128_MD5: SSLCipherSuite = 0x0018, SSL_FORTEZZA_DMS_WITH_FORTEZZA_CBC_SHA: SSLCipherSuite = 0x001D, SSL_FORTEZZA_DMS_WITH_NULL_SHA: SSLCipherSuite = 0x001C
public let SSL_NO_SUCH_CIPHERSUITE: SSLCipherSuite = 0xFFFF, SSL_NULL_WITH_NULL_NULL: SSLCipherSuite = 0x0000, SSL_RSA_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite = 0x0008, SSL_RSA_EXPORT_WITH_RC2_CBC_40_MD5: SSLCipherSuite = 0x0006
public let SSL_RSA_EXPORT_WITH_RC4_40_MD5: SSLCipherSuite = 0x0003, SSL_RSA_WITH_3DES_EDE_CBC_MD5: SSLCipherSuite = 0xFF83, SSL_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x000A, SSL_RSA_WITH_DES_CBC_MD5: SSLCipherSuite = 0xFF82
public let SSL_RSA_WITH_DES_CBC_SHA: SSLCipherSuite = 0x0009, SSL_RSA_WITH_IDEA_CBC_MD5: SSLCipherSuite = 0xFF81, SSL_RSA_WITH_IDEA_CBC_SHA: SSLCipherSuite = 0x0007, SSL_RSA_WITH_NULL_MD5: SSLCipherSuite = 0x0001
public let SSL_RSA_WITH_NULL_SHA: SSLCipherSuite = 0x0002, SSL_RSA_WITH_RC2_CBC_MD5: SSLCipherSuite = 0xFF80, SSL_RSA_WITH_RC4_128_MD5: SSLCipherSuite = 0x0004, SSL_RSA_WITH_RC4_128_SHA: SSLCipherSuite = 0x0005
public let TLS_AES_128_CCM_8_SHA256: SSLCipherSuite = 0x1305, TLS_AES_128_CCM_SHA256: SSLCipherSuite = 0x1304, TLS_DHE_DSS_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x0013, TLS_DHE_DSS_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0x0032
public let TLS_DHE_DSS_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0x0040, TLS_DHE_DSS_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0x00A2, TLS_DHE_DSS_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0x0038
public let TLS_DHE_DSS_WITH_AES_256_CBC_SHA256: SSLCipherSuite = 0x006A, TLS_DHE_DSS_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0x00A3, TLS_DHE_PSK_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x008F
public let TLS_DHE_PSK_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0x0090, TLS_DHE_PSK_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0x00B2, TLS_DHE_PSK_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0x00AA
public let TLS_DHE_PSK_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0x0091, TLS_DHE_PSK_WITH_AES_256_CBC_SHA384: SSLCipherSuite = 0x00B3, TLS_DHE_PSK_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0x00AB
public let TLS_DHE_PSK_WITH_NULL_SHA: SSLCipherSuite = 0x002D, TLS_DHE_PSK_WITH_NULL_SHA256: SSLCipherSuite = 0x00B4, TLS_DHE_PSK_WITH_NULL_SHA384: SSLCipherSuite = 0x00B5, TLS_DHE_PSK_WITH_RC4_128_SHA: SSLCipherSuite = 0x008E
public let TLS_DHE_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x0016, TLS_DHE_RSA_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0x0033, TLS_DHE_RSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0x0067
public let TLS_DHE_RSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0x009E, TLS_DHE_RSA_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0x0039, TLS_DHE_RSA_WITH_AES_256_CBC_SHA256: SSLCipherSuite = 0x006B
public let TLS_DHE_RSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0x009F, TLS_DH_DSS_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x000D, TLS_DH_DSS_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0x0030
public let TLS_DH_DSS_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0x003E, TLS_DH_DSS_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0x00A4, TLS_DH_DSS_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0x0036
public let TLS_DH_DSS_WITH_AES_256_CBC_SHA256: SSLCipherSuite = 0x0068, TLS_DH_DSS_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0x00A5, TLS_DH_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x0010
public let TLS_DH_RSA_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0x0031, TLS_DH_RSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0x003F, TLS_DH_RSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0x00A0
public let TLS_DH_RSA_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0x0037, TLS_DH_RSA_WITH_AES_256_CBC_SHA256: SSLCipherSuite = 0x0069, TLS_DH_RSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0x00A1
public let TLS_DH_anon_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x001B, TLS_DH_anon_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0x0034, TLS_DH_anon_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0x006C
public let TLS_DH_anon_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0x00A6, TLS_DH_anon_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0x003A, TLS_DH_anon_WITH_AES_256_CBC_SHA256: SSLCipherSuite = 0x006D
public let TLS_DH_anon_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0x00A7, TLS_DH_anon_WITH_RC4_128_MD5: SSLCipherSuite = 0x0018, TLS_ECDHE_ECDSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0xC008
public let TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0xC009, TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0xC023, TLS_ECDHE_ECDSA_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0xC00A
public let TLS_ECDHE_ECDSA_WITH_AES_256_CBC_SHA384: SSLCipherSuite = 0xC024, TLS_ECDHE_ECDSA_WITH_NULL_SHA: SSLCipherSuite = 0xC006, TLS_ECDHE_ECDSA_WITH_RC4_128_SHA: SSLCipherSuite = 0xC007
public let TLS_ECDHE_PSK_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0xC035, TLS_ECDHE_PSK_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0xC036, TLS_ECDHE_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0xC012
public let TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0xC013, TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0xC027, TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0xC014
public let TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA384: SSLCipherSuite = 0xC028, TLS_ECDHE_RSA_WITH_NULL_SHA: SSLCipherSuite = 0xC010, TLS_ECDHE_RSA_WITH_RC4_128_SHA: SSLCipherSuite = 0xC011
public let TLS_ECDH_ECDSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0xC003, TLS_ECDH_ECDSA_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0xC004, TLS_ECDH_ECDSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0xC025
public let TLS_ECDH_ECDSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0xC02D, TLS_ECDH_ECDSA_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0xC005, TLS_ECDH_ECDSA_WITH_AES_256_CBC_SHA384: SSLCipherSuite = 0xC026
public let TLS_ECDH_ECDSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0xC02E, TLS_ECDH_ECDSA_WITH_NULL_SHA: SSLCipherSuite = 0xC001, TLS_ECDH_ECDSA_WITH_RC4_128_SHA: SSLCipherSuite = 0xC002
public let TLS_ECDH_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0xC00D, TLS_ECDH_RSA_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0xC00E, TLS_ECDH_RSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0xC029
public let TLS_ECDH_RSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0xC031, TLS_ECDH_RSA_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0xC00F, TLS_ECDH_RSA_WITH_AES_256_CBC_SHA384: SSLCipherSuite = 0xC02A
public let TLS_ECDH_RSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0xC032, TLS_ECDH_RSA_WITH_NULL_SHA: SSLCipherSuite = 0xC00B, TLS_ECDH_RSA_WITH_RC4_128_SHA: SSLCipherSuite = 0xC00C, TLS_ECDH_anon_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0xC017
public let TLS_ECDH_anon_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0xC018, TLS_ECDH_anon_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0xC019, TLS_ECDH_anon_WITH_NULL_SHA: SSLCipherSuite = 0xC015, TLS_ECDH_anon_WITH_RC4_128_SHA: SSLCipherSuite = 0xC016
public let TLS_EMPTY_RENEGOTIATION_INFO_SCSV: SSLCipherSuite = 0x00FF, TLS_NULL_WITH_NULL_NULL: SSLCipherSuite = 0x0000, TLS_PSK_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x008B, TLS_PSK_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0x008C
public let TLS_PSK_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0x00AE, TLS_PSK_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0x008D, TLS_PSK_WITH_AES_256_CBC_SHA384: SSLCipherSuite = 0x00AF
public let TLS_PSK_WITH_CHACHA20_POLY1305_SHA256: SSLCipherSuite = 0xCCAB, TLS_PSK_WITH_NULL_SHA: SSLCipherSuite = 0x002C, TLS_PSK_WITH_NULL_SHA256: SSLCipherSuite = 0x00B0, TLS_PSK_WITH_NULL_SHA384: SSLCipherSuite = 0x00B1
public let TLS_PSK_WITH_RC4_128_SHA: SSLCipherSuite = 0x008A, TLS_RSA_PSK_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x0093, TLS_RSA_PSK_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0x0094, TLS_RSA_PSK_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0x00B6
public let TLS_RSA_PSK_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0x00AC, TLS_RSA_PSK_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0x0095, TLS_RSA_PSK_WITH_AES_256_CBC_SHA384: SSLCipherSuite = 0x00B7
public let TLS_RSA_PSK_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0x00AD, TLS_RSA_PSK_WITH_NULL_SHA: SSLCipherSuite = 0x002E, TLS_RSA_PSK_WITH_NULL_SHA256: SSLCipherSuite = 0x00B8, TLS_RSA_PSK_WITH_NULL_SHA384: SSLCipherSuite = 0x00B9
public let TLS_RSA_PSK_WITH_RC4_128_SHA: SSLCipherSuite = 0x0092, TLS_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite = 0x000A, TLS_RSA_WITH_AES_128_CBC_SHA: SSLCipherSuite = 0x002F, TLS_RSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite = 0x003C
public let TLS_RSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite = 0x009C, TLS_RSA_WITH_AES_256_CBC_SHA: SSLCipherSuite = 0x0035, TLS_RSA_WITH_AES_256_CBC_SHA256: SSLCipherSuite = 0x003D, TLS_RSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite = 0x009D
public let TLS_RSA_WITH_NULL_MD5: SSLCipherSuite = 0x0001, TLS_RSA_WITH_NULL_SHA: SSLCipherSuite = 0x0002, TLS_RSA_WITH_NULL_SHA256: SSLCipherSuite = 0x003B, TLS_RSA_WITH_RC4_128_MD5: SSLCipherSuite = 0x0004
public let TLS_RSA_WITH_RC4_128_SHA: SSLCipherSuite = 0x0005, TLS_ECDHE_PSK_WITH_CHACHA20_POLY1305_SHA256: SSLCipherSuite = 0xCCAC

// The sort of things that a trust or a certificate says
nonisolated(unsafe) public let kSecAttrPersistantReference = "persistref" as CFString, kSecPropertyTypeTitle = "title" as CFString, kSecPropertyTypeError = "error" as CFString, kSecPolicyTeamIdentifier = "SecPolicyTeamIdentifier" as CFString
nonisolated(unsafe) public let kSecPolicyAppleSMIME = "1.2.840.113635.100.1.8" as CFString, kSecPolicyAppleEAP = "1.2.840.113635.100.1.9" as CFString, kSecPolicyAppleIPsec = "1.2.840.113635.100.1.11" as CFString
nonisolated(unsafe) public let kSecPolicyAppleCodeSigning = "1.2.840.113635.100.1.16" as CFString, kSecPolicyMacAppStoreReceipt = "1.2.840.113635.100.1.19" as CFString, kSecPolicyAppleIDValidation = "1.2.840.113635.100.1.18" as CFString
nonisolated(unsafe) public let kSecPolicyAppleTimeStamping = "1.2.840.113635.100.1.20" as CFString, kSecPolicyApplePassbookSigning = "1.2.840.113635.100.1.22" as CFString, kSecPolicyApplePayIssuerEncryption = "1.2.840.113635.100.1.39" as CFString
nonisolated(unsafe) public let kSecTrustCertificateTransparency = "TrustCertificateTransparency" as CFString, kSecImportToMemoryOnly = "memory" as CFString, kSecPolicyAppleEAPClient = "1.2.840.113635.100.1.9.2" as CFString
nonisolated(unsafe) public let kSecPolicyAppleEAPServer = "1.2.840.113635.100.1.9.1" as CFString, kSecPolicyAppleIPSecClient = "1.2.840.113635.100.1.11.2" as CFString, kSecPolicyAppleIPSecServer = "1.2.840.113635.100.1.11.1" as CFString
nonisolated(unsafe) public let kSecPolicyAppleSSLClient = "1.2.840.113635.100.1.3.2" as CFString, kSecPolicyAppleSSLServer = "1.2.840.113635.100.1.3.1" as CFString, kSecTrustQCStatements = "TrustQCStatements" as CFString
nonisolated(unsafe) public let kSecTrustQWACValidation = "TrustQWACValidation" as CFString
/// Why the certificate of a site's owner doesn't stand for the one of its TLS. UNMEASURED: the numbers and the domain's word.
@available(iOS 27.2, *) @_foreign public enum SecQWACTLSBindingError: CFIndex, Sendable { case unavailable = 1, malformed, signature, certificate, expired, profile, notBound }
@available(iOS 27.3, *) nonisolated(unsafe) public let kSecQWACTLSBindingErrorDomain = "kSecQWACTLSBindingErrorDomain" as CFString
/// What the headers ask about who they are for
public var SEC_OS_IPHONE: Int32 { 1 }
public var SEC_OS_OSX: Int32 { 0 }
public var SEC_OS_OSX_INCLUDES: Bool { false }
public var SECURITY_TYPE_UNIFICATION: Int32 { 1 }
