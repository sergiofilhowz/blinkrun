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

/// A preview, which only Xcode shows
public struct Preview { public enum ViewTraits {} }
/// How one is shown: who makes traits of an app's own puts them together from these.
public struct PreviewTrait<T>: Sendable { @_spi(Modules) public init() {} }
extension PreviewTrait where T == Preview.ViewTraits {
    public static var defaultLayout: PreviewTrait { PreviewTrait() }
    public static var sizeThatFitsLayout: PreviewTrait { PreviewTrait() }
    public static func fixedLayout(width: CGFloat, height: CGFloat) -> PreviewTrait { PreviewTrait() }
    public static var portrait: PreviewTrait { PreviewTrait() }
    public static var portraitUpsideDown: PreviewTrait { PreviewTrait() }
    public static var landscapeLeft: PreviewTrait { PreviewTrait() }
    public static var landscapeRight: PreviewTrait { PreviewTrait() }
}
