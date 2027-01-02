@_spi(Modules) import Foundation
import ImageIO
import Photos
import SwiftUI
import UIKit

/// The pictures of this phone: the files in the folder `Photos` of the app's home, the newest first. Without that folder there are none.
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
        /// As VoiceOver and tests call it
        var words: String {
            let f = DateFormatter()
            f.locale = .current
            if f.locale.language.languageCode == .english { f.dateFormat = "MMMM dd, yyyy, h:mm\u{202f}a" } else { (f.dateStyle, f.timeStyle) = (.long, .short) }
            return "\(isFilm ? "Video" : "Photo"), \(f.string(from: made))"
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
        return out.sorted { ($0.made, $0.id) > ($1.made, $1.id) }
    }
}
extension PHPickerFilter.Own {
    func has(_ t: UTType) -> Bool {
        switch self {
        case .images: t.conforms(to: .image)
        case .videos: t.conforms(to: .movie)
        case .looks(let s): switch s { case .image: t.conforms(to: .image) && !t.conforms(to: .gif); case .imageAnimated: t.conforms(to: .gif); case .video: t.conforms(to: .movie); default: false }
        // A file says none of this.
        case .unsaid: false
        case .any(let all): all.contains { $0.has(t) }
        case .all(let all): all.allSatisfy { $0.has(t) }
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
            .clipShape(.rect(cornerRadius: 2))
            .contentShape(.rect)
            .onAppear {
                guard picture == nil, !one.isFilm, let source = CGImageSourceCreateWithURL(one.url as CFURL, nil) else { return }
                let how: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 600]
                picture = CGImageSourceCreateThumbnailAtIndex(source, 0, how as CFDictionary).map { UIImage(cgImage: $0) }
            }
            .accessibilityElement()
            .accessibilityLabel(one.words)
            .accessibilityAddTraits(.isImage)
            .accessibilityIdentifier("PXGGridLayout-Info")
    }
}

/// What is chosen in a picker that is open, and how it stands. The app may change both.
@MainActor final class Choice: ObservableObject {
    let all: [Library.One], ordered: Bool, live: Bool
    @Published var chosen: [Library.One]
    @Published var most: Int
    @Published var columns = 3
    /// Goes up each time that the app wants the first ones to be seen
    @Published var home = 0
    /// Each time that the choice is another one, if the app wants to hear that, and else once
    var told: ([Library.One], _ end: Bool) -> Void = { _, _ in }
    init(_ c: PHPickerConfiguration) {
        (all, most) = (Library.all(c.filter), c.selectionLimit)
        (ordered, live) = (c.selection == .ordered || c.selection == .continuousAndOrdered, c.selection == .continuous || c.selection == .continuousAndOrdered)
        chosen = c.named ? c.preselectedAssetIdentifiers.compactMap { [all] i in all.first { PHAsset._identifier(of: $0.url) == i } } : []
    }
    var answer: [Library.One] { ordered ? chosen : all.filter(chosen.contains) }
    func tap(_ one: Library.One) {
        if most == 1, !live { return told([one], true) }
        if let i = chosen.firstIndex(of: one) { chosen.remove(at: i) } else if most == 1 { chosen = [one] } else if most == 0 || chosen.count < most { chosen.append(one) } else { return }
        if live { told(answer, false) }
    }
}

/// What the picker shows.
struct Shelf: View {
    @ObservedObject var choice: Choice
    let mode: PHPickerMode, without: PHPickerCapabilities, bare: Bool, stands: Bool
    /// The words on top stay until they are closed, in this app for good.
    @AppStorage("com.apple.photos.picker.onboarded", store: UserDefaults(suiteName: "com.apple.mobileslideshow.picker")) private var knows = false
    private var name: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "" }
    private func tile(_ one: Library.One) -> some View { Tile(one: one).overlay(alignment: .bottomTrailing) { mark(one) }.onTapGesture { choice.tap(one) }.accessibilityAddTraits(choice.chosen.contains(one) ? .isSelected : []) }
    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "photo.on.rectangle").foregroundStyle(.blue).frame(width: 38, height: 38).background(.background, in: .rect(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 0) {
                Text(String(system: "Private Access to Photos")).font(.headline).padding(.top, 2)
                Text("Your photo library is shown here, but “\(name)” can only access the items you select.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).padding(.top, 6).padding(.trailing, 32)
                Divider().padding(.top, 11)
                Button(String(system: "Learn More…")) { unready("the page that tells how an app sees pictures") }.padding(.top, 10)
            }
        }
        .padding(.leading, 12).padding(.top, 10).padding(.bottom, 12).frame(height: 150)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 20))
        .overlay(alignment: .topTrailing) { Button { knows = true } label: { Image(systemName: "xmark").foregroundStyle(.tertiary).frame(width: 30, height: 22) }.accessibilityLabel(String(system: "Close")).padding(.top, 8).padding(.trailing, 2) }
        .padding(.horizontal, 20).padding(.bottom, 12)
    }
    private var pages: some View {
        HStack(spacing: 0) {
            Text(String(system: "Photos")).frame(width: 95, height: 48).background { Capsule().fill(Color(.tertiarySystemFill)).padding(4) }.accessibilityAddTraits([.isButton, .isSelected])
            Button { unready("the collections in the picker of pictures") } label: { Text(String(system: "Collections")).frame(width: 95, height: 48).contentShape(.rect) }.buttonStyle(.plain)
        }.font(.subheadline.weight(.medium)).glassEffect(.regular.interactive(), in: .capsule)
    }
    @ViewBuilder private var content: some View {
        if choice.all.isEmpty { ContentUnavailableView(String(system: "No Photos"), systemImage: "photo.on.rectangle", description: Text("Pictures in the folder Photos of the app's home show here.")) }
        else if mode == .compact { ScrollView(.horizontal) { LazyHStack(spacing: 5 / 3) { ForEach(choice.all) { tile($0) } } } }
        else {
            ScrollViewReader { r in
                ScrollView {
                    if !knows, !stands { header.id("top") }
                    LazyVGrid(columns: [GridItem](repeating: GridItem(.flexible(), spacing: 5 / 3), count: choice.columns), spacing: 5 / 3) { ForEach(choice.all) { tile($0) } }
                }.onChange(of: choice.home) { r.scrollTo(knows || stands ? choice.all[0].id : "top", anchor: .top) }
            }
        }
    }
    var body: some View {
        if bare || mode == .compact { content } else {
            NavigationStack {
                content.navigationBarTitleDisplayMode(.inline).toolbar {
                    if !without.contains(.selectionActions), !stands { ToolbarItem(placement: .cancellationAction) { Button(String(system: "Cancel"), systemImage: "xmark") { choice.told([], true) } } }
                    if !without.contains(.collectionNavigation) { ToolbarItem(placement: .principal) { pages } }
                    if !without.contains(.selectionActions), choice.most != 1, !choice.live { ToolbarItem(placement: .confirmationAction) { Button(String(system: "Add"), systemImage: "checkmark") { choice.told(choice.answer, true) }.disabled(choice.chosen.isEmpty) } }
                    ToolbarItem(placement: .bottomBar) { Button(String(system: "Sort and Filter"), systemImage: "line.3.horizontal.decrease") { unready("the order in the picker of pictures") } }
                    ToolbarSpacer(.flexible, placement: .bottomBar)
                    ToolbarItem(placement: .bottomBar) { Label(String(system: "Location Included"), systemImage: "location.fill").labelStyle(.titleAndIcon).font(.subheadline.weight(.medium)).fixedSize() }
                    ToolbarSpacer(.flexible, placement: .bottomBar)
                    if !without.contains(.search) { ToolbarItem(placement: .bottomBar) { Button(String(system: "Search"), systemImage: "magnifyingglass") { unready("the search in the picker of pictures") } } }
                }
            }
        }
    }
    @ViewBuilder private func mark(_ one: Library.One) -> some View {
        if let i = choice.chosen.firstIndex(of: one) {
            Group { if choice.ordered { Text("\(i + 1)").font(.system(size: 13, weight: .semibold)) } else { Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)) } }
                .foregroundStyle(.white).frame(width: 22, height: 22).background(.blue, in: .circle).overlay { Circle().strokeBorder(.white, lineWidth: 1.5) }.padding(6)
        }
    }
}
