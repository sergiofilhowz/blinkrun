import Foundation
@_spi(Modules) import UIKit

// Colours that are brighter than white, for screens that have light left over it. The simulator's has none: what is brighter comes down to what it can show.

extension Color {
    /// What a colour is, with how much brighter than white what it is part of gets.
    @frozen public struct ResolvedHDR: Hashable, ShapeStyle, Sendable, Codable, Animatable, CustomStringConvertible {
        private var own: Color.Resolved
        private enum CodingKeys: String, CodingKey { case own = "color", headroom }
        public var headroom: Float?
        public init(_ color: Color.Resolved, headroom: Float? = nil) { (own, self.headroom) = (color, headroom) }
        public var red: Float { get { own.red } set { own.red = newValue } }
        public var green: Float { get { own.green } set { own.green = newValue } }
        public var blue: Float { get { own.blue } set { own.blue = newValue } }
        public var linearRed: Float { get { own.linearRed } set { own.linearRed = newValue } }
        public var linearGreen: Float { get { own.linearGreen } set { own.linearGreen = newValue } }
        public var linearBlue: Float { get { own.linearBlue } set { own.linearBlue = newValue } }
        public var opacity: Float { get { own.opacity } set { own.opacity = newValue } }
        public var description: String { "\(own)" + (headroom.map { "^\($0)" } ?? "") }
        public var animatableData: AnimatablePair<Color.Resolved.AnimatableData, Float> {
            get { AnimatablePair(own.animatableData, headroom ?? 1) }
            set { own.animatableData = newValue.first; if headroom != nil || newValue.second != 1 { headroom = newValue.second } }
        }
        public typealias Resolved = Never
        /// What a screen shows that has no more light than white: the brighter it was to be, the darker all of it, and what is brighter than white yet more. Made after what Apple's simulator shows of a few colours.
        var shown: Color.Resolved {
            guard let h = headroom, h > 1 else { return own }
            let stops = log2(h), most = max(linearRed, linearGreen, linearBlue), k = pow(h, -(0.28 + 0.04 * stops)) * (most > 1 ? pow(most, -0.21 * stops) : 1)
            return Color.Resolved(colorSpace: .sRGBLinear, red: linearRed * k, green: linearGreen * k, blue: linearBlue * k, opacity: opacity)
        }
    }
    public init(_ c: ResolvedHDR) { self.init(.lit(Color(Resolved(colorSpace: .sRGBLinear, red: c.linearRed, green: c.linearGreen, blue: c.linearBlue, opacity: c.opacity)), .room(c.headroom.map(Double.init)))) }
    public init<T: Hashable & ShapeStyle>(_ color: T) where T.Resolved == Color.Resolved { self.init(.asked(Asks(color) { Color(color.resolve(in: $0)) })) }
    public init<T: Hashable & ShapeStyle>(_ color: T) where T.Resolved == ResolvedHDR { self.init(.asked(Asks(color) { Color(color.resolve(in: $0)) })) }
    public func exposureAdjust(_ stops: Double) -> Color { Color(.lit(self, .by(pow(2, stops)))) }
    public func headroom(_ headroom: Double?) -> Color { Color(.lit(self, .room(headroom))) }
    public func resolveHDR(in environment: EnvironmentValues) -> ResolvedHDR {
        guard case .lit(let c, let light) = own else {
            if case .asked(let a) = own { return a.color(environment).resolveHDR(in: environment) }
            if case .faded(let c, let o) = own { var r = c.resolveHDR(in: environment); r.opacity *= Float(o); return r }
            return ResolvedHDR(resolve(in: environment))
        }
        var r = c.resolveHDR(in: environment)
        switch light {
        case .room(let h): r.headroom = h.map { Float($0) }
        case .by(let k):
            let k = Float(k)
            (r.linearRed, r.linearGreen, r.linearBlue, r.headroom) = (r.linearRed * k, r.linearGreen * k, r.linearBlue * k, (r.headroom ?? 1) * k)
        }
        return r
    }
    enum Light: Hashable, Sendable, CustomStringConvertible {
        case by(Double), room(Double?)
        var description: String { switch self { case .by(let k): ".linearScale(\(k))"; case .room(let h): " headroom=\(h.map { "\($0)" } ?? "nil")" } }
    }
    private var isLit: Bool { switch own { case .lit: true; case .faded(let c, _): c.isLit; case .asked: true; default: false } }
    /// What is drawn, which isn't what it says it is if it is brighter or darker by its light.
    func seen(in e: EnvironmentValues) -> CGColor { isLit ? resolveHDR(in: e).shown.cgColor : resolve(in: e).cgColor }
}
