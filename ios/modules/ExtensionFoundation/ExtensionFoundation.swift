@_exported import Foundation
import Observation

// Parts of an app that others call. An app's extensions aren't run here, and there is no other app whose extensions it could look for:
// what an extension says of itself is here, and nobody reads it.

public protocol AppExtensionConfiguration: Sendable {}
public protocol AppExtension {
    associatedtype Configuration: AppExtensionConfiguration
    @MainActor @preconcurrency var configuration: Configuration { get }
    @MainActor @preconcurrency init()
    @MainActor @preconcurrency static func main() throws
    @MainActor @AppExtensionPoint.Bind var extensionPoint: AppExtensionPoint { get }
}
extension AppExtension {
    public typealias Bind = AppExtensionPoint.Bind
    public typealias Identifier = AppExtensionPoint.Identifier
    public typealias Implementing = AppExtensionPoint.Capabilities
    @MainActor @preconcurrency public static func main() throws { unready("an extension of an app that is run by itself") }
    /// One that says none is known by its property list.
    @MainActor public var extensionPoint: AppExtensionPoint { AppExtensionPoint(_id: "") }
}
public protocol ExtensionPointDefining {}

public struct AppExtensionPoint: ExtensionPointDefining, Hashable, Identifiable, Sendable {
    public let id: String
    init(_id i: String) { id = i }
    /// One of the system's, by its name
    public init(identifier: StaticString) throws { id = "\(identifier)"; if id.isEmpty { throw Error.invalidAppExtensionPoint } }
    public protocol Attribute {}
    public struct Name: Sendable { let value: String; public init(_ v: StaticString) { value = "\(v)" } }
    public struct UserInterface: Attribute, Sendable { public let value: Bool; public init(_ v: Bool = true) { value = v } }
    public struct EnhancedSecurity: Attribute, Sendable { public let value: Bool; public init(_ v: Bool = true) { value = v } }
    public struct Scope: Attribute, Sendable { public enum Restriction: Sendable { @available(iOS, unavailable) case none; case application }; let restriction: Restriction; public init(restriction: Restriction = .application) { self.restriction = restriction } }
    public struct Identifier: Sendable { let id: String; public init(_ v: StaticString) { id = "\(v)" }; public init(host: StaticString, name: StaticString) { id = "\(host).\(name)" } }
    /// The app's own, named after its bundle
    @resultBuilder public struct Definition { public static func buildBlock<each T>(_ name: Name, _ attributes: repeat each T) -> AppExtensionPoint where repeat each T: Attribute { AppExtensionPoint(_id: "\(Bundle.main.bundleIdentifier ?? "").\(name.value)") } }
    @resultBuilder public struct Bind {
        public static func buildBlock(_ i: Identifier) -> AppExtensionPoint { AppExtensionPoint(_id: i.id) }
        public static func buildBlock(_ i: Identifier, _ c: Capabilities) -> AppExtensionPoint { AppExtensionPoint(_id: i.id) }
    }
    public protocol Capability: Identifiable where ID == String {}
    public struct Capabilities {
        let all: [String]
        @resultBuilder public struct Builder {
            public static func buildBlock<each T>(_ c: repeat each T) -> Capabilities where repeat each T: Capability { var all: [String] = []; repeat all.append(contentsOf: (each c as? Several)?.all ?? [(each c).id]); return Capabilities(all: all) }
            public static func buildLimitedAvailability(_ c: Capabilities) -> Capabilities { c }
            public static func buildOptional(_ c: Capabilities?) -> some Capability { Several(all: c?.all ?? []) }
        }
        private struct Several: Capability { let all: [String]; var id: String { all.joined(separator: ",") } }
        init(all: [String]) { self.all = all }
        public init(@Builder _ b: () -> Capabilities) { self = b() }
    }
    public enum Error: Swift.Error, Hashable { case invalidAppExtensionPoint, hostMustBeApplicationOrAppExtension, hostMustHaveBundleIdentifier, hostMustDefineAppExtensionPoint(String), unspecifiedAppExtensionPointName }
    /// Who is there for a point: nobody, as no other app is.
    @Observable public final class Monitor: @unchecked Sendable {
        public struct State: Equatable, Sendable { public var identities: [AppExtensionIdentity] { [] }; public var disabledCount: Int { 0 }; public var unapprovedCount: Int { 0 } }
        private var points: Set<AppExtensionPoint> = []
        public init() {}
        public convenience init(appExtensionPoint p: AppExtensionPoint) async throws { self.init(); try await addAppExtensionPoint(p) }
        public func addAppExtensionPoint(_ p: AppExtensionPoint) async throws { points.insert(p) }
        public func removeAppExtensionPoint(_ p: AppExtensionPoint) async throws { points.remove(p) }
        public var identities: [AppExtensionIdentity] { [] }
        public var state: State { State() }
    }
}
/// Only ever found by a `Monitor`, which finds none.
public struct AppExtensionIdentity: Hashable, Sendable, Identifiable {
    public let bundleIdentifier: String, extensionPointIdentifier: String, localizedName: String
    public var id: String { bundleIdentifier }
}
public struct AppExtensionProcess: Sendable {
    public struct Configuration { public var appExtensionIdentity: AppExtensionIdentity, onInterruption: () -> Void; public init(appExtensionIdentity: AppExtensionIdentity, onInterruption: @escaping () -> Void = {}) { (self.appExtensionIdentity, self.onInterruption) = (appExtensionIdentity, onInterruption) } }
    public init(configuration: Configuration) throws { unready("the extension of another app") }
    public init(configuration: Configuration) async throws { unready("the extension of another app") }
    public func invalidate() {}
}
