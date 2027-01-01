class V { var isHidden: Bool { get { hid } set { hid = newValue } }; var hid = false; init(frame: Int) {}; convenience init() { self.init(frame: 0) } }
class W: V {
    var root: Int? { didSet { print("root") } }
    override init(frame: Int) { super.init(frame: frame); isHidden = true }
    override var isHidden: Bool { didSet { guard oldValue != isHidden else { return }; print("now", isHidden) } }
}
let w = W(frame: 1); print(w.isHidden); w.isHidden = false; w.isHidden = false
final class Cell<T> { var value: T; init(_ v: T) { value = v } }
struct B<T> { let get: () -> T, set: (T) -> Void }
struct S<T> { var own: Cell<T>; init(_ v: T) { own = Cell(v) }; var projected: B<T> { B(get: { [own] in own.value }, set: { [own] in own.value = $0 }) } }
let st = S(4); let b = st.projected; b.set(5); print(b.get(), st.own.value)
