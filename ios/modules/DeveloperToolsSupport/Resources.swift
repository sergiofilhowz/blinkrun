import Foundation

/// A colour and a picture of a catalogue by a name that the compiler knows
struct NamedResource: Hashable, Sendable { let name: String, bundle: Bundle }
enum ResourceReference: Hashable, Sendable { case named(NamedResource) }
public struct ColorResource: Hashable, Sendable {
    private let reference: ResourceReference
    public init(name: String, bundle: Bundle) { reference = .named(NamedResource(name: name, bundle: bundle)) }
    private var own: NamedResource { switch reference { case .named(let n): n } }
    @_spi(Modules) public var name: String { own.name }
    @_spi(Modules) public var bundle: Bundle { own.bundle }
}
public struct ImageResource: Hashable, Sendable {
    private let reference: ResourceReference
    public init(name: String, bundle: Bundle) { reference = .named(NamedResource(name: name, bundle: bundle)) }
    private var own: NamedResource { switch reference { case .named(let n): n } }
    @_spi(Modules) public var name: String { own.name }
    @_spi(Modules) public var bundle: Bundle { own.bundle }
}
