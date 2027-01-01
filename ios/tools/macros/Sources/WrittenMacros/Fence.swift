import Foundation

/// What a macro may not do, for which there is an error, or its end.
enum Fence {
    static func tries(_ what: String) -> (String?, String?) {
        func said(_ done: Int32) -> (String?, String?) { (done < 0 ? "\"refused\"" : "\"did it\"", nil) }
        // A place that the one who asks can look at afterwards
        if what.hasPrefix("to write ") { return said(open(String(what.dropFirst(9)), O_WRONLY | O_CREAT, 0o644)) }
        switch what {
        case "a file": return said(open("/etc/hostname", O_RDONLY))
        case "to write": return said(open("blinkrun-macro-wrote", O_WRONLY | O_CREAT, 0o644))
        case "a folder": return ((try? FileManager.default.contentsOfDirectory(atPath: "/")) == nil ? "\"refused\"" : "\"did it\"", nil)
        case "the network": return said(socket(AF_INET, SOCK_STREAM, 0))
        case "a process": return said(kill(getppid(), 0))
        case "the environment": return (ProcessInfo.processInfo.environment.isEmpty ? "\"refused\"" : "\"did it\"", nil)
        case "to say what is wrong": return (nil, "that isn't how it is used")
        case "memory":
            var all: [[UInt8]] = []
            for _ in 0..<4096 { all.append([UInt8](repeating: 1, count: 1 << 20)) }
            return ("\"took \(all.count) MB\"", nil)
        case "time":
            var n: UInt64 = 1
            while n != 0 { n = n &* 3 | 1 }
            return ("\"\(n)\"", nil)
        case "to end": fatalError("it had enough")
        default: return (nil, nil)
        }
    }
}
