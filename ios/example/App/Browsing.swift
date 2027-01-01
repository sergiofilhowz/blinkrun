import AuthenticationServices
import Network
import SafariServices
import SwiftUI

/// Pages of a server within the app, in Safari's controller and to sign in by.
struct BrowsingView: View {
    @State private var said = "nothing"
    @State private var shows = false
    @State private var server = Server()
    @Environment(\.webAuthenticationSession) private var session
    var body: some View {
        VStack(spacing: 20) {
            Text(said)
            Button("Read") { Task { await server.start(); shows = true } }
            Button("Sign in") { Task { await signs(.shared) } }
            Button("Sign in alone") { Task { await signs(.ephemeral) } }
        }
        .fullScreenCover(isPresented: $shows) { Safari(url: server.url, said: $said).ignoresSafeArea() }
    }
    private func signs(_ how: WebAuthenticationSession.BrowserSession) async {
        await server.start()
        do { said = try await session.authenticate(using: server.url, callbackURLScheme: "example-app", preferredBrowserSession: how).absoluteString } catch ASWebAuthenticationSessionError.canceledLogin { said = "canceled" } catch { said = "\(error)" }
    }

    struct Safari: UIViewControllerRepresentable {
        let url: URL
        @Binding var said: String
        final class Ear: NSObject, SFSafariViewControllerDelegate {
            var say: (String) -> Void = { _ in }, heard: [String] = []
            func safariViewController(_ c: SFSafariViewController, didCompleteInitialLoad ok: Bool) { heard.append("loaded \(ok)") }
            func safariViewControllerDidFinish(_ c: SFSafariViewController) { say((heard + ["finished"]).joined(separator: ", ")) }
        }
        func makeCoordinator() -> Ear { Ear() }
        func makeUIViewController(context: Context) -> SFSafariViewController {
            let c = SFSafariViewController(url: url)
            context.coordinator.say = { said = $0 }
            c.delegate = context.coordinator
            return c
        }
        func updateUIViewController(_ c: SFSafariViewController, context: Context) {}
    }

    @MainActor final class Server {
        private var listener: NWListener?, port: UInt16 = 0
        var url: URL { URL(string: "http://127.0.0.1:\(port)/")! }
        func start() async {
            guard listener == nil else { return }
            let how = NWParameters.tcp
            how.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
            let l = try! NWListener(using: how)
            listener = l
            l.newConnectionHandler = { c in
                c.start(queue: .main)
                c.receive(minimumIncompleteLength: 1, maximumLength: 65536) { d, _, _, _ in
                    let isNext = d.map { String(decoding: $0, as: UTF8.self).hasPrefix("GET /next") } ?? false
                    let page = "<!doctype html><meta name=viewport content='width=device-width'>" + (isNext ? "<title>Next</title><p>The next page</p>" : "<title>Who</title><p>Who are you?</p><p><a href='/next'>Next</a></p><p><a href='example-app://back?code=7'>It is me</a></p>")
                    c.send(content: Data("HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nContent-Length: \(page.utf8.count)\r\nConnection: close\r\n\r\n\(page)".utf8), completion: .contentProcessed { _ in c.cancel() })
                }
            }
            await withCheckedContinuation { done in
                var isDone = false
                l.stateUpdateHandler = { s in if case .ready = s, !isDone { isDone = true; done.resume() } }
                l.start(queue: .main)
            }
            port = l.port!.rawValue
        }
    }
}
