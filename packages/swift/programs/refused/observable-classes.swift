// What `@Observable` is for
import Observation
@Observable final class A { var a = 1, b = 2 } // refused
@Observable final class B { let a = 1, b = 2 }
@Observable final class C { @ObservationIgnored var a = 1, b = 2 } // refused
@Observable final class E { var a: Int, b: Int; init() { a = 1; b = 2 } } // refused
@Observable final class F { private var a = 1, b = 2 } // refused
@Observable final class G { var (a, b) = (1, 2) }
@Observable final class H { lazy var a = 1 } // refused
@Observable final class I { var a = 1 { didSet {} } }
@Observable final class J { var a: Int { 1 }, b: Int { 2 } } // refused
@Observable final class K { weak var a: K? }
@Observable final class L { @ObservationIgnored lazy var a = 1 }
@Observable struct M { var a = 1 } // refused
@Observable final class N { class var a: Int { 1 }; var b = 1 }
@Observable enum O { case a }
@Observable final class P { let (a, b) = (1, 2) }
@Observable final class Q { @ObservationIgnored var (a, b) = (1, 2) } // refused
@Observable class R { var a = 1 }
@Observable final class S: R { var b = 1 }
@Observable final class T { unowned var a: R; init(_ r: R) { a = r } }
@Observable actor U { var a = 1 } // refused
