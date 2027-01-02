// Telephone numbers of which a part is in brackets
import Foundation
func phonesInBrackets() {
    let d = try! NSDataDetector(types: NSTextCheckingResult.CheckingType.phoneNumber.rawValue)
    for s in ["Call me (888)555-5512", "(888) 555-5512", "(888)5555512", "+1 (888)555-5512", "1 (888) 555-5512", "1(888)555-5512", "x(888)555-5512", "(888)-555-5512", "(888).555.5512", "((888)555-5512)", "888(555)5512", "(888 555-5512", "888) 555-5512", "(888)  555-5512"] {
        let n = s as NSString
        print(s, d.matches(in: s, range: NSRange(location: 0, length: n.length)).map { "\(n.substring(with: $0.range))|\($0.phoneNumber ?? "-")" })
    }
}
phonesInBrackets()
