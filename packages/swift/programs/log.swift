import Foundation

// What goes to the log, without when and who
func logged(_ body: () -> Void) {
    let path = NSTemporaryDirectory() + "log-\(getpid())"
    let old = dup(2), file = open(path, O_RDWR | O_CREAT | O_TRUNC, 0o600)
    dup2(file, 2)
    body()
    dup2(old, 2)
    close(old); close(file)
    let text = try! String(contentsOfFile: path, encoding: .utf8)
    unlink(path)
    let head = #"(?m)^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d\.\d{3} "# + ProcessInfo.processInfo.processName + "\\[\(getpid()):\\d+\\] "
    print(text.replacingOccurrences(of: head, with: "LOG ", options: .regularExpression).debugDescription)
}
logged { NSLog("plain") }
logged { NSLog("%d %@ %.2f %%", 1, "x", 2.5) }
logged { NSLog("ends\n") }
logged { NSLog("two\nlines") }
logged { NSLog("") }
logged { NSLog("\n") }
logged { NSLog("é %@ %@", NSNumber(value: 3), ["a", "b"] as NSArray) }
func say(_ format: String, _ args: any CVarArg...) {
    logged { withVaList(args) { NSLogv(format, $0) } }
    print(withVaList(args) { NSString(format: format, arguments: $0) })
}
say("none")
say("%d %@ %.3f %s", 7, "text", 1.5, 0)
say("%ld|%x|%5d|%-5d|%05.1f", 1 << 40, 255, 3, 4, 2.25)
say("%2$@ %1$@", "first", "second")
say("%@ %@", Date(timeIntervalSince1970: 0) as NSDate, URL(string: "http://a.b")! as NSURL)
say("%@", NSNull())
say("%*d", 6, 42)
let list = getVaList(["kept", 5])
print(NSString(format: "%@ %d", arguments: list))
print(NSString(format: "%.2f", locale: Locale(identifier: "pt_BR"), arguments: getVaList([1234.5])))
