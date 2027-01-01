@_spi(Modules) import Foundation
import ImageIO
import SwiftUI
import UIKit

/// The pictures of this phone: the files in the folder `Photos` of the app's home, the newest last. Without that folder there are none.
struct Library {
    struct One: Identifiable, Hashable {
        let url: URL, type: UTType, made: Date
        var id: String { url.lastPathComponent }
        var isFilm: Bool { type.conforms(to: .movie) }
        /// The file itself, by its name without the ending.
        var given: NSItemProvider {
            let p = NSItemProvider(contentsOf: url)!
            p.suggestedName = url.deletingPathExtension().lastPathComponent
            return p
        }
    }
    static var folder: URL { URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Photos", isDirectory: true) }
    static func all(_ filter: PHPickerFilter?) -> [One] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        var out: [One] = []
        for f in files {
            guard let type = UTType(filenameExtension: f.pathExtension), type.conforms(to: .image) || type.conforms(to: .movie), filter?.own.has(type) != false else { continue }
            out.append(One(url: f, type: type, made: (try? f.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast))
        }
        return out.sorted { ($0.made, $0.id) < ($1.made, $1.id) }
    }
}
extension PHPickerFilter.Own {
    func has(_ t: UTType) -> Bool {
        switch self {
        case .images: t.conforms(to: .image)
        case .videos: t.conforms(to: .movie)
        // A file says neither.
        case .livePhotos, .screenshots: false
        case .any(let all): all.contains { $0.has(t) }
        case .not(let one): !one.has(t)
        }
    }
}

/// A picture as small as it is shown. What a film shows isn't read: it has a sign in its place.
struct Tile: View {
    let one: Library.One
    @State private var picture: UIImage?
    var body: some View {
        Color(.secondarySystemFill).aspectRatio(1, contentMode: .fit)
            .overlay { if let picture { Image(uiImage: picture).resizable().scaledToFill() } else if one.isFilm { Image(systemName: "video.fill").foregroundStyle(.secondary) } }
            .clipped()
            .contentShape(.rect)
            .onAppear {
                guard picture == nil, !one.isFilm, let source = CGImageSourceCreateWithURL(one.url as CFURL, nil) else { return }
                let how: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 600]
                picture = CGImageSourceCreateThumbnailAtIndex(source, 0, how as CFDictionary).map { UIImage(cgImage: $0) }
            }
            .accessibilityElement()
            .accessibilityLabel(one.isFilm ? "Video, \(one.made.formatted(date: .long, time: .shortened))" : "Photo, \(one.made.formatted(date: .long, time: .shortened))")
    }
}

/// What the picker shows.
struct Shelf: View {
    let all: [Library.One], most: Int, ordered: Bool, done: ([Library.One]) -> Void
    @State private var chosen: [Library.One] = []
    private func tap(_ one: Library.One) {
        if most == 1 { return done([one]) }
        if let i = chosen.firstIndex(of: one) { chosen.remove(at: i) } else if most == 0 || chosen.count < most { chosen.append(one) }
    }
    var body: some View {
        NavigationStack {
            Group {
                if all.isEmpty { ContentUnavailableView(String(system: "No Photos"), systemImage: "photo.on.rectangle", description: Text("Pictures in the folder Photos of the app's home show here.")) }
                else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem](repeating: GridItem(.flexible(), spacing: 2), count: 3), spacing: 2) {
                            ForEach(all) { one in
                                Button { tap(one) } label: { Tile(one: one).overlay(alignment: .bottomTrailing) { mark(one) } }.buttonStyle(.plain)
                            }
                        }
                    }.defaultScrollAnchor(.bottom, for: .initialOffset)
                }
            }
            .navigationTitle(String(system: "Photos")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(String(system: "Cancel"), systemImage: "xmark") { done([]) } }
                if most != 1 { ToolbarItem(placement: .confirmationAction) { Button(String(system: "Add"), systemImage: "checkmark") { done(ordered ? chosen : all.filter(chosen.contains)) }.disabled(chosen.isEmpty) } }
            }
        }
    }
    @ViewBuilder private func mark(_ one: Library.One) -> some View {
        if let i = chosen.firstIndex(of: one) {
            Group { if ordered { Text("\(i + 1)").font(.system(size: 13, weight: .semibold)) } else { Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)) } }
                .foregroundStyle(.white).frame(width: 22, height: 22).background(.blue, in: .circle).overlay { Circle().strokeBorder(.white, lineWidth: 1.5) }.padding(6)
        }
    }
}
