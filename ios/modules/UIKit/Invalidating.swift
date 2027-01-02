// A property of a view that says itself what has to be done again once it is another: `@Invalidating(.layout, .display) var inset = 8`.

@MainActor @preconcurrency public protocol UIViewInvalidating { func invalidate(view: UIView) }
extension UIView {
    public enum Invalidations {
        public struct Layout: UIViewInvalidating { public nonisolated init() {}; public func invalidate(view: UIView) { view.setNeedsLayout() } }
        public struct Display: UIViewInvalidating { public nonisolated init() {}; public func invalidate(view: UIView) { view.setNeedsDisplay() } }
        public struct Constraints: UIViewInvalidating { public nonisolated init() {}; public func invalidate(view: UIView) { view.setNeedsUpdateConstraints() } }
        public struct Properties: UIViewInvalidating { public nonisolated init() {}; public func invalidate(view: UIView) { view.setNeedsUpdateProperties() } }
        public struct IntrinsicContentSize: UIViewInvalidating { public nonisolated init() {}; public func invalidate(view: UIView) { view.invalidateIntrinsicContentSize() } }
        /// Only a cell or a header has one; of another view nothing has to be done again.
        public struct Configuration: UIViewInvalidating {
            public nonisolated init() {}
            public func invalidate(view: UIView) {
                switch view {
                case let c as UITableViewCell: c.setNeedsUpdateConfiguration()
                case let c as UICollectionViewCell: c.setNeedsUpdateConfiguration()
                case let c as UITableViewHeaderFooterView: c.setNeedsUpdateConfiguration()
                case let c as UIButton: c.setNeedsUpdateConfiguration()
                default: break
                }
            }
        }
        public struct Tuple<Invalidation1: UIViewInvalidating, Invalidation2: UIViewInvalidating>: UIViewInvalidating {
            let one: Invalidation1, two: Invalidation2
            public nonisolated init(_ a: Invalidation1, _ b: Invalidation2) { (one, two) = (a, b) }
            public func invalidate(view: UIView) { one.invalidate(view: view); two.invalidate(view: view) }
        }
    }
    @propertyWrapper public struct Invalidating<Value: Equatable, InvalidationType: UIViewInvalidating> {
        private var value: Value
        private let what: InvalidationType
        public init(wrappedValue v: Value, _ i: InvalidationType) { (value, what) = (v, i) }
        public init<A, B>(wrappedValue v: Value, _ a: A, _ b: B) where InvalidationType == Invalidations.Tuple<A, B> { (value, what) = (v, .init(a, b)) }
        public init<A, B, C>(wrappedValue v: Value, _ a: A, _ b: B, _ c: C) where InvalidationType == Invalidations.Tuple<Invalidations.Tuple<A, B>, C> { (value, what) = (v, .init(.init(a, b), c)) }
        public init<A, B, C, D>(wrappedValue v: Value, _ a: A, _ b: B, _ c: C, _ d: D) where InvalidationType == Invalidations.Tuple<Invalidations.Tuple<A, B>, Invalidations.Tuple<C, D>> { (value, what) = (v, .init(.init(a, b), .init(c, d))) }
        public init<A, B, C, D, E>(wrappedValue v: Value, _ a: A, _ b: B, _ c: C, _ d: D, _ e: E) where InvalidationType == Invalidations.Tuple<Invalidations.Tuple<Invalidations.Tuple<A, B>, Invalidations.Tuple<C, D>>, E> { (value, what) = (v, .init(.init(.init(a, b), .init(c, d)), e)) }
        public init<A, B, C, D, E, F>(wrappedValue v: Value, _ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F) where InvalidationType == Invalidations.Tuple<Invalidations.Tuple<Invalidations.Tuple<A, B>, Invalidations.Tuple<C, D>>, Invalidations.Tuple<E, F>> { (value, what) = (v, .init(.init(.init(a, b), .init(c, d)), .init(e, f))) }
        public init<A, B, C, D, E, F, G>(wrappedValue v: Value, _ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G) where InvalidationType == Invalidations.Tuple<Invalidations.Tuple<Invalidations.Tuple<A, B>, Invalidations.Tuple<C, D>>, Invalidations.Tuple<Invalidations.Tuple<E, F>, G>> { (value, what) = (v, .init(.init(.init(a, b), .init(c, d)), .init(.init(e, f), g))) }
        public init<A, B, C, D, E, F, G, H>(wrappedValue v: Value, _ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G, _ h: H) where InvalidationType == Invalidations.Tuple<Invalidations.Tuple<Invalidations.Tuple<A, B>, Invalidations.Tuple<C, D>>, Invalidations.Tuple<Invalidations.Tuple<E, F>, Invalidations.Tuple<G, H>>> { (value, what) = (v, .init(.init(.init(a, b), .init(c, d)), .init(.init(e, f), .init(g, h)))) }
        public init<A, B, C, D, E, F, G, H, I>(wrappedValue v: Value, _ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G, _ h: H, _ i: I) where InvalidationType == Invalidations.Tuple<Invalidations.Tuple<Invalidations.Tuple<Invalidations.Tuple<A, B>, Invalidations.Tuple<C, D>>, Invalidations.Tuple<Invalidations.Tuple<E, F>, Invalidations.Tuple<G, H>>>, I> { (value, what) = (v, .init(.init(.init(.init(a, b), .init(c, d)), .init(.init(e, f), .init(g, h))), i)) }
        public init<A, B, C, D, E, F, G, H, I, J>(wrappedValue v: Value, _ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G, _ h: H, _ i: I, _ j: J) where InvalidationType == Invalidations.Tuple<Invalidations.Tuple<Invalidations.Tuple<Invalidations.Tuple<A, B>, Invalidations.Tuple<C, D>>, Invalidations.Tuple<Invalidations.Tuple<E, F>, Invalidations.Tuple<G, H>>>, Invalidations.Tuple<I, J>> { (value, what) = (v, .init(.init(.init(.init(a, b), .init(c, d)), .init(.init(e, f), .init(g, h))), .init(i, j))) }
        @available(*, unavailable, message: "only a class of views has such a property") public var wrappedValue: Value { get { value } set { value = newValue } }
        public static subscript<Own: UIView>(_enclosingInstance v: Own, wrapped w: ReferenceWritableKeyPath<Own, Value>, storage s: ReferenceWritableKeyPath<Own, Self>) -> Value {
            get { v[keyPath: s].value }
            set {
                guard v[keyPath: s].value != newValue else { return }
                v[keyPath: s].value = newValue
                MainActor.assumeIsolated { v[keyPath: s].what.invalidate(view: v) }
            }
        }
    }
}
extension UIViewInvalidating where Self == UIView.Invalidations.Layout { public nonisolated static var layout: Self { Self() } }
extension UIViewInvalidating where Self == UIView.Invalidations.Display { public nonisolated static var display: Self { Self() } }
extension UIViewInvalidating where Self == UIView.Invalidations.Constraints { public nonisolated static var constraints: Self { Self() } }
extension UIViewInvalidating where Self == UIView.Invalidations.Properties { public nonisolated static var properties: Self { Self() } }
extension UIViewInvalidating where Self == UIView.Invalidations.IntrinsicContentSize { public nonisolated static var intrinsicContentSize: Self { Self() } }
extension UIViewInvalidating where Self == UIView.Invalidations.Configuration { public nonisolated static var configuration: Self { Self() } }
