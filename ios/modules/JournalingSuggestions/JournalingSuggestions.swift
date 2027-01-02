@_exported import CoreLocation
@_exported import Foundation
@_exported import SwiftUI

// What one could write about in a diary. A simulator knows of nothing that happened: the page that would offer it can't be opened.

public struct JournalingSuggestion: Sendable {
    public struct ItemContent: Identifiable, Sendable { public let id = UUID(), representations: [any JournalingSuggestionAsset.Type] = []; public func hasContent<A: JournalingSuggestionAsset>(ofType t: A.Type) -> Bool { false }; public func content<A: JournalingSuggestionAsset>(forType t: A.Type) async throws -> A? { nil } }
    public let title: String, date: DateInterval?, items: [ItemContent]
    public func content<A: JournalingSuggestionAsset>(forType t: A.Type) async -> [A] { [] }
    public struct Location: JournalingSuggestionAsset { public let place: String?, city: String?, location: CLLocation?, date: Date? }
    public struct Photo: JournalingSuggestionAsset { public let photo: URL, date: Date? }
    public struct Video: JournalingSuggestionAsset { public let url: URL, date: Date? }
    public struct Song: JournalingSuggestionAsset { public let song: String?, artist: String?, album: String?, artwork: URL?, date: Date? }
    public struct Podcast: JournalingSuggestionAsset { public let episode: String?, show: String?, artwork: URL?, date: Date? }
    public struct Contact: JournalingSuggestionAsset { public let name: String, photo: URL? }
    public struct Reflection: JournalingSuggestionAsset { public let prompt: String }
}
public protocol JournalingSuggestionAsset: Sendable {}
@MainActor public struct JournalingSuggestionsPicker<Label: View>: View {
    private let label: Label
    public init(@ViewBuilder label l: () -> Label, onCompletion: @escaping (JournalingSuggestion) async -> Void) { label = l() }
    public var body: some View { Button { unready("the page of suggestions for a diary, which no simulator has") } label: { label } }
}
extension JournalingSuggestionsPicker where Label == Text { public init(_ t: LocalizedStringKey, onCompletion f: @escaping (JournalingSuggestion) async -> Void) { self.init(label: { Text(t) }, onCompletion: f) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, onCompletion f: @escaping (JournalingSuggestion) async -> Void) { self.init(label: { Text(t) }, onCompletion: f) } }
