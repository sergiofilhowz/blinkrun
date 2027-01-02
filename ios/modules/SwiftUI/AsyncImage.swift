import UIKit

/// How far a picture from the network is.
public enum AsyncImagePhase: Sendable {
    case empty, success(Image), failure(any Error)
    public var image: Image? { if case .success(let i) = self { i } else { nil } }
    public var error: (any Error)? { if case .failure(let e) = self { e } else { nil } }
}
/// A picture that is fetched once the view shows, with `URLSession.shared` if the app says no other, and again when its address is another.
public struct AsyncImage<Content: View>: View {
    private var isUsual = false
    private let request: URLRequest?, scale: CGFloat, transaction: Transaction, content: (AsyncImagePhase) -> Content
    @State private var phase = AsyncImagePhase.empty
    @Environment(\.asyncImageSession) private var session
    public nonisolated init(url: URL?, scale: CGFloat = 1, transaction: Transaction = Transaction(), @ViewBuilder content: @escaping (AsyncImagePhase) -> Content) { self.init(request: url.map { URLRequest(url: $0) }, scale: scale, transaction: transaction, content: content) }
    public nonisolated init(request: URLRequest?, scale: CGFloat = 1, transaction: Transaction = Transaction(), @ViewBuilder content: @escaping (AsyncImagePhase) -> Content) { (self.request, self.scale, self.transaction, self.content) = (request, scale, transaction, content) }
    public var body: some View {
        Group { if isUsual { Usual(phase: phase) } else { content(phase) } }.task(id: request) {
            if case .empty = phase {} else { phase = .empty }
            guard let request else { return }
            let new: AsyncImagePhase
            do {
                let (data, _) = try await session.data(for: request)
                guard let image = UIImage(data: data, scale: scale) else { throw URLError(.cannotDecodeContentData) }
                new = .success(Image(uiImage: image))
            } catch { new = .failure(error) }
            if Task.isCancelled { return }
            withTransaction(transaction) { phase = new }
        }
    }
}
extension AsyncImage {
    public nonisolated init<I: View, P: View>(url: URL?, scale: CGFloat = 1, @ViewBuilder content: @escaping (Image) -> I, @ViewBuilder placeholder: @escaping () -> P) where Content == _ConditionalContent<I, P> {
        self.init(url: url, scale: scale) { phase in if let image = phase.image { content(image) } else { placeholder() } }
    }
}
private nonisolated(unsafe) let session = OwnKey(URLSession.shared)
extension EnvironmentValues { var asyncImageSession: URLSession { get { self[own: session] } set { self[own: session] = newValue } } }
extension View { public nonisolated func asyncImageURLSession(_ s: URLSession) -> some View { environment(\.asyncImageSession, s) } }
extension AsyncImage {
    public nonisolated init<I: View, P: View>(request: URLRequest?, scale: CGFloat = 1, @ViewBuilder content: @escaping (Image) -> I, @ViewBuilder placeholder: @escaping () -> P) where Content == _ConditionalContent<I, P> {
        self.init(request: request, scale: scale) { phase in if let image = phase.image { content(image) } else { placeholder() } }
    }
}
/// A grey field until the picture is there, and where it can't be had.
private struct Usual: View { let phase: AsyncImagePhase; var body: some View { if let image = phase.image { image } else { Color(uiColor: .secondarySystemFill) } } }
extension AsyncImage where Content == Image {
    public nonisolated init(url: URL?, scale: CGFloat = 1) { self.init(request: url.map { URLRequest(url: $0) }, scale: scale) }
    public nonisolated init(request: URLRequest?, scale: CGFloat = 1) { self.init(request: request, scale: scale) { $0.image ?? Image(uiImage: UIImage()) }; isUsual = true }
}
