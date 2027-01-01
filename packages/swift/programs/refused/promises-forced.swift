// `!`, `?` and what is thrown, in what is asked for and in the answer
protocol P1 { func o() -> Int? }
struct A1: P1 { func o() -> Int! { 1 } } // refused
protocol P2 { func p(_ x: Int?) }
struct A2: P2 { func p(_ x: Int!) {} } // refused
protocol P3 { var q: Int? { get } }
struct A3: P3 { var q: Int! { 1 } } // refused
protocol P4 { func r(_ x: Int!) }
struct A4: P4 { func r(_ x: Int?) {} } // refused
protocol P5 { func t() -> Int!  }
struct A5: P5 { func t() -> Int? { 1 } } // refused
protocol P6 { var q: Int! { get } }
struct A6: P6 { var q: Int? } // refused
struct A7: P6 { var q: Int! }
protocol P8 { init!(a: Int); init?(b: Int); init(c: Int) }
struct A8: P8 { init?(a: Int) {}; init!(b: Int) {}; init!(c: Int) {} }
protocol P9 { init(c: Int) }
struct A9: P9 { init!(c: Int) {} }
protocol PA { init?(c: Int) }
struct AA: PA { init!(c: Int) {} }
protocol PB { init!(c: Int) }
struct AB: PB { init?(c: Int) {} }
protocol PC { func g(_ f: () -> Void) async; func h() throws(E) ; var z: Int { get throws } }
struct E: Error {}
struct AC: PC { func g(_ f: () -> Void) {}; func h() throws(E) {}; var z: Int { get throws { 1 } } }
struct AD: PC { func g(_ f: () -> Void) async {}; func h() throws {}; var z: Int { get throws { 1 } } } // refused
struct AE: PC { func g(_ f: () -> Void) async {}; func h() {}; var z: Int { get async throws { 1 } } } // refused
