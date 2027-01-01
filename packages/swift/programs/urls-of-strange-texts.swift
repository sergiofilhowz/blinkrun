// Texts that are no address as they stand
import Foundation
func strangeAddresses() {
    for one in ["foo\nbar", "", " ", "\n", "a b", "a\tb", "\u{0}", "a\u{0}b", "\u{7f}", "http://a.b/c\nd", "http://a\nb/c", "http://a b/c", "http://a.b:x/", "http://a.b:80 /", "a%b", "a%zz", "a%2", "%", "http://[::1", "http://[::1]/é", "é", "http://é.com/é?é#é", "a#b#c", "http://a.b/[c]", "http://a.b/?[c]", "//", ":", ":a", "1:a", "a:b c", "mailto:a b", "\\", "http://a\\b", "<>", "\"", "{}", "|", "^", "`", "http://a.b/{c}?{d}#{e}", "http://us er@a.b/", "http://a.b /", "a\r\nb", "\u{200b}", "http://a..b/", "http:///a", "http:a", "file:///a b", "http://a.b?c d=e f"] {
        print(one.debugDescription, URL(string: one)?.absoluteString ?? "nil", URL(string: one, encodingInvalidCharacters: false)?.absoluteString ?? "nil", URLComponents(string: one)?.string ?? "nil", URLComponents(string: one, encodingInvalidCharacters: false)?.string ?? "nil", NSURL(string: one)?.absoluteString ?? "nil")
    }
}
strangeAddresses()
