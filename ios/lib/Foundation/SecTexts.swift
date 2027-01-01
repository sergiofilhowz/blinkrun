// What Security says of its errors: those that an app meets

private let said = """
    0|No error.
    -4|Function or operation not implemented.
    -34|The disk is full.
    -36|I/O error.
    -49|File already open with write permission.
    -50|One or more parameters passed to a function were not valid.
    -61|Write permissions error.
    -108|Failed to allocate memory.
    -128|User canceled the operation.
    -909|Bad parameter or invalid state for operation.
    -2070|errSecInternalComponent
    -4960|errSecCoreFoundationUnknown
    -25240|The specified access control list is not in standard (simple) form.
    -25241|The specified policy cannot be found.
    -25242|The specified trust setting is invalid.
    -25243|The specified item has no access control.
    -25244|Invalid attempt to change the owner of this item.
    -25245|No trust results are available.
    -25256|Import/Export format unsupported.
    -25257|Unknown format in import.
    -25258|Key material must be wrapped for export.
    -25259|An attempt was made to import multiple private keys.
    -25260|Passphrase is required for import/export.
    -25261|The password reference was invalid.
    -25262|The Trust Settings Record was corrupted.
    -25263|No Trust Settings were found.
    -25264|MAC verification failed during PKCS12 import (wrong password?)
    -25291|No keychain is available. You may need to restart your computer.
    -25292|This keychain cannot be modified.
    -25293|The user name or passphrase you entered is not correct.
    -25294|The specified keychain could not be found.
    -25295|The specified keychain is not a valid keychain file.
    -25296|A keychain with the same name already exists.
    -25297|The specified callback function is already installed.
    -25298|The specified callback function is not valid.
    -25299|The specified item already exists in the keychain.
    -25300|The specified item could not be found in the keychain.
    -25301|There is not enough memory available to use the specified item.
    -25302|This item contains information which is too large or in a format that cannot be displayed.
    -25303|The specified attribute does not exist.
    -25304|The specified item is no longer valid. It may have been deleted from the keychain.
    -25305|Unable to search the current keychain.
    -25306|The specified item does not appear to be a valid keychain item.
    -25307|A default keychain could not be found.
    -25308|User interaction is not allowed.
    -25309|The specified attribute could not be modified.
    -25310|This keychain was created by a different version of the system software and cannot be opened.
    -25311|This item specifies a key size which is too large or too small.
    -25312|A required component (data storage module) could not be loaded. You may need to restart your computer.
    -25313|A required component (certificate module) could not be loaded. You may need to restart your computer.
    -25314|A required component (policy module) could not be loaded. You may need to restart your computer.
    -25315|User interaction is required, but is currently not allowed.
    -25316|The contents of this item cannot be retrieved.
    -25317|The contents of this item cannot be modified.
    -25318|One or more certificates required to validate this certificate cannot be found.
    -25319|The specified preferences domain is not valid.
    -25320|In dark wake, no UI possible
    -26267|A certificate was not signed by its proposed parent.
    -26275|Unable to decode the provided data.
    -34018|A required entitlement is not present.
    -34020|Client is restricted and is not permitted to perform this operation.
    -67585|The required service is not available.
    -67594|A conversion error has occurred.
    -67602|A host name mismatch has occurred.
    -67603|There is an unknown critical extension flag.
    -67604|No basic constraints were found.
    -67605|No basic CA constraints were found.
    -67606|The authority key ID is not valid.
    -67609|The extended key usage is not valid.
    -67610|The ID linkage is not valid.
    -67612|The root or anchor certificate is not valid.
    -67613|The CRL has expired.
    -67634|An end-of-data was detected.
    -67635|An incomplete certificate revocation check occurred.
    -67671|An internal error has occurred.
    -67672|A memory error has occurred.
    -67674|A Module Directory Service error has occurred.
    -67676|Self-check has failed.
    -67688|An invalid signature was encountered.
    -67690|An invalid certificate reference was encountered.
    -67701|An invalid record was encountered.
    -67712|An invalid key was encountered.
    -67725|An output length error was encountered.
    -67735|The key size is not supported.
    -67746|An invalid context was encountered.
    -67762|A key length attribute was not valid.
    -67778|An effective bits attribute was not valid.
    -67779|An effective bits attribute was missing.
    -67808|A cryptographic verification failure has occurred.
    -67809|The query size is unknown.
    -67810|A block size mismatch occurred.
    -67815|An invalid digest algorithm was detected.
    -67816|An invalid CRL group was detected.
    -67817|The certificate cannot operate.
    -67818|An expired certificate was detected.
    -67819|The certificate is not yet valid.
    -67820|The certificate was revoked.
    -67825|A verify action has failed.
    -67826|The certificate authority was not valid.
    -67842|Multiple values are not supported.
    -67843|The certificate was not trusted.
    -67848|The address type is not supported.
    -67849|The service is not supported.
    -67871|A missing value was detected.
    -67872|The query limits are not supported.
    -67901|The validity period in the certificate exceeds the maximum allowed.
    """
/// Security has words for these too, and we haven't.
private let others: [ClosedRange<OSStatus>] = [-67904 ... -67585, -67072 ... -66985, -9890 ... -9800]

public func SecCopyErrorMessageString(_ status: OSStatus, _ reserved: UnsafeMutableRawPointer?) -> CFString? {
    let start = "\(status)|"
    for l in said.split(separator: "\n") where l.hasPrefix(start) { return String(l.dropFirst(start.count)) as CFString }
    if status != -67038, others.contains(where: { $0.contains(status) }) { unready("SecCopyErrorMessageString of \(status)") }
    return "OSStatus \(status)" as CFString
}
