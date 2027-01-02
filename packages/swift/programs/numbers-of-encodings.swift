import Foundation
func codePages() {
    let dos = CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.dosLatinUS.rawValue))
    print(dos, String(data: Data([0x80, 0xE1, 65, 0xB0]), encoding: String.Encoding(rawValue: dos)) as Any, "é½".data(using: String.Encoding(rawValue: dos)).map { Array($0) } as Any)
    print([0x600, 0x08000100, 0x201, 0x500, 0xA01, 0x920, 0x631, 0x632, 0x100, 0x10000100, 0x940, 0x202, 0, 0x820, 0x502].map { CFStringConvertEncodingToNSStringEncoding($0) })
    print([1, 4, 5, 12, 8, 3, 10, 30, 0x80000632, 0x90000100, 2, 9, 21].map { CFStringConvertNSStringEncodingToEncoding($0) })
    print(kCFAbsoluteTimeIntervalSince1970, kCFAbsoluteTimeIntervalSince1904, String(cString: FileManager.default.fileSystemRepresentation(withPath: "/a/é")).count)
}
codePages()
