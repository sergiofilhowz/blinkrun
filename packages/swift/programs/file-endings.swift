import Foundation
import UniformTypeIdentifiers
let u = URL(fileURLWithPath: "/a")
for n in ["n", "n.txt", "n.png", "n.jpg", "n.jpeg", "n.html", "n.swift", "n.PNG", "n.", "n.csv"] {
  for t in [UTType.utf8PlainText, .plainText, .image, .png, .jpeg, .url, .html, .commaSeparatedText, .swiftSource, .directory, .folder] {
    print(n, t.identifier, u.appendingPathComponent(n, conformingTo: t).absoluteString, u.appendingPathComponent(n).appendingPathExtension(for: t).lastPathComponent, (n as NSString).appendingPathExtension(for: t), ("d" as NSString).appendingPathComponent(n, conformingTo: t))
  }
}
