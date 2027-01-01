// with Server
// When there is no Content-Type the first bytes say what it is, and the answer waits for them.
let bodies: [(String, [UInt8])] = [
    ("empty", []), ("text", Array("hello world".utf8)), ("html", Array("<html><body>".utf8)), ("html2", Array("  <!DOCTYPE HTML>\n<p>".utf8)), ("html3", Array("<p>one".utf8)), ("html4", Array("<!-- c --><a".utf8)), ("html5", Array("<h1>x</h1>".utf8)), ("html6", Array("some text <b>and</b> <html>".utf8)),
    ("xml", Array("<?xml version=\"1.0\"?><a/>".utf8)), ("json", Array("{\"a\":1}".utf8)), ("pdf", Array("%PDF-1.4 abc".utf8)), ("ps", Array("%!PS-Adobe-3".utf8)),
    ("png", [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 13]), ("jpg", [0xFF, 0xD8, 0xFF, 0xE0, 0, 16, 0x4A, 0x46, 0x49, 0x46]), ("gif", Array("GIF89a123".utf8)), ("webp", Array("RIFF".utf8) + [1, 0, 0, 0] + Array("WEBPVP8 ".utf8)), ("bmp", Array("BM123456".utf8)), ("ico", [0, 0, 1, 0, 1, 0]),
    ("wav", Array("RIFF".utf8) + [1, 0, 0, 0] + Array("WAVEfmt ".utf8)), ("mp3", Array("ID3".utf8) + [3, 0, 0, 0, 0]), ("mp4", [0, 0, 0, 24] + Array("ftypmp42".utf8) + [0, 0, 0, 0] + Array("mp42isom".utf8)), ("heic", [0, 0, 0, 24] + Array("ftypheic".utf8) + [0, 0, 0, 0]), ("ogg", Array("OggS".utf8) + [0, 2]), ("webm", [0x1A, 0x45, 0xDF, 0xA3, 1, 2]),
    ("gz", [0x1F, 0x8B, 8, 0, 0, 0, 0, 0]), ("zip", [0x50, 0x4B, 3, 4, 20, 0]), ("rar", Array("Rar!".utf8) + [0x1A, 7, 0]), ("binary", [1, 2, 3, 0, 255]), ("latin", [0x63, 0x61, 0x66, 0xE9]), ("utf8", Array("café".utf8)), ("bom", [0xEF, 0xBB, 0xBF, 0x61]), ("bom16", [0xFE, 0xFF, 0, 0x61]), ("svg", Array("<svg xmlns=\"x\">".utf8)), ("tiff", [0x49, 0x49, 42, 0, 8, 0]), ("woff", Array("wOFF".utf8) + [0, 1, 0, 0]), ("ttf", [0, 1, 0, 0, 0]), ("wasm", [0, 0x61, 0x73, 0x6D, 1, 0, 0, 0]), ("aiff", Array("FORM".utf8) + [0, 0, 0, 1] + Array("AIFF".utf8)), ("esc", [0x1B, 0x41]), ("tab", Array("a\tb\u{c}\r\n".utf8)),
]
let types = ["", "text/plain", "text/plain; charset=ISO-8859-1", "application/octet-stream", "unknown/unknown", "*/*", "TEXT/HTML; Charset=\"UTF-8\"", "image/png", "nonsense"]
let server = Server { peer, k in
    while let r = peer.request() {
        let p = r.head.split(separator: " ")[1].split(separator: "/").map(String.init), i = Int(p[0])!, t = types[Int(p[1])!]
        peer.send(Array("HTTP/1.1 200 OK\r\n\(t.isEmpty ? "" : "Content-Type: \(t)\r\n")\(p.count > 2 ? "X-Content-Type-Options: nosniff\r\n" : "")Content-Length: \(bodies[i].1.count)\r\n\r\n".utf8) + bodies[i].1)
    }
}
let s = URLSession(configuration: .ephemeral)
func kind(_ path: String) -> String {
    nonisolated(unsafe) var said = ""
    wait { done in s.dataTask(with: server.url(path)) { d, r, e in said = "\(r?.mimeType ?? "nil") \(r?.textEncodingName ?? "nil") \(r?.suggestedFilename ?? "nil")"; done() }.resume() }
    return said
}
for (i, b) in bodies.enumerated() { print(b.0, kind("/\(i)/0")) }
for (j, t) in types.enumerated() where j > 0 { print(t, "|", kind("/2/\(j)"), "|", kind("/12/\(j)"), "|", kind("/1/\(j)")) }
print("nosniff", kind("/2/0/n"), kind("/12/0/n"), kind("/12/1/n"))
