// What is asked, in a line
import Foundation

func question() async throws -> [String] {
    var lines: [String] = []
    for text in ["a", "ä", "a\u{308}"] { lines.append("\(text) \(text.unicodeScalars.count)") }
    return lines
}
