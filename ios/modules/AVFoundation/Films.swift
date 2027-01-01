@_spi(Modules) import AVFAudio
import Foundation

/// The bytes of a film, wherever it is: a part is fetched when it is asked for.
final class FilmBytes: @unchecked Sendable {
    private let url: URL, loader: AVAssetResourceLoader
    private let lock = NSLock()
    private var size: Int?, first = Data()
    /// What a header usually fits in.
    private static let piece = 1 << 16
    init(_ u: URL, _ l: AVAssetResourceLoader) { (url, loader) = (u, l) }

    /// How many there are. Known once some were read.
    var count: Int { lock.withLock { size ?? 0 } }
    func part(_ at: Int, _ count: Int) async throws -> Data {
        if let d = lock.withLock({ size != nil && at + count <= first.count ? first.subdata(in: at..<at + count) : nil }) { return d }
        if lock.withLock({ size == nil }) {
            let d = try await fetch(0, Self.piece)
            lock.withLock { first = d }
            return try await part(at, count)
        }
        guard at < self.count else { return Data() }
        let d = at + count <= first.count ? first : Data()
        return d.isEmpty ? try await fetch(at, min(count, self.count - at)) : d.subdata(in: at..<at + count)
    }
    private func fetch(_ at: Int, _ count: Int) async throws -> Data {
        if url.isFileURL {
            guard let f = FileHandle(forReadingAtPath: url.path) else { throw NSError(domain: NSURLErrorDomain, code: NSURLErrorFileDoesNotExist, userInfo: [NSURLErrorKey: url]) }
            defer { try? f.close() }
            let all = try f.seekToEnd()
            lock.withLock { size = Int(all) }
            try f.seek(toOffset: UInt64(at))
            return try f.read(upToCount: count) ?? Data()
        }
        if ["http", "https"].contains(url.scheme?.lowercased() ?? "") {
            var r = URLRequest(url: url)
            r.setValue("bytes=\(at)-\(at + count - 1)", forHTTPHeaderField: "Range")
            let (d, answer) = try await URLSession.shared.data(for: r), h = answer as! HTTPURLResponse
            switch h.statusCode {
            case 206:
                let all = (h.value(forHTTPHeaderField: "Content-Range") ?? "").split(separator: "/").last.flatMap { Int($0) }
                lock.withLock { size = all ?? at + d.count }
                return d
            case 200..<300:
                lock.withLock { size = d.count; first = d }
                return at < d.count ? d.subdata(in: at..<min(d.count, at + count)) : Data()
            case 404: throw NSError(domain: NSURLErrorDomain, code: NSURLErrorFileDoesNotExist, userInfo: [NSURLErrorKey: url])
            case 401, 403: throw NSError(domain: NSURLErrorDomain, code: NSURLErrorNoPermissionsToReadFile, userInfo: [NSURLErrorKey: url])
            default: throw NSError(domain: NSURLErrorDomain, code: NSURLErrorResourceUnavailable, userInfo: [NSURLErrorKey: url])
            }
        }
        // Any other address is the app's own: it is asked for the bytes.
        guard let d = loader.delegate else { throw URLError(.unsupportedURL) }
        let known = lock.withLock { size != nil }
        let ask = AVAssetResourceLoadingRequest(URLRequest(url: url), known ? nil : AVAssetResourceLoadingContentInformationRequest(), AVAssetResourceLoadingDataRequest(Int64(at), count, false))
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in
                ask.whenDone { e in if let e { c.resume(throwing: e) } else { c.resume() } }
                let queue = loader.delegateQueue ?? .main, loader = loader
                queue.async { if !d.resourceLoader(loader, shouldWaitForLoadingOfRequestedResource: ask) { ask.finishLoading(with: URLError(.unsupportedURL)) } }
            }
        } onCancel: {
            (loader.delegateQueue ?? .main).async { [loader] in d.resourceLoader(loader, didCancel: ask) }
            ask.cancel()
        }
        if let i = ask.contentInformationRequest { lock.withLock { size = Int(i.contentLength) } }
        return ask.dataRequest!.given
    }
}

extension Film {
    /// Piece by piece, as its header leads to them.
    static func read(_ f: FilmBytes) async throws -> Film {
        var got = FilmPieces()
        while true {
            do { return try read(got) } catch let m as FilmPieces.Missing {
                let d = try await f.part(m.at, m.count)
                // A server that gives less than there is would be asked for ever.
                if d.count < m.count, m.at + d.count < f.count { throw AVError(.fileFailedToParse) }
                got.add(d, at: m.at)
                got.count = f.count
            } catch Wrong.unknown { throw AVError(.fileFormatNotRecognized) } catch Wrong.broken { throw AVError(.fileFailedToParse) }
        }
    }
}
extension Film.Track { var type: AVMediaType { isPicture ? .video : .audio } }
