// `where P == T`: what a parameter is says what the parameters in its parts are
protocol Ps<In, Out> { associatedtype In; associatedtype Out; func go(_ i: In) -> Out }
protocol Pr<In, Out>: Ps {}
protocol Cv<In, Out> { associatedtype In; associatedtype Out; func ap(_ i: In) -> Out }
struct Rest<In: Collection>: Ps where In.SubSequence == In { init() {}; func go(_ i: In) -> In { i } }
extension Rest: Pr where In.SubSequence == In {}
enum Pss { }
extension Pss {
  struct MapC<U: Pr, D: Cv>: Pr where D.In == U.Out { let u: U, d: D; func go(_ i: U.In) -> D.Out { d.ap(u.go(i)) } }
  struct Map<U: Ps, N>: Ps { let u: U, t: (U.Out) -> N; func go(_ i: U.In) -> N { t(u.go(i)) } }
}
extension Ps {
  @_disfavoredOverload func map<N>(_ t: @escaping (Out) -> N) -> Pss.Map<Self, N> { .init(u: self, t: t) }
  func map<C>(_ c: C) -> Pss.MapC<Self, C> { .init(u: self, d: c) }
}
@resultBuilder enum Pb<I> {
  static func buildBlock<P: Ps>(_ p: P) -> P where P.In == I { p }
  static func buildExpression<P: Ps>(_ p: P) -> P where P.In == I { p }
}
@resultBuilder enum Ob<I, O> {
  static func buildBlock<P: Ps>(_ p: P) -> P where P.In == I, P.Out == O { p }
  static func buildExpression<P: Ps>(_ p: P) -> P where P.In == I { p }
}
struct Parse<In, Out, P: Ps<In, Out>>: Ps {
  let p: P
  init(input: In.Type = In.self, @Pb<In> with b: () -> P) { p = b() }
  @_disfavoredOverload init(input: In.Type = In.self, output: Out.Type = Out.self, @Ob<In, Out> with b: () -> P) { p = b() }
  init<U>(input: In.Type = In.self, _ t: @escaping (U.Out) -> Out, @Pb<In> with b: () -> U) where P == Pss.Map<U, Out> { p = b().map(t) }
  init<D, U>(input: In.Type = In.self, _ c: D, @Ob<In, D.In> with b: () -> U) where P == Pss.MapC<U, D> { p = b().map(c) }
  func go(_ i: In) -> Out { p.go(i) }
}
extension Parse {
  init<D>(_ c: D) where P == Pss.MapC<Rest<D.In>, D> { self.init { Rest().map(c) } }
}
struct Len: Cv { func ap(_ i: Substring) -> Int { i.count } }
print(Parse(Len()).go("abcd"[...]))
