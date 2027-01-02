// What a session has without somebody who is told, as the value that it is
import Foundation
struct Loader {
    let data: (URL) async throws -> (Data, URLResponse), ask: (URLRequest) async throws -> (Data, URLResponse), file: (URL) async throws -> (URL, URLResponse)
    init(_ s: URLSession) { (data, ask, file) = (s.data(from:), s.data(for:), { try await s.download(from: $0) }) }
}
func loadersByName() async throws {
    let l = Loader(.shared), u = URL(string: "data:text/plain,hello")!
    print(String(decoding: try await l.data(u).0, as: UTF8.self), String(decoding: try await l.ask(URLRequest(url: u)).0, as: UTF8.self))
    print(String(decoding: try await URLSession.shared.data(from: u).0, as: UTF8.self), String(decoding: try await URLSession.shared.data(from: u, delegate: nil).0, as: UTF8.self))
    // An address that has its bytes inside, which are no text
    print(Array(try Data(contentsOf: URL(string: "data:image/png,%89%50%4e%47%00%ff")!)), String(decoding: try Data(contentsOf: URL(string: "data:;base64,aGk%3D")!), as: UTF8.self))
}
try await loadersByName()
