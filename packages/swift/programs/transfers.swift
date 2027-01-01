import CoreTransferable
import Foundation
import UniformTypeIdentifiers
struct Note: Codable, Transferable {
    var text = "a"
    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .json)
        DataRepresentation(exportedContentType: .plainText) { Data($0.text.utf8) }.suggestedFileName("n.txt")
        ProxyRepresentation(exporting: \.text).visibility(.ownProcess)
        FileRepresentation(importedContentType: .pdf) { _ in Note(text: "pdf") }
    }
}
struct Plain: Transferable { static var transferRepresentation: some TransferRepresentation { DataRepresentation(exportedContentType: .png) { _ in Data([1]) } } }
struct Named: Codable, Transferable {
    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .json).suggestedFileName("a note")
        FileRepresentation(exportedContentType: .pdf) { _ in let u = FileManager.default.temporaryDirectory.appendingPathComponent("made.x"); try Data("pdf".utf8).write(to: u); return SentTransferredFile(u) }
    }
}
func whole() async {
    func own(_ s: String) -> String { s.replacingOccurrences(of: #"[0-9A-F]{8}-[0-9A-F-]{27}"#, with: "<new>", options: .regularExpression) }
    func names(_ t: [UTType]) -> [String] { t.map(\.identifier) }
    print(names(Note.exportedContentTypes()), names(Note.exportedContentTypes(visibility: .ownProcess)), names(Note.importedContentTypes()), names(Note().exportedContentTypes()), names(Note().importedContentTypes()))
    print(Note().suggestedFilename ?? "nil", Plain().suggestedFilename ?? "nil")
    let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); try! FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
    for t in [UTType.json, .plainText, .utf8PlainText, .text, .image, nil] as [UTType?] {
        do { let u = try await Note().export(to: d, contentType: t); print(t?.identifier ?? "nil", own(own(u.lastPathComponent)), u.deletingLastPathComponent().path == d.path, try String(contentsOf: u, encoding: .utf8)) } catch { print(t?.identifier ?? "nil", "error", error) }
        do { print(try await Note().exported(as: t).count) } catch { print("error", error, error.localizedDescription) }
        do { print(try await Note().withExportedFile(contentType: t) { own($0.lastPathComponent) }) } catch { print("error", error) }
    }
    do { let u = try await Note().export(to: d, contentType: .json); print("again", own(u.lastPathComponent)) } catch { print("again error", error) }
    for t in [UTType.json, .pdf] { do { print(t.identifier, try await Named().export(to: d, contentType: t).lastPathComponent, try await Named().withExportedFile(contentType: t) { $0.lastPathComponent }) } catch { print("error", error) } }
    do { let u = try await Plain().export(to: d, contentType: nil); print("plain", own(u.lastPathComponent)) } catch { print("plain error", error) }
    do { print(try await Note(importing: Data("{\"text\":\"b\"}".utf8), contentType: .json).text) } catch { print("error", error) }
    do { print(try await Note(importing: Data("{\"text\":\"b\"}".utf8), contentType: .png).text) } catch { print("error", error) }
    do { print(try await Note(importing: Data("{\"text\":\"b\"}".utf8), contentType: nil).text) } catch { print("error", error) }
    do { print(try await Plain(importing: Data(), contentType: nil)) } catch { print("error", error) }
}
await whole()
