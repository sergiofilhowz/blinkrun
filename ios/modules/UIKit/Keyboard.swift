@_spi(Modules) import Foundation
import CoreGraphics
@_spi(Modules) import QuartzCore

// The keyboard: a window over all others, there while something that takes text (or has an input view of its own) has the focus.
// Its keys write by the same way as those of a real keyboard. What an iPhone would guess of the next word isn't guessed here.

@_spi(Modules) @MainActor public enum Keyboard {
    /// Whether keys show on the glass. Whoever has a keyboard of plastic switches them off; what an app puts over them stays.
    static var isPassedBy = false
    /// The keys are those of the other keyboard.
    static var isAway: Bool { stand.keys.isAway }
    public static var isOn = ProcessInfo.processInfo.environment["BLINKRUN_IOS_KEYS"] != "off" { didSet { if oldValue != isOn { update() } } }
    /// Over all other windows, while there is something in it.
    public private(set) static var window: UIWindow?
    /// What the app has over the keys
    static var over: UIView? { stand.over }
    /// Where they are, with that
    static var place: CGRect? { room?.offsetBy(dx: 0, dy: pull) }
    /// Where it begins in a window, with what the app has over the keys. (While a finger pulls them it is the keys themselves that Apple's guide tells of.)
    public static func top(in w: UIWindow?) -> CGFloat { let end = w?.bounds.maxY ?? .infinity; return isThere ? min(room!.minY + (pull > 0 ? pull + (stand.over?.frame.height ?? 0) : 0), end) : end }
    /// The next letter is a large one, as a text begins or a sentence does: also one that a real keyboard has.
    static var writesLarge: Bool { stand.keys.writesLarge }
    public static func looks() { stand.keys.look() }
    /// Whoever had the focus may be gone with its window.
    public static var isThere: Bool { room != nil && holder != nil && at?.isHidden == false && at?.first === holder || lingers && room != nil }
    private static var room: CGRect?, turn = 0
    /// Whether what it leaves room for goes along with it, instead of being elsewhere at once.
    public private(set) static var sways = false
    private static weak var holder: UIResponder?
    private static let stand = Stand()
    /// The window that got it last.
    static weak var at: UIWindow?
    /// The focus goes from one to the other: nothing is to be hidden in between.
    static var moves = 0 { didSet { if moves == 0 { update() } } }

    /// Under the screen for as long as a menu has lifted something: who has the focus keeps it, and nobody is told. (The last is a guess.)
    static var ducks = false { didSet {
        guard ducks != oldValue, let r = room else { return }
        stand.frame.origin.y = ducks ? r.height : 0
        if UIView.areAnimationsEnabled { Swing.keys.move(stand.layer, "position", CGPoint(x: 0, y: ducks ? -r.height : r.height), CGPoint.zero, adds: true) }
    } }

    /// Looks again at who has the focus and what he wants.
    static func update(again: Bool = false) {
        guard moves == 0 else { return }
        let first = (at?.isHidden == false ? at?.first : nil) ?? UIWindow.seen.reversed().lazy.compactMap(\.first).first
        guard again || first !== holder || first != nil, !isLeft, !sinks || first !== holder else { return }
        (sinks, pull, hasPulled, lingers) = (false, 0, false, false)
        let goesOn = first != nil && first !== holder
        holder = first
        defer { if goesOn { (first as? UIView)?.nearest(UITableView.self)?.keysCame() }; UITextInteraction.look() }
        let own = first?.inputView ?? first?.inputViewController?.view, giver = first.flatMap { r in sequence(first: r, next: \.next).first { $0.inputAccessoryView != nil || $0.inputAccessoryViewController != nil } }, over = giver?.inputAccessoryView ?? giver?.inputAccessoryViewController?.view
        // Text that is only read can be chosen, and asks for no keys.
        let takes = (first as? UITextView)?.isEditable == false ? nil : first as? any UIKeyInput
        (takes as? any UITextInput)?.inputDelegate = stand.ears
        let whole = UIScreen.main.bounds
        guard let first, takes != nil || own != nil || over != nil else { if room != nil { go(to: nil, from: whole) }; return }
        if takes != nil || own != nil { stand.sinks = false } else if hasKeys, !stand.keys.isHidden, UIView.areAnimationsEnabled { stand.sinks = true }
        if !stand.sinks { stand.keys.ask(isOn && own == nil ? takes : nil, in: first.textInputMode?.primaryLanguage) }
        stand.fill(own: own, over: over, of: giver)
        let w = ready()
        let dark: UIUserInterfaceStyle = switch takes?.keyboardAppearance { case .dark: .dark; case .light: .light; default: (first as? UIView)?.traitCollection.userInterfaceStyle ?? .unspecified }
        if w.overrideUserInterfaceStyle != dark { w.overrideUserInterfaceStyle = dark }
        stand.frame = whole
        let high = stand.place()
        if ducks { stand.frame.origin.y = high }
        if high > 0 { go(to: CGRect(x: 0, y: whole.maxY - high, width: whole.width, height: high), from: whole, keys: own != nil || takes != nil && isOn, other: goesOn) } else if room != nil { go(to: nil, from: whole) }
    }
    /// One lets the focus go. Who has the bar over the keys takes it then, whether the field was in that bar or in himself, so that it stays.
    static func left(by r: UIResponder, _ goes: () -> Void) {
        guard moves == 0, stand.over != nil, let giver = stand.giver, giver !== r, giver !== stand.over, giver.canBecomeFirstResponder else { return goes() }
        moves += 1
        goes()
        // A field says first that it ended.
        if r is UITextField { then = giver; return }
        giver.becomeFirstResponder()
        moves -= 1
    }
    private static var then: UIResponder?
    static func gives() { if let r = then { then = nil; r.becomeFirstResponder(); moves -= 1 } }
    private static var isLate = false
    /// The bar over the keys says that it is higher or lower now.
    static func grew(_ v: UIView) {
        guard window != nil, stand.over === v, !isLate else { return }
        isLate = true
        DispatchQueue.main.async { isLate = false; update(again: true) }
    }
    /// A bar that has the field in it that is to get the focus stands there already before it has it.
    static func lends(_ bar: UIView) {
        if window == nil || bar.window == nil { let w = ready(); stand.fill(own: nil, over: bar); w.isHidden = false }
    }
    private static func ready() -> UIWindow { window ?? { Shells.hasEffects = true; let w = Glass(frame: UIScreen.main.bounds); w.windowLevel = UIWindow.Level(10_000_000); w.addSubview(stand); window = w; return w }() }
    private static var hasKeys = false
    /// How long it is on its way
    static let long = 0.3833
    /// What is changed while this is told goes as the keys do, whatever it asks for itself.
    /// A bar without keys comes without a word, and to one that stays when they go they are hidden. Who gets them from another one is told that they come.
    private static func go(to r: CGRect?, from whole: CGRect, keys: Bool = false, other: Bool = false) {
        let was = room, had = hasKeys
        hasKeys = keys
        guard was != r || other && keys && had else { return }
        // Keys that only turn into others are there at once. The bar over them goes down and up with them where it stays.
        let isBars = was != nil && r != nil && had != keys, comes = (was == nil) != (r == nil) || isBars, moves = comes && UIView.areAnimationsEnabled && UIWindow.seen.contains { $0 !== window && !$0.isHidden }
        let below = CGRect(x: 0, y: whole.maxY, width: whole.width, height: had ? (r ?? was)?.height ?? 0 : 0), isSilent = !keys && !had && r != nil
        let info: [AnyHashable: Any] = [
            UIResponder.keyboardFrameBeginUserInfoKey: NSValue(cgRect: r == nil && !had ? below : was ?? (keys && stand.over != nil ? CGRect(x: 0, y: whole.maxY - stand.lone, width: whole.width, height: stand.lone) : .zero)), UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: r ?? below),
            UIResponder.keyboardAnimationDurationUserInfoKey: NSNumber(value: comes ? long : 0), UIResponder.keyboardAnimationCurveUserInfoKey: NSNumber(value: 7), UIResponder.keyboardIsLocalUserInfoKey: NSNumber(value: true),
        ]
        func tell(_ n: Notification.Name) { if !isSilent { NotificationCenter.default.post(name: n, object: UIScreen.main, userInfo: info) } }
        func will() { along(moves) {
            tell(UIResponder.keyboardWillChangeFrameNotification)
            tell(keys ? UIResponder.keyboardWillShowNotification : UIResponder.keyboardWillHideNotification)
        } }
        room = r
        // Who takes the focus hears of it when he is done with that, and at once only when nothing stays.
        let now = turn + 1
        if r == nil { will() } else { DispatchQueue.main.async { if turn == now { will() } } }
        // It comes from under the screen and goes there, and until it is away it is still to be seen.
        turn += 1
        sways = moves
        if r != nil {
            window?.isHidden = false
            if isBars, !sways, stand.sinks { gone(stays: true) }
            if isBars, sways {
                let s = Swing.keys, mine = turn
                s.move(stand.layer, "position", CGPoint(x: 0, y: r!.height - was!.height), CGPoint.zero, adds: true)
                if stand.sinks { s.after { if turn == mine { gone(stays: true) } } }
            }
            if was == nil, sways { Swing.keys.move(stand.layer, "position", CGPoint(x: 0, y: r!.height), CGPoint.zero, adds: true) }
        } else {
            let mine = turn, s = Swing.keys
            func away() { guard turn == mine else { return }; window?.isHidden = true; stand.fill(own: nil, over: nil); stand.keys.ask(nil) }
            if sways { s.move(stand.layer, "position", CGPoint.zero, CGPoint(x: 0, y: was!.height), adds: true); s.after(away) } else { away() }
        }
        along(moves, tellsAll)
        let mine = turn
        func ends() {
            guard turn == mine else { return }
            tell(UIResponder.keyboardDidChangeFrameNotification)
            tell(keys ? UIResponder.keyboardDidShowNotification : UIResponder.keyboardDidHideNotification)
        }
        if moves { Frame.after(long, ends) } else { DispatchQueue.main.async { ends() } }
    }

    // MARK: A finger that pulls them down

    /// How far down it has them, by how much it is over their edge itself, and whether it went down at last
    private static var pull: CGFloat = 0, reach: CGFloat = 0, falls = false, hasPulled = false
    /// They are on their way out with somebody having the focus still.
    private static var sinks = false
    /// The room of the bar over them stays so long when all are gone.
    private static var lingers = false
    public static var isPulled: Bool { pull > 0 }
    private static func tellsAll() { for w in UIWindow.seen where w !== window { w.keyboardMoved() } }
    private static func below(_ y: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: 0, y: y, width: UIScreen.main.bounds.width, height: h) }
    private enum Word { case will, did, shows, shown }
    private static func tell(_ w: Word, _ a: CGRect, _ b: CGRect, _ long: Double = Self.long) {
        let info: [AnyHashable: Any] = [
            UIResponder.keyboardFrameBeginUserInfoKey: NSValue(cgRect: a), UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: b), UIResponder.keyboardIsLocalUserInfoKey: NSNumber(value: true),
            UIResponder.keyboardAnimationDurationUserInfoKey: NSNumber(value: long), UIResponder.keyboardAnimationCurveUserInfoKey: NSNumber(value: 7),
        ]
        let isNear = w == .will || w == .shows
        for n in [isNear ? UIResponder.keyboardWillChangeFrameNotification : UIResponder.keyboardDidChangeFrameNotification,
                  w == .will ? UIResponder.keyboardWillHideNotification : w == .did ? UIResponder.keyboardDidHideNotification : w == .shows ? UIResponder.keyboardWillShowNotification : UIResponder.keyboardDidShowNotification] {
            NotificationCenter.default.post(name: n, object: UIScreen.main, userInfo: info)
        }
    }

    /// The finger on a list is at `y`: from the bar over the keys on, or from so much over it, they go along under it.
    static func pulled(to y: CGFloat, early: CGFloat) {
        guard isThere, hasKeys, let r = room else { return }
        let to = min(max(0, y + early - r.minY), r.height)
        guard to != pull else { return }
        (falls, reach, pull, hasPulled) = (to > pull, max(0, y - r.minY), to, true)
        stand.frame.origin.y = to
        sways = false
        tellsAll()
    }
    /// The finger is gone. They go on down, the quicker the less there is left of their way, unless it brought them back. (Where it lets them go while it goes up is a guess.)
    static func released(withBar: Bool) {
        defer { (pull, hasPulled) = (0, false) }
        guard hasPulled, isThere, hasKeys, let r = room else { return }
        let end = UIScreen.main.bounds.maxY, mine = turn + 1
        turn = mine
        sways = UIView.areAnimationsEnabled
        guard falls, pull > 0 else {
            UIView.animate(withDuration: long * pull / r.height, delay: 0, options: .curveEaseInOut) { pull = 0; stand.frame.origin.y = 0; tellsAll(); tell(.shows, below(end, r.height), r) }
            return DispatchQueue.main.async { if turn == mine { tell(.shown, below(end, r.height), r) } }
        }
        // The bar over them stays where somebody has it who isn't the one that writes.
        let low = withBar ? 0 : stand.lone, stays = low > 0 && stand.giver.map { $0 !== holder && $0 !== stand.over && $0.canBecomeFirstResponder } == true
        let long = Self.long * min(1, reach / max(1, r.height - low)), none = below(end, 0), strip = below(end - low, low)
        sinks = true
        hasKeys = false
        room = low > 0 ? strip : nil
        UIView.animate(withDuration: long, delay: 0, options: .curveEaseInOut) {
            pull = 0
            tell(.will, r, below(end - low, r.height))
            stand.frame.origin.y = r.height - (stays ? low : 0)
            tellsAll()
        } completion: { _ in if turn == mine { gone(stays: stays) } }
        DispatchQueue.main.async {
            guard turn == mine, sinks else { return }
            if low == 0 {
                // Apple's tells it all once more, and again when the focus is gone. The keys without the row of words over them and what is under them: measured of one keyboard.
                let (a, b) = (below(end, r.height), below(end, max(0, r.height - 95 - (stand.over?.frame.height ?? 0))))
                tell(.will, a, b); tell(.did, a, b)
                if leaves() { tell(.did, a, b) }
            } else if stays {
                tell(.did, none, strip, long); tell(.will, none, strip, long)
                stand.sinks = true
                sinks = false
                holder?.resignFirstResponder()
                tell(.did, none, strip, long)
            } else {
                tell(.did, none, strip, long); tell(.will, none, strip, long)
                along(UIView.areAnimationsEnabled) { tell(.will, none, none) }
                lingers = leaves()
                tell(.did, none, none)
                Frame.after(Self.long) { lingers = false; if turn == mine { room = nil; sways = false; tellsAll(); tell(.did, none, none) } }
            }
        }
    }
    /// With the bar over them they are gone as a finger begins to move: what goes by them is at its place at once. That the keys themselves go as ever is a guess.
    static func drops() {
        guard isThere, hasKeys, let r = room else { _ = at?.first?.resignFirstResponder(); return }
        let end = UIScreen.main.bounds.maxY, mine = turn + 1, a = below(end, r.height)
        (turn, sinks, hasKeys, sways, room) = (mine, true, false, false, nil)
        along(UIView.areAnimationsEnabled) { tell(.will, r, a) }
        stand.frame.origin.y = r.height
        let s = Swing.keys
        if UIView.areAnimationsEnabled { s.move(stand.layer, "position", CGPoint(x: 0, y: -r.height), CGPoint.zero, adds: true); s.after { if turn == mine { gone(stays: false) } } }
        DispatchQueue.main.async {
            guard turn == mine, sinks else { return }
            tell(.will, r, a); tell(.did, r, a)
            if leaves() { tell(.did, r, a) }
            tellsAll()
            if !UIView.areAnimationsEnabled { gone(stays: false) }
        }
    }
    /// Who writes lets the focus go, with nobody hearing more of it. One that keeps it gets the keys back. (A guess.)
    private static func leaves() -> Bool {
        let who = holder
        sinks = false
        holder = nil
        moves += 1
        who?.resignFirstResponder()
        let still = who?.isFirstResponder == true
        if !still { isLeft = true }
        moves -= 1
        isLeft = false
        return !still
    }
    private static var isLeft = false
    private static func along(_ moves: Bool, _ f: @escaping () -> Void) { if moves { Motion(long, 0, [], (555.027, 47.118, 0)).run(f, nil) } else { f() } }
    private static func gone(stays: Bool) {
        stand.sinks = false
        stand.keys.ask(nil)
        if stays { return stand.fill(own: nil, over: stand.over, of: stand.giver) }
        window?.isHidden = true
        stand.fill(own: nil, over: nil)
        stand.frame = UIScreen.main.bounds
    }
}
/// Over all the others, and only there for a finger where the keys are.
private final class Glass: UIWindow {
    override var isSystems: Bool { true }
    /// Nor have the keys one once they are on their way out, or while there is a menu, which a finger next to it sends away and does nothing else.
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { guard Keyboard.isThere, Menus.now?.isAlone != true else { return nil }; let v = super.hitTest(p, with: event); return v === self ? nil : v }
}
/// What stands at the bottom of the keyboard's window: the keys, or the app's own view in their place, and over them what the app wants there.
private final class Stand: UIView {
    let keys = KeysView(), ears = Ears()
    private var own: UIView?
    private(set) var over: UIView?
    /// The keys go down from under a bar that stays, and are to be seen until they are gone.
    var sinks = false
    /// Who wants that there. After a field in it he is asked, as if it stood in his own window.
    private(set) weak var giver: UIResponder?
    override var next: UIResponder? { if let giver, (giver as? UIView)?.isDescendant(of: self) != true { return giver }; return super.next }
    override var part: AskedPart? { AskedPart(nil, subviews.filter { $0 !== over }) }
    init() { super.init(frame: .zero); ears.keys = keys; autoresizesSubviews = false }
    required init?(coder: NSCoder) { unready() }
    func fill(own: UIView?, over: UIView?, of giver: UIResponder? = nil) {
        self.giver = giver
        func change(_ was: UIView?, _ now: UIView?) { guard was !== now else { return }; if was?.superview === self { was?.removeFromSuperview() }; if let now { addSubview(now) } }
        change(self.own, own)
        change(self.over, over)
        (self.own, self.over) = (own, over)
        if keys.superview == nil { addSubview(keys) }
        keys.isHidden = own != nil || keys.input == nil && !sinks
    }
    private func high(_ v: UIView) -> CGFloat {
        let s = v.intrinsicContentSize.height
        // One that says that its height may change is as high as what is in it, whatever it was made with.
        if v.autoresizingMask.contains(.flexibleHeight) || !v.translatesAutoresizingMaskIntoConstraints { let fit = v.constraints.isEmpty ? s : max(s, v.systemLayoutSizeFitting(CGSize(width: bounds.width, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height); if fit > 0 { return fit } }
        return v.constraints.isEmpty && s > 0 && v.frame.height == 0 ? s : v.frame.height > 0 ? v.frame.height : v.systemLayoutSizeFitting(CGSize(width: bounds.width, height: 0)).height
    }
    /// What the app has over the keys is told where the phone's corners and the line that leads home are.
    override func handed(to v: UIView) -> UIEdgeInsets? { v === over ? Phone.current.safeArea : super.handed(to: v) }
    /// How high the app's bar over the keys is when they are gone.
    var lone: CGFloat {
        guard let over else { return 0 }
        let was = over.frame
        defer { over.frame = was }
        over.frame.origin.y = frame.maxY - was.height - frame.minY
        return high(over)
    }
    /// Puts all in its place and says how high it is.
    func place() -> CGFloat {
        var y = bounds.maxY
        if let own { let h = high(own); y -= h; own.frame = CGRect(x: 0, y: y, width: bounds.width, height: h) }
        else if sinks { keys.frame.origin.y = y }
        else if keys.input != nil { let h = keys.high; y -= h; keys.frame = CGRect(x: 0, y: y, width: bounds.width, height: h) }
        if let over {
            let alone = y == bounds.maxY
            // Alone it goes down to the edge, over the line that leads home, and one that says where it is clear of that is higher by it.
            if alone || over.safeAreaInsets.bottom > 0 { over.frame = CGRect(x: 0, y: y - over.frame.height, width: bounds.width, height: over.frame.height) }
            let h = high(over)
            y -= h
            over.frame = CGRect(x: 0, y: y, width: bounds.width, height: h)
        }
        return bounds.maxY - y
    }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { let v = super.hitTest(p, with: event); return v === self ? nil : v }
}
/// What is written into and isn't text of the app's, as a page of the web: what stands before the caret is all that the keys have to know. It says itself, by
/// `Keyboard.looks()`, when that is another.
@_spi(Modules) @MainActor public protocol WrittenElsewhere: UIKeyInput { var before: String { get } }
/// Hears when the text or the caret is another, for the letters to be large or small.
private final class Ears: UITextInputDelegate {
    weak var keys: KeysView?
    func selectionWillChange(_ i: (any UITextInput)?) {}
    func textWillChange(_ i: (any UITextInput)?) {}
    func selectionDidChange(_ i: (any UITextInput)?) { keys?.look(); UITextInteraction.look() }
    func textDidChange(_ i: (any UITextInput)?) { keys?.look(); UITextInteraction.look() }
}

// MARK: The keys

final class KeysView: UIView {
    enum Plane { case letters, signs, more }
    enum Shift { case off, once, locked }
    enum Does: Equatable { case write(String), marks, shift, delete, plane(Plane), enter, space, emoji, globe, talk, word(Int) }
    struct Key { var r: CGRect, does: Does, label = "", under = "", font: CGFloat = 22, plain = false }
    private(set) weak var input: (any UIKeyInput)?
    private var plane = Plane.letters, shift = Shift.off, all: [Key] = [], down: Does?, shifted = 0.0, spaced = 0.0, again: Timer?, wait: Timer?, finger = CGPoint.zero
    init() { super.init(frame: .zero); isMultipleTouchEnabled = true }
    required init?(coder: NSCoder) { unready() }

    // What the field wants.
    private var kind: UIKeyboardType { input?.keyboardType ?? .default }
    private var isPad: Bool { [.numberPad, .decimalPad, .phonePad, .asciiCapableNumberPad].contains(kind) }
    private var isSecret: Bool { input?.isSecureTextEntry == true }
    /// A name or a password: one says so, or is hidden, or has a hidden one right after it, in the same row if it is in a list.
    private var isLogin: Bool {
        if isSecret || input?.textContentType.map({ [.username, .password, .newPassword].contains($0) }) == true { return true }
        guard let v = input as? UITextField, (v.superview as? UIScrollView)?.isRows != true, let all = v.superview?.subviews.compactMap({ $0 as? UITextField }), let i = all.firstIndex(of: v) else { return false }
        return i + 1 < all.count && all[i + 1].isSecureTextEntry
    }
    /// Words are guessed over the keys, or nothing: a field that wants no correction keeps the row, and one for plain letters or whose words aren't looked at either has none.
    private var hasRow: Bool { !isPad && Menus.list == nil && !(input?.autocorrectionType == .no && (kind == .asciiCapable || input?.spellCheckingType == .no)) }
    var high: CGFloat { lies ? isPad ? 171 : hasRow ? 224 : 182 : isPad ? 302 : (hasRow ? 328 : 301) + (tongue.rows.count > 3 ? 5 : 0) }
    /// The phone lies on its side: the keys are wide and low.
    private var lies: Bool { Phone.current.isLying }

    func ask(_ i: (any UIKeyInput)?, in language: String? = nil) {
        // Who has the focus may want the keys of a language.
        if let language, KeyTongue.own.isPair, language != "emoji" { isAway = language == KeyTongue.modes[1] }
        if i !== input || i == nil { input = i; plane = kind == .numbersAndPunctuation ? .signs : .letters; if shift == .locked { shift = .off } }
        letGo()
        look()
    }
    var writesLarge: Bool { (input is any UITextInput || input is any WrittenElsewhere) && shift == .once }
    private var before: String {
        if let i = input as? any WrittenElsewhere { return i.before }
        guard let i = input as? any UITextInput, let r = i.selectedTextRange, let t = i.textRange(from: i.beginningOfDocument, to: r.start) else { return "" }
        return i.text(in: t) ?? ""
    }
    /// The next letter is large at the start of the text, of a sentence or of a word, as the field wants.
    func look() {
        defer { setNeedsLayout(); setNeedsDisplay() }
        guard shift != .locked, !Keyboard.isPassedBy, let input else { return }
        let s = before, end = s.last { $0 != " " }
        switch isLogin ? .none : input.autocapitalizationType {
        case .none: shift = .off
        case .allCharacters: shift = .once
        case .words: shift = s.isEmpty || s.last!.isWhitespace ? .once : .off
        case .sentences: shift = s.isEmpty || s.last!.isNewline || s.last == " " && end.map { ".!?\n".contains($0) } ?? true ? .once : .off
        }
    }
    /// The globe went to the other keyboard.
    private(set) var isAway = false
    /// What is only for plain letters has the English keys.
    private var isPlain: Bool { isSecret || kind == .asciiCapable || kind == .asciiCapableNumberPad }
    private var tongue: KeyTongue { isAway || isPlain ? .second : .own }
    /// What a key is called: those of the English keyboard are so in English.
    private func word(_ s: String) -> String { tongue.isEnglish ? s : String(system: s) }
    /// A word that is being written stands between these over the keys, and where it begins from the right in the last third.
    private var quotes: (String, String) { tongue.turns ? ("\"", "\"") : ("\u{201C}", "\u{201D}") }
    /// The words over the keys. An iPhone guesses the next one out of what was written before; here there are only those of an empty field, and the one that is being written.
    private var words: [String] {
        guard hasRow, !isLogin, input?.autocorrectionType != .no else { return ["", "", ""] }
        let s = before
        if s.isEmpty { return tongue.isEnglish && !(input is UISearchTextField) ? ["I", "The", "I\u{2019}m"] : ["", "", ""] }
        guard let last = s.split(whereSeparator: \.isWhitespace).last, s.last?.isWhitespace == false else { return ["", "", ""] }
        let one = quotes.0 + last + quotes.1
        return tongue.turns ? ["", "", one] : [one, "", ""]
    }

    // A key that is held down: its letter larger over it, and after a while the letters like it to choose from, as an iPhone's English keyboard has them.
    private struct Held { let key: Key; var rows: [[String]] = [], row = 0, at = 0, open = false }
    private static let kin: [String: [[String]]] = [
        "a": [["\u{E6}", "\u{E3}", "\u{E5}", "\u{101}", "\u{103}", "\u{105}"], ["a", "\u{E0}", "\u{E1}", "\u{E2}", "\u{E4}", "\u{1CE}"]], "c": [["c", "\u{E7}", "\u{107}", "\u{10D}", "\u{10B}"]], "d": [["d", "\u{10F}", "\u{F0}"]],
        "e": [["\u{EB}", "\u{E9}", "e", "\u{E8}", "\u{EA}", "\u{11B}", "\u{1EBD}", "\u{113}", "\u{117}", "\u{119}"]], "g": [["g", "\u{11F}", "\u{121}"]], "h": [["h", "\u{127}"]],
        "i": [["\u{12F}", "\u{131}", "\u{12B}", "\u{129}", "\u{EF}", "\u{ED}", "\u{EC}", "i", "\u{EE}", "\u{1D0}"]], "I": [["\u{12E}", "\u{130}", "\u{12A}", "\u{128}", "\u{CF}", "\u{CD}", "\u{CC}", "I", "\u{CE}", "\u{1CF}"]],
        "k": [["\u{137}", "k"]], "l": [["\u{13E}", "\u{13C}", "\u{142}", "l"]], "n": [["\u{148}", "\u{146}", "\u{144}", "\u{F1}", "n"]],
        "o": [["\u{151}", "\u{14D}", "\u{F5}", "\u{F8}", "\u{153}", "\u{1D2}", "\u{F6}", "\u{F3}", "\u{F2}", "o", "\u{F4}"]], "r": [["r", "\u{159}"]],
        "s": [["s", "\u{DF}", "\u{15F}", "\u{219}", "\u{15B}", "\u{161}"]], "S": [["S", "\u{1E9E}", "\u{15A}", "\u{160}", "\u{15E}", "\u{218}"]], "t": [["t", "\u{21B}", "\u{165}", "\u{FE}"]],
        "u": [["\u{173}", "\u{16F}", "\u{171}", "\u{169}", "\u{FC}", "\u{FA}", "\u{F9}", "u", "\u{FB}", "\u{1D4}", "\u{16B}"]], "w": [["w", "\u{175}"]], "y": [["\u{FF}", "\u{177}", "\u{FD}", "y"]], "z": [["z", "\u{17A}", "\u{17E}", "\u{17C}"]],
        "0": [["\u{B0}", "0"]], "-": [["-", "\u{2013}", "\u{2014}", "\u{2022}"]], "/": [["/", "\\"]], "$": [["\u{20BD}", "\u{A5}", "\u{20AC}", "$", "\u{A2}", "\u{A3}", "\u{20A9}"]], "&": [["&", "\u{A7}"]],
        "\"": [["\u{AB}", "\u{BB}", "\u{201E}", "\u{201C}", "\u{201D}", "\""]], ".": [[".", "\u{2026}"]], "?": [["?", "\u{BF}"]], "!": [["!", "\u{A1}"]], "'": [["`", "\u{2018}", "\u{2019}", "'"]], "%": [["%", "\u{2030}"]], "=": [["\u{2248}", "\u{2260}", "="]],
    ]
    private var stays: Held? { didSet { if (stays == nil) != (oldValue == nil) || stays?.open != oldValue?.open { over.isHidden = stays == nil }; over.setNeedsDisplay() } }
    private lazy var over: HeldView = { let v = HeldView(); v.isUserInteractionEnabled = false; v.isOpaque = false; v.isHidden = true; v.keys = self; addSubview(v); return v }()
    /// The space bar held long moves the caret instead: where the finger and the caret were.
    private var pad: (finger: CGPoint, caret: CGPoint)?

    /// The finger is on another key, or on none.
    private func hold(_ k: Key?) {
        wait?.invalidate()
        guard !isPad, let k, !k.plain, case .write(let s) = k.does, s.count == 1 else { stays = nil; if k?.does == .space, let i = input as? any UITextInput { wait = Timer.inAnyMode(withTimeInterval: 0.5, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.glide(i) } } }; return }
        var rows = tongue.kin[s] ?? Self.kin[s] ?? []
        if rows.isEmpty, let like = Self.kin[s.lowercased()] { rows = like.map { $0.map { $0.uppercased() } } }
        stays = Held(key: k, rows: rows)
        if !rows.isEmpty { wait = Timer.inAnyMode(withTimeInterval: 0.5, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.open() } } }
    }
    private func open() {
        guard var h = stays, case .write(let s) = h.key.does else { return }
        h.open = true
        h.row = h.rows.count - 1
        h.at = h.rows[h.row].firstIndex(of: s) ?? 0
        stays = h
    }
    /// The strip of a held key, and how far its letters are from one another. The key's own letter is over it, as far as the screen lets it.
    private func strip(_ h: Held) -> (r: CGRect, step: CGFloat) {
        let row = h.rows[h.rows.count - 1], n = CGFloat(row.count), step = min(h.key.r.width > 40 ? 53 : h.key.r.width + 4.17, (bounds.width - 20) / n), high = CGFloat(h.rows.count - 1) * 68 + 67
        var own = 0
        if case .write(let s) = h.key.does { own = row.firstIndex(of: s) ?? 0 }
        let wide = n * step + 20, room = bounds.width - wide, ideal = h.key.r.midX - 10 - (CGFloat(own) + 0.5) * step
        // One that hardly fits is at the other edge than the one it would go over.
        let x = ideal < 0 ? n == 10 ? room : 0 : ideal > room ? n == 10 ? 0 : room : ideal
        return (CGRect(x: x, y: h.key.r.minY - 3.67 - high, width: wide, height: high), step)
    }
    private func slide(to p: CGPoint) {
        guard var h = stays else { return }
        let (r, step) = strip(h)
        h.row = h.rows.count > 1 && p.y < r.maxY - 67.5 ? 0 : h.rows.count - 1
        h.at = min(max(Int(((p.x - r.minX - 10) / step).rounded(.down)), 0), h.rows[h.row].count - 1)
        stays = h
    }
    private func glide(_ i: any UITextInput) {
        guard down == .space, let r = i.selectedTextRange else { return }
        let c = i.caretRect(for: r.end)
        pad = (finger, CGPoint(x: c.midX, y: c.midY))
        setNeedsDisplay()
    }
    private func glide(to p: CGPoint) {
        guard let pad, let i = input as? any UITextInput, let at = i.closestPosition(to: CGPoint(x: pad.caret.x + p.x - pad.finger.x, y: pad.caret.y + p.y - pad.finger.y)) else { return }
        i.selectedTextRange = i.textRange(from: at, to: at)
    }
    fileprivate func paintHeld(into list: DisplayList) {
        guard let h = stays else { return }
        let dark = traitCollection.userInterfaceStyle == .dark, ink = CGColor(gray: dark ? 1 : 0, alpha: 1)
        func ground(_ r: CGRect, _ round: CGFloat) {
            let s = Outline.rounded(r, [round, round, round, round], smooth: true)
            list.shadow(s, CGSize(width: 0, height: 5), sigma: 16, CGColor(gray: 0, alpha: 0.08))
            list.fill(s, dark ? .linear([(CGColor(gray: 51.0 / 255, alpha: 1), 0), (CGColor(gray: 84.0 / 255, alpha: 1), 1)], r.origin, CGPoint(x: r.minX, y: r.maxY)) : .color(CGColor(gray: 1, alpha: 1)))
        }
        func put(_ s: String, _ size: CGFloat, _ x: CGFloat, _ base: CGFloat) {
            let f = UIFont.systemFont(ofSize: size), a = NSAttributedString(string: s, attributes: [.font: f]), l = a.lines(font: f)
            a.write(l, at: CGPoint(x: x - l.size.width / 2, y: base - (l.lines.first?.baseline ?? 0)), font: f, color: ink, into: list)
        }
        let k = h.key.r
        guard h.open else {
            let wide = k.width + 24.33, r = CGRect(x: min(max(k.midX - wide / 2, 0), bounds.width - wide), y: k.minY - 69.33, width: wide, height: 66)
            ground(r, 16)
            return put(h.key.label, h.key.font * 1.5, r.midX, k.minY - 22.8)
        }
        let (r, step) = strip(h)
        ground(r, 22)
        for (n, row) in h.rows.enumerated() {
            let top = r.minY + CGFloat(n) * 67.5
            for (i, s) in row.enumerated() {
                let x = r.minX + 10 + CGFloat(i) * step
                if n == h.row, i == h.at { list.fill(.rounded(CGRect(x: x, y: top + 10, width: step, height: 47), [12, 12, 12, 12], smooth: true), .color(dark ? CGColor(red: 86.0 / 255, green: 86.0 / 255, blue: 89.0 / 255, alpha: 1) : CGColor(red: 228.0 / 255, green: 228.0 / 255, blue: 230.0 / 255, alpha: 1))) }
                put(s, 21, x + step / 2, top + 41)
            }
        }
    }

    // Where they are, in a phone 402 points wide.
    /// What the keys write now, row by row
    private func rows(_ t: KeyTongue) -> [[String]] {
        let all = plane == .signs ? t.numbers : plane == .more ? t.more : shift == .off ? t.rows : t.second ?? t.rows.map { $0.uppercased(with: Locale(identifier: Locale.preferredLanguages.first ?? "en")) }
        // A sign that stands over a letter has a key of its own.
        return all.map { $0.unicodeScalars.map { String($0) } }
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        over.frame = bounds
        let k = lies ? 1 : bounds.width / 402
        func key(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ d: Does, _ l: String = "", under: String = "", font: CGFloat = 22, plain: Bool = false) {
            // Each edge at a px, so that some are one wider.
            let from = (x * k * 3 + 0.01).rounded(lies ? .toNearestOrAwayFromZero : .down) / 3, to = ((x + w) * k * 3 + 0.01).rounded() / 3
            let top = (y * 3).rounded() / 3
            all.append(Key(r: CGRect(x: from, y: top, width: to - from, height: ((y + h) * 3).rounded() / 3 - top), does: d, label: l, under: under, font: font, plain: plain))
        }
        all = []
        if lies { return lay(wide: key) }
        if isPad {
            let letters = isPlain ? [] : tongue.under, x: [CGFloat] = [5, 137.334, 270], wide: [CGFloat] = [125.667, 126, 125.667], y = bounds.height - 278
            for i in 0..<9 { key(x[i % 3], y + CGFloat(i / 3) * 54, wide[i % 3], 48, .write(digit(i + 1)), digit(i + 1), under: letters.isEmpty ? "" : letters[i]) }
            if kind == .decimalPad { let point = digit(0) == "٠" ? "٫" : Locale.current.decimalSeparator ?? "."; key(x[0], y + 162, wide[0], 48, .write(point), point, plain: true) }
            if kind == .phonePad { key(x[0], y + 162, wide[0], 48, .plane(plane == .letters ? .signs : .letters), "+*#", font: 19, plain: true) }
            key(x[1], y + 162, wide[1], 48, .write(digit(0)), digit(0))
            key(x[2], y + 162, wide[2], 48, .delete, plain: true)
            // Digits of another language have the usual ones beside them.
            if !isPlain, KeyTongue.own.numbers[0].first != "1" { key(20, y + 214, 45, 45, .globe, plain: true) }
            return
        }
        let t = tongue, first: CGFloat = 6.667, letters = plane == .letters, count = letters ? t.rows.count : 3
        // Four rows of letters are lower each, and the keyboard is a little higher.
        let down: CGFloat = count > 3 ? 43.1667 : 54, high: CGFloat = count > 3 ? down - 6 : 43, y = bounds.height - (count > 3 ? 281 : 276)
        func line(_ all: [String], _ x: CGFloat, _ row: Int, step: CGFloat = 39.5, font: CGFloat = 22) { for (i, c) in all.enumerated() { key(x + CGFloat(i) * step, y + CGFloat(row) * down, step - (step > 50 ? 6 : 6.166), high, .write(c), Self.shows(c), font: font) } }
        let lines = rows(t), last = y + CGFloat(count - 1) * down
        if letters {
            let step = 395 / CGFloat(t.wide), beside = t.side ?? step - 6.166
            for (i, s) in lines.enumerated() { line(s, first + (t.starts?[i] ?? CGFloat(t.wide - s.count) / 2) * step, i, step: step, font: shift != .off && t.second == nil ? 22 : t.size) }
            if t.shifts { key(first, last, beside, high, .shift) }
            key(350 + 45.334 - beside, y + CGFloat(t.erases ?? count - 1) * down, beside + 0.333, high, .delete)
        } else {
            for (i, s) in lines.enumerated() { if i < 2 { line(s, first, i) } else { line(s, 65.667, i, step: 55.334) } }
            key(first, last, 45.334, 43, .plane(plane == .signs ? .more : .signs), plane == .signs ? "#+=" : t.digits, font: plane == .signs ? 12 : 16)
            key(350, last, 45.667, 43, .delete)
        }
        let low = y + CGFloat(count) * down, back = letters ? t.digits : t.letters
        // Beside another keyboard there is a key for emoji, as the globe is where that is else.
        let isShort = t.isPair && !isPlain && kind != .numbersAndPunctuation
        key(first, low, isShort ? 43.333 : 92.667, high, .plane(letters ? .signs : .letters), back, font: 18)
        if isShort { key(56, low, 43.333, high, .emoji) }
        let own = letters ? kind : .default, signs = letters ? t.marks : nil
        func marks(_ x: CGFloat) { if let signs { key(x, low, 43.333, high, .marks, signs) } }
        switch own {
        case .emailAddress: key(105.334, low, signs == nil ? 92.667 : 43.333, high, .space); marks(154.667); key(204, low, 43.334, high, .write("@"), "@"); key(253.334, low, 43.334, high, .write("."), ".")
        case .URL: key(105.334, low, 59.667, high, .write("."), "."); key(171, low, 60, high, .write("/"), "/"); key(237, low, 59.667, high, .write(".com"), ".com", font: 19)
        case .webSearch: key(105.334, low, signs == nil ? 181.667 : 132.333, high, .space); marks(243.667); key(293, low, 33.334, high, .write("."), ".")
        default: key(105.334, low, signs == nil ? 191.334 : 142, high, .space); marks(253.334)
        }
        if own == .twitter { key(302.667, low, 43.334, high, .write("@"), "@"); key(352, low, 43.667, high, .write("#"), "#", font: 15) }
        else if own == .webSearch { key(332.334, low, 63.334, high, .enter) }
        else { key(302.667, low, 93, high, .enter) }
        if t.isPair, !isPlain { key(20, bounds.height - 62, 45, 45, .globe, plain: true) }
        else if kind != .numbersAndPunctuation, !isPlain { key(20, bounds.height - 62, 45, 45, .emoji, plain: true) }
        if own != .URL || plane != .letters, !isSecret { key(337, bounds.height - 62, 45, 45, .talk, plain: true) }
        for (i, s) in words.enumerated() where !s.isEmpty { key(CGFloat(i) * 134, 0, 134, 48, .word(i), s, font: 17, plain: true) }
    }
    private func digit(_ n: Int) -> String { isPlain || isAway ? "\(n)" : String(Array(KeyTongue.own.numbers[0])[(n + 9) % 10]) }
    /// What a key shows of what it writes
    private static func shows(_ c: String) -> String { c == "'" ? "\u{2019}" : c }

    /// The same keys on a phone that lies on its side. They keep clear of its ends: ten of them in a row between 79 and 79 points.
    private func lay(wide key: (_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ d: Does, _ l: String, _ under: String, _ font: CGFloat, _ plain: Bool) -> Void) {
        let mid = bounds.midX
        if isPad {
            let letters = isPlain ? [] : tongue.under, x = [mid - 212, mid - 68.667, mid + 74.667], wide: CGFloat = 137.333, y = bounds.height - 163
            for i in 0..<9 { key(x[i % 3], y + CGFloat(i / 3) * 40, wide, 34, .write(digit(i + 1)), digit(i + 1), letters.isEmpty ? "" : letters[i], 22, false) }
            if kind == .decimalPad { let point = digit(0) == "٠" ? "٫" : Locale.current.decimalSeparator ?? "."; key(x[0], y + 120, wide, 34, .write(point), point, "", 22, true) }
            if kind == .phonePad { key(x[0], y + 120, wide, 34, .plane(plane == .letters ? .signs : .letters), "+*#", "", 19, true) }
            key(x[1], y + 120, wide, 34, .write(digit(0)), digit(0), "", 22, false)
            return key(x[2], y + 120, wide, 34, .delete, "", "", 22, true)
        }
        // (Of other languages than English this is as on a phone that stands; not measured.)
        let t = tongue, letters = plane == .letters, count = letters ? t.rows.count : 3, step: CGFloat = 72.2, first = mid - 358, end = first + 10 * step - 6
        let down: CGFloat = count > 3 ? 32 : 40, high = down - 8, y = bounds.height - 174
        func line(_ all: [String], _ x: CGFloat, _ row: Int, step: CGFloat = 72.2, font: CGFloat = 20) { for (i, c) in all.enumerated() { key(x + CGFloat(i) * step, y + CGFloat(row) * down, step - 6, high, .write(c), Self.shows(c), "", font, false) } }
        let lines = rows(t), last = y + CGFloat(count - 1) * down
        if letters {
            let step = 722 / CGFloat(t.wide), beside = t.side.map { $0 == 45.334 ? 88 : $0 * 88 / 45.334 } ?? step - 6
            for (i, s) in lines.enumerated() { line(s, first + (t.starts?[i] ?? CGFloat(t.wide - s.count) / 2) * step, i, step: step, font: shift != .off && t.second == nil ? 20 : t.size - 3) }
            if t.shifts { key(first, last, beside, high, .shift, "", "", 22, false) }
            key(end - beside, y + CGFloat(t.erases ?? count - 1) * down, beside, high, .delete, "", "", 22, false)
        } else {
            for (i, s) in lines.enumerated() { if i < 2 { line(s, first, i) } else { line(s, first + 1.5 * step, i, step: step * 1.4) } }
            key(first, last, 88, high, .plane(plane == .signs ? .more : .signs), plane == .signs ? "#+=" : t.digits, "", plane == .signs ? 12 : 16, false)
            key(end - 88, last, 88, high, .delete, "", "", 22, false)
        }
        let low = y + CGFloat(count) * down
        func put(_ at: CGFloat, _ n: CGFloat, _ d: Does, _ l: String = "", font: CGFloat = 20) { key(first + at * step, low, n * step - 6, high, d, l, "", font, false) }
        let isShort = t.isPair && !isPlain && kind != .numbersAndPunctuation
        put(0, isShort ? 1 : 2, .plane(letters ? .signs : .letters), letters ? t.digits : t.letters, font: 16)
        if isShort { put(1, 1, .emoji) }
        let own = letters ? kind : .default, signs = letters ? t.marks : nil
        switch own {
        case .emailAddress: put(2, 4, .space); put(6, 1, .write("@"), "@"); put(7, 1, .write("."), ".")
        case .URL: put(2, 2, .write("."), "."); put(4, 2, .write("/"), "/"); put(6, 2, .write(".com"), ".com", font: 17)
        case .webSearch: put(2, 5, .space); put(7, 1, .write("."), ".")
        default: put(2, signs == nil ? 6 : 5, .space); if let signs { put(7, 1, .marks, signs) }
        }
        if own == .twitter { put(8, 1, .write("@"), "@"); put(9, 1, .write("#"), "#") } else { put(8, 2, .enter) }
        if t.isPair, !isPlain { key(mid - 417, bounds.height - 59, 45, 45, .globe, "", "", 22, true) }
        else if kind != .numbersAndPunctuation, !isPlain { key(mid - 417, bounds.height - 59, 45, 45, .emoji, "", "", 22, true) }
        if own != .URL || plane != .letters, !isSecret { key(mid + 372, bounds.height - 59, 45, 45, .talk, "", "", 22, true) }
        for (i, s) in words.enumerated() where !s.isEmpty { key(mid - 362 + CGFloat(i) * 241.333, 0, 241.333, 48, .word(i), s, "", 17, true) }
    }

    // Fingers.
    private func at(_ p: CGPoint) -> Key? {
        // A finger between two keys is on the nearer one.
        func far(_ r: CGRect) -> CGFloat { hypot(max(r.minX - p.x, 0, p.x - r.maxX), max(r.minY - p.y, 0, p.y - r.maxY)) }
        return all.min { far($0.r) < far($1.r) }.flatMap { far($0.r) < 12 ? $0 : nil }
    }
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) {
        guard Keyboard.isThere, let p = t.first?.location(in: self), let k = at(p) else { return }
        // A second finger comes down before the first is up: the first has written.
        if let now = down, now != .delete { letGo(); press(now) }
        (down, finger) = (k.does, p)
        hold(k)
        setNeedsDisplay()
        if k.does == .delete {
            if let input { Writer.erases(in: input) }
            again = Timer.inAnyMode(withTimeInterval: 0.5, repeats: false) { [weak self] _ in MainActor.assumeIsolated {
                self?.again = Timer.inAnyMode(withTimeInterval: 0.1, repeats: true) { [weak self] _ in MainActor.assumeIsolated { if let input = self?.input { Writer.erases(in: input) } } }
            } }
        }
    }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) {
        guard let was = down, was != .delete, let p = t.first?.location(in: self) else { return }
        finger = p
        if pad != nil { return glide(to: p) }
        if stays?.open == true { return slide(to: p) }
        guard let k = at(p), k.does != was else { return }
        down = k.does == .delete ? nil : k.does
        hold(k.does == .delete ? nil : k)
        setNeedsDisplay()
    }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) {
        var now = pad == nil ? down : nil
        if let h = stays, h.open { now = .write(h.rows[h.row][h.at]) }
        letGo()
        if let now { press(now) }
    }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { letGo() }
    private func letGo() {
        again?.invalidate()
        wait?.invalidate()
        (down, again, wait, pad) = (nil, nil, nil, nil)
        if stays != nil { stays = nil }
        setNeedsDisplay()
    }
    private func press(_ d: Does) {
        guard let input else { return }
        let time = ProcessInfo.processInfo.systemUptime
        switch d {
        case .write(let s):
            Writer.writes(s, in: input)
            if ["'", "’", "׳"].contains(s), plane != .letters { plane = .letters }
        case .delete: break
        case .space:
            // Twice in a row ends the sentence.
            let s = before
            if time - spaced < 0.7, s.hasSuffix(" "), let c = s.dropLast().last, c.isLetter || c.isNumber, input.autocorrectionType != .no { Writer.erases(in: input); Writer.writes(". ", in: input) } else { Writer.writes(" ", in: input) }
            spaced = time
            if kind != .numbersAndPunctuation { plane = .letters }
        case .shift:
            shift = shift == .locked ? .off : shift == .once ? time - shifted < 0.4 ? .locked : .off : .once
            shifted = time
            setNeedsLayout()
            return setNeedsDisplay()
        case .plane(let p): plane = p
        case .enter: if !input.enablesReturnKeyAutomatically || input.hasText { Writer.writes("\n", in: input) }
        case .emoji: unready("the keyboard of emoji")
        case .marks: unready("the signs over Arabic letters")
        case .globe:
            (isAway, plane) = (!isAway, .letters)
            NotificationCenter.default.post(name: UITextInputMode.currentInputModeDidChangeNotification, object: UITextInputMode.now)
        case .talk: unready("writing by voice")
        case .word(let i):
            let s = words[i]
            Writer.writes(s.hasPrefix(quotes.0) ? " " : s + " ", in: input)
        }
        look()
    }
    /// The keys are a keyboard for a test, and what is beside them is not.
    override var part: AskedPart? {
        guard Asked.isOn else { return nil }
        layoutIfNeeded()
        let rows = plane == .letters ? tongue.rows.count : 3
        func piece(_ k: Key, _ kind: Kind, _ label: String, _ name: String? = nil, selected: Bool = false, enabled: Bool = true) -> AskedPiece { AskedPiece(self, kind, label, name: name, cell(k.r), enabled: enabled, selected: selected) }
        // Between keys there is nothing for a finger: each goes on until the next begins.
        let left: CGFloat = isPad ? lies ? 0 : 0.333 : 2, right: CGFloat = isPad ? lies ? 6 : 6.333 : 4, up: CGFloat = isPad ? 0 : 1
        // The button of the voice, under the keys, has words that are empty. It is there twice, or once and off where nothing is dictated.
        func voice(_ r: CGRect, _ enabled: Bool) -> AskedPiece { AskedPiece(self, .button, String(system: "Dictate"), name: "dictation", r, in: [AskedPiece(self, .staticText, "", CGRect(origin: r.origin, size: .zero), isOn: true)], enabled: enabled) }
        let low = CGRect(x: bounds.width - 76.563, y: bounds.height - (lies ? 65.634 : 68.634), width: 68.085, height: 68.735)
        func cell(_ r: CGRect) -> CGRect {
            let next = all.lazy.map(\.r).filter { $0.minY == r.minY && $0.minX > r.minX }.map(\.minX).min()
            let end = next.flatMap { $0 - r.maxX < 8 ? $0 - left : nil } ?? r.maxX + right
            return CGRect(x: r.minX - left, y: r.minY - up, width: end - r.minX + left, height: r.height + (isPad ? 6 : lies ? 8 : r.height < 40 ? 6 : 11))
        }
        var keys: [NSObject] = [], beside: [NSObject] = [], whole = CGRect.null
        for k in all {
            let one: AskedPiece
            switch k.does {
            case .write("&"): one = piece(k, .key, word("ampersand"))
            // From right to left it is said that these stand as they are.
            case .write(let s): one = piece(k, .key, tongue.turns && (s == "(" || s == ")") ? "\u{200E}" + s : s)
            case .marks: one = piece(k, .button, k.label)
            case .shift: one = piece(k, .button, word("shift"), "shift", selected: shift != .off)
            case .delete: one = piece(k, .key, word(isPad ? "Delete" : "delete"), isPad ? nil : "delete")
            case .plane where kind == .phonePad: one = piece(k, .key, tongue.turns ? k.label : "Shift")
            case .plane(let p): one = p == .letters || plane == .letters ? piece(k, .key, word(p == .letters ? "letters" : "numbers"), "more") : piece(k, .button, word(p == .more ? "symbols" : "numbers"), "shift")
            case .enter:
                let name = Self.names[input?.returnKeyType ?? .default] ?? "Return"
                one = piece(k, .button, name == "Return" ? word("return") : (tongue.isEnglish ? name : String(system: name, as: "key")).lowercased(), name == "Next" ? "Next:" : name == "Continue" ? nil : name, enabled: input?.enablesReturnKeyAutomatically != true || input!.hasText)
            case .space: one = piece(k, .key, String(system: "space"), "space")
            case .emoji where !k.plain: one = piece(k, .button, word("Emoji"), "emoji")
            case .globe:
                let r = CGRect(x: 8.477, y: bounds.height - (lies ? 65.301 : 68.301), width: 68.085, height: 68.735)
                beside.insert(AskedPiece(self, .button, String(system: "Next keyboard"), value: isAway ? KeyTongue.name : KeyTongue.isBritish ? "English (UK)" : "English (US)", r, in: [AskedPiece(self, .staticText, "", CGRect(origin: r.origin, size: .zero), isOn: true)]), at: 0)
                continue
            case .emoji:
                let r = CGRect(x: 8.477, y: bounds.height - (lies ? 65.301 : 68.301), width: 68.085, height: 68.735)
                beside.insert(AskedPiece(self, .button, String(system: "Emoji", as: "corner"), r, in: [AskedPiece(self, .staticText, "", CGRect(origin: r.origin, size: .zero), isOn: true)]), at: 0)
                continue
            case .talk: beside += [voice(low, true), voice(low, true)]; continue
            case .word: continue
            }
            whole = whole.union(cell(k.r))
            keys.append(one)
        }
        guard !whole.isNull else { return nil }
        if isSecret || isPad || kind == .URL && plane == .letters { beside.append(voice(low, false)) }
        let top = lies ? CGRect(x: bounds.midX - 362, y: bounds.height - 180, width: 0, height: 0) : CGRect(x: 0, y: whole.minY - 7, width: 0, height: 0)
        func at(_ k: NSObject) -> CGRect { (k as! AskedPiece).part!.frame! }
        keys.sort { let a = at($0), b = at($1); return abs(a.minY - b.minY) < 8 ? a.minX < b.minX : a.minY < b.minY }
        if isPad, kind != .phonePad, kind != .decimalPad, let zero = keys.firstIndex(where: { ($0 as! AskedPiece).accessibilityLabel == digit(0) }) {
            // Nothing is beside the zero, and is a key all the same.
            let r = convert(at(keys[zero]), from: nil), x = lies ? bounds.midX - 212 : 4.667
            keys.insert(AskedPiece(self, .key, "", CGRect(x: x, y: r.minY, width: r.minX - x, height: r.height)), at: zero)
        } else if !isPad {
            // The letters of each of the three rows have something without a size at both their ends.
            var out: [NSObject] = []
            let sides = ["delete", "shift", "symbols", "numbers"].map(word)
            for (i, one) in keys.enumerated() {
                let r = at(one), ends = { (k: NSObject) in k.accessibilityLabel.map { sides.contains($0) } == true }
                // A key that touches is no end.
                func edge(_ n: Int, _ side: (CGRect) -> CGFloat) -> Bool { !keys.indices.contains(n) || abs(at(keys[n]).minY - r.minY) > 8 || side(at(keys[n])) > 1 }
                let third = r.minY < at(keys[0]).minY + CGFloat(rows) * r.height - 1 && !ends(one)
                if third, edge(i - 1, { r.minX - $0.maxX }) { out.append(AskedPiece(self, .key, tongue.turns ? "" : "Padding-Left", top)) }
                out.append(one)
                if third, edge(i + 1, { $0.minX - r.maxX }) { out.append(AskedPiece(self, .key, tongue.turns ? "" : "Padding-Right", top)) }
            }
            keys = out
        }
        let r = lies ? CGRect(x: bounds.midX - 362, y: bounds.height - (isPad ? 171 : 180), width: 724, height: isPad ? 168 : 177) : CGRect(x: 0, y: whole.minY - 7, width: bounds.width, height: whole.height + (isPad ? 11 : 10))
        func box(_ r: CGRect, _ all: [NSObject]) -> NSObject { AskedPiece(self, .other, r, in: all) }
        // The words over the keys are three buttons, whether they say anything or not.
        var guesses: [NSObject] = []
        if hasRow {
            let row = CGRect(x: lies ? bounds.midX - 362 : 0, y: 0, width: lies ? 724 : bounds.width, height: 44), third = row.width / 3
            let all = isLogin ? [AskedPiece(self, .button, String(system: "Passwords"), row.insetBy(dx: 30, dy: 0), in: [AskedPiece(self, .image, nil, name: "kb-autofill-key", CGRect(x: row.midX - 50.5, y: 14, width: 13, height: 23))])]
                : words.enumerated().map { i, s in AskedPiece(self, .button, s, CGRect(x: row.minX + CGFloat(i) * third, y: 0, width: third, height: 44)) }
            let words = { AskedPiece(self, .other, String(system: "Typing Predictions"), row, in: $0) }, scroll = AskedPiece(self, .scrollView, nil, row)
            let parts = Asked.isDeep ? [box(row.insetBy(dx: 0, dy: -600), [scroll]), Shells.deep(2, row, [words([Shells.deep(2, row, all, box)])], box)] : [scroll, words(all)]
            let page = AskedPiece(self, .other, nil, name: "CenterPageView", row, in: parts)
            guesses = [AskedPiece(self, .other, nil, name: "SystemInputAssistantView", row, in: [Asked.isDeep ? box(row, [page]) : page])]
        }
        // What is in the corners is beside the keys on a phone that lies, and under them on one that stands.
        if Asked.isDeep {
            let low = CGRect(x: 0, y: r.minY, width: bounds.width, height: bounds.height - r.minY), back = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height + 1)
            let board = box(r, [AskedPiece(self, .keyboard, r, in: [box(r, [AskedPiece(self, .other, nil, name: "UIKeyboardLayoutStar Preview", r, in: keys)])])]), corners = box(low, beside)
            return AskedPart(.other, guesses + [Shells.deep(3, back, [], box)] + (lies ? [corners, board] : [board, corners]))
        }
        let board = [AskedPiece(self, .keyboard, r, in: [AskedPiece(self, .other, nil, name: "UIKeyboardLayoutStar Preview", r, in: keys)])]
        return AskedPart(.other, guesses + (lies ? beside + board : board + beside))
    }
    /// Each key is heard and found by its name.
    override var accessibilityElements: [Any]? {
        get {
            layoutIfNeeded()
            return all.map { k in
                let e = UIAccessibilityElement(accessibilityContainer: self)
                e.accessibilityFrameInContainerSpace = k.r
                e.accessibilityTraits = .keyboardKey
                e.accessibilityLabel = switch k.does {
                case .write(let s): s
                case .marks: k.label
                case .shift: word("shift")
                case .delete: word("delete")
                case .plane(let p): word(p == .letters ? "letters" : p == .more ? "symbols" : "numbers")
                case .enter: Self.names[input?.returnKeyType ?? .default].map { String(system: $0) } ?? String(system: "Return").lowercased()
                case .space: String(system: "space")
                case .emoji: word("Emoji")
                case .globe: String(system: "Next keyboard")
                case .talk: String(system: "Dictate")
                case .word: k.label
                }
                return e
            }
        }
        set {}
    }
    private static let names: [UIReturnKeyType: String] = [.go: "Go", .google: "Google", .join: "Join", .next: "Next", .route: "Route", .search: "Search", .send: "Send", .yahoo: "Yahoo", .done: "Done", .emergencyCall: "Emergency call", .continue: "Continue"]

    // Pictures.
    /// Keys are drawn along paths, whose corners aren't quite those of layers.
    private static func cap(_ r: CGRect) -> Outline { let p = CGMutablePath(); p.addSmoothRect(r, radii: [8.5, 8.5, 8.5, 8.5]); return .path(p) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let t = traitCollection, dark = t.userInterfaceStyle == .dark, ink = CGColor(gray: dark ? 1 : 0, alpha: 1)
        Looks.keys(into: list, bounds, dark: dark)
        if hasRow {
            let ends: [CGFloat] = lies ? isLogin ? [bounds.midX - 332, bounds.midX + 331] : [bounds.midX - 121.333, bounds.midX + 120] : isLogin ? [30, 371] : [133, 267]
            for x in ends { list.fill(Looks.capsule(CGRect(x: x, y: 13, width: 1, height: 24)), .color(CGColor(gray: dark ? 1 : 0, alpha: dark ? 0.076 : 0.066))) }
        }
        if hasRow, isLogin {
            let c = CGColor(gray: dark ? 1 : 0, alpha: dark ? 0.585 : 0.675), f = UIFont.systemFont(ofSize: 17), s = NSAttributedString(string: String(system: "Passwords"), attributes: [.font: f]), l = s.lines(font: f), x = bounds.midX - 30.33
            s.write(l, at: CGPoint(x: x, y: 31 - (l.lines.first?.baseline ?? 0)), font: f, color: c, into: list)
            KeySign.key.draw(into: list, in: CGRect(x: x - 20.33, y: 14, width: 13.33, height: 23), c)
        }
        // Most keys let through a little of the colour that they lie on.
        func isGround(_ k: Key) -> Bool { !k.plain && pad == nil && k.does != down && (k.does != .enter || (!isBlue && isOn)) }
        let caps = CGMutablePath()
        for k in all where isGround(k) { caps.addSmoothRect(k.r, radii: [8.5, 8.5, 8.5, 8.5]) }
        if !caps.isEmpty { list.backdrop([.tone(dark ? ListTone(0.76, [0.163, 0.825, 0, 0]) : ListTone(0.63, [0.737, 0.304, 0, 0]))], in: .path(caps)) }
        for k in all {
            // Held long, the space bar makes a pad of all the keys.
            if pad != nil {
                if !k.plain { list.fill(Self.cap(k.r), .color(dark ? CGColor(gray: 1, alpha: 0.099) : CGColor(red: 242.0 / 255, green: 242.0 / 255, blue: 247.0 / 255, alpha: 1))); continue }
            }
            let isDown = k.does == down && !k.plain, blue = !isDown && k.does == .enter && isBlue, on = k.does != .enter || isOn
            if !k.plain, !isGround(k) { list.fill(Self.cap(k.r), .color(!on ? CGColor(gray: dark ? 1 : 0, alpha: dark ? 0.398 : 0.152) : blue ? CGColor(red: 0, green: 122.0 / 255, blue: 1, alpha: 1) : pressed(k, dark))) }
            let ink = blue && on ? CGColor(gray: 1, alpha: 1) : on ? ink : ink.copy(alpha: 0.1)!
            switch k.does {
            case .delete where tongue.turns && !isPad, .enter where tongue.turns && input?.returnKeyType != .search:
                // What points somewhere points there where that language goes on.
                list.save()
                list.transform(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 2 * k.r.midX, ty: 0))
                signs(k, into: list, ink, dark)
                list.restore()
            default: signs(k, into: list, ink, dark)
            }
        }
    }
    private func signs(_ k: Key, into list: DisplayList, _ ink: CGColor, _ dark: Bool) {
        switch k.does {
        case .shift: KeySign.shift(on: shift != .off, line: shift == .locked).draw(into: list, in: lies ? CGRect(x: k.r.midX - 9.5, y: k.r.midY - 8.17, width: 19, height: 16.33) : CGRect(x: k.r.midX - 10.33, y: k.r.midY - 8.17, width: 20, height: 17.33), ink)
        case .delete: KeySign.delete.draw(into: list, in: isPad ? CGRect(x: k.r.midX - 12, y: k.r.midY - 10.33, width: 24.67, height: 20.67) : lies ? CGRect(x: k.r.midX - 9.5, y: k.r.midY - 8.17, width: 19.33, height: 16.33) : CGRect(x: k.r.midX - 10.17, y: k.r.midY - 8.17, width: 20.67, height: 17.33), ink)
        case .emoji: KeySign.face(full: dark).draw(into: list, in: k.plain ? CGRect(x: k.r.minX + 9, y: k.r.minY + 8.33, width: 27, height: 27) : CGRect(x: k.r.midX - 9.5, y: k.r.midY - 9.67, width: 19, height: 19), ink)
        case .globe: KeySign.globe.draw(into: list, in: CGRect(x: k.r.minX + 9, y: k.r.minY + 8.33, width: 27, height: 27), ink)
        case .space:
            // Whose keys they are, faintly in its corner
            guard !tongue.sign.isEmpty else { break }
            let f = UIFont.systemFont(ofSize: 13, weight: .regular, width: .condensed), a = NSAttributedString(string: tongue.sign, attributes: [.font: f]), l = a.lines(font: f)
            a.write(l, at: CGPoint(x: k.r.maxX - 6 - l.size.width, y: k.r.maxY - 7 - (l.lines.first?.baseline ?? 0)), font: f, color: CGColor(gray: dark ? 1 : 0, alpha: 0.2), into: list)
        case .talk: KeySign.mic(full: dark).draw(into: list, in: CGRect(x: k.r.minX + 13, y: k.r.minY + 6.67, width: 18.67, height: 28.33), ink)
        case .enter: sign(input?.returnKeyType ?? .default).map { s, size in let z = lies ? 0.95 : 1; s.draw(into: list, in: CGRect(x: k.r.midX - size.width * z / 2, y: k.r.midY - size.height * z / 2 - (lies ? 1 : 0.33), width: size.width * z, height: size.height * z), ink) }
        default: if !k.label.isEmpty { write(k, into: list, ink, dark) }
        }
    }
    private var isBlue: Bool { Self.blue.contains(input?.returnKeyType ?? .default) }
    private var isOn: Bool { input?.enablesReturnKeyAutomatically != true || input?.hasText == true }
    /// In the dark the keys let through what they lie on. The ground of a key under a finger: those that write are hardly darker, for their letter is over them.
    private func pressed(_ k: Key, _ dark: Bool) -> CGColor {
        if isPad { return dark ? CGColor(gray: 1, alpha: 0.323) : CGColor(red: 232.0 / 255, green: 232.0 / 255, blue: 238.0 / 255, alpha: 1) }
        if case .write = k.does { return dark ? CGColor(gray: 1, alpha: 0.323) : CGColor(gray: 229.0 / 255, alpha: 1) }
        if k.does == .enter, isBlue { return CGColor(gray: 1, alpha: dark ? 0.161 : 1) }
        return dark ? CGColor(gray: 1, alpha: 0.44) : CGColor(red: 197.0 / 255, green: 197.0 / 255, blue: 201.0 / 255, alpha: 1)
    }
    private static let blue: Set<UIReturnKeyType> = [.go, .google, .join, .route, .search, .send, .yahoo, .done]
    private func sign(_ t: UIReturnKeyType) -> (KeySign, CGSize)? {
        switch t {
        case .default: (.enter, CGSize(width: 19.67, height: 17))
        case .done: (.done, CGSize(width: 16, height: 16))
        case .go, .join, .route: (.go, CGSize(width: 17.33, height: 14))
        case .search: (.search, CGSize(width: 18.33, height: 18.33))
        case .continue, .next: (.on, CGSize(width: 7, height: 16))
        case .send: (.send, CGSize(width: 14, height: 20.33))
        default: unready("a return key for \(t)")
        }
    }
    private func write(_ k: Key, into list: DisplayList, _ ink: CGColor, _ dark: Bool) {
        func put(_ s: String, _ f: UIFont, _ base: CGFloat, _ c: CGColor, kern: CGFloat = 0) {
            var how: [NSAttributedString.Key: Any] = [.font: f]
            if kern != 0 { how[.kern] = kern }
            let a = NSAttributedString(string: s, attributes: how), l = a.lines(font: f)
            a.write(l, at: CGPoint(x: k.r.midX - (l.size.width - kern) / 2, y: base - (l.lines.first?.baseline ?? 0)), font: f, color: c, into: list)
        }
        if k.does == .marks {
            // Two strokes over a letter that isn't there
            let x = k.r.midX, y = k.r.minY, p = CGMutablePath()
            for i in 0..<16 { let a = CGFloat(i) * .pi / 8; p.addEllipse(in: CGRect(x: x - 0.5 + 5.25 * cos(a), y: y + 23.9 + 5.25 * sin(a), width: 1, height: 1)) }
            list.fill(.path(p), .color(ink))
            for d in [0, 2.8] as [CGFloat] { let l = CGMutablePath(); l.move(to: CGPoint(x: x - 2.2, y: y + 11.9 + d)); l.addLine(to: CGPoint(x: x + 2.2, y: y + 10.5 + d)); list.stroke(.path(l), .color(ink), ListLine(1, cap: .round, join: .round)) }
            return
        }
        if case .word = k.does { return put(k.label, .systemFont(ofSize: 17), k.r.minY + 31, CGColor(gray: dark ? 1 : 0, alpha: dark ? 0.585 : 0.675)) }
        if isPad, lies {
            put(k.label, .systemFont(ofSize: k.font), k.r.minY + 25.33, ink, kern: k.font == 19 ? 8 : 0)
            if k.under.isEmpty { return }
            // Its letters are beside the number.
            let f = UIFont.systemFont(ofSize: 10, weight: .semibold), a = NSAttributedString(string: k.under, attributes: [.font: f, .kern: 1.9]), l = a.lines(font: f)
            return a.write(l, at: CGPoint(x: k.r.midX + 15.8, y: k.r.minY + 21.33 - (l.lines.first?.baseline ?? 0)), font: f, color: ink, into: list)
        }
        if isPad {
            let isOwn = !isPlain && tongue.numbers[0].first != "1" && !k.plain
            put(k.label, .systemFont(ofSize: isOwn ? 28 : k.font), k.r.minY + (k.plain ? 29 : 26), ink, kern: k.font == 19 ? 8 : 0)
            // Arabic letters hold on to each other, and Hebrew ones stand far apart.
            if !k.under.isEmpty { put(k.under, .systemFont(ofSize: isOwn ? 13 : tongue.turns ? 11 : 10, weight: tongue.turns ? .medium : .semibold), k.r.minY + (tongue.turns ? 41.67 : 42.33), ink, kern: isOwn ? 0 : tongue.turns ? 4 : 1.2) }
            return
        }
        let down: [CGFloat: CGFloat] = [12: 24.67, 15: 25.67, 18: 27, 19: 25.33]
        put(k.label, .systemFont(ofSize: k.font), k.r.minY + (lies ? k.font < 18 ? 22.2 - (16 - k.font) * 0.35 : 21.8 : down[k.font] ?? 28), ink, kern: k.font == 12 ? 1.6 : 0)
    }
}

/// What is over a key that is held down, also above the keyboard.
private final class HeldView: UIView {
    weak var keys: KeysView?
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { keys?.paintHeld(into: list) }
}

/// What the keys without letters show.
@MainActor private enum KeySign {
    case shift(on: Bool, line: Bool), delete, enter, face(full: Bool), globe, mic(full: Bool), search, go, done, on, send, key

    func draw(into list: DisplayList, in r: CGRect, _ ink: CGColor) {
        let x = (r.minX * 3).rounded() / 3, y = (r.minY * 3).rounded() / 3
        if case .face = self, r.width < 27 {
            // The one in the row of the space bar is smaller.
            list.save()
            list.transform(CGAffineTransform(translationX: x, y: y).scaledBy(x: r.width / 27, y: r.width / 27))
            draw(into: list, in: CGRect(x: 0, y: 0, width: 27, height: 27), ink)
            return list.restore()
        }
        if case .delete = self, r.width > 24 {
            // The one of the pads is larger.
            list.save()
            list.transform(CGAffineTransform(translationX: x, y: y).scaledBy(x: r.width / 20.67, y: r.width / 20.67))
            draw(into: list, in: CGRect(x: 0, y: 0, width: 20.67, height: 17.33), ink)
            return list.restore()
        }
        func at(_ a: CGFloat, _ b: CGFloat) -> CGPoint { CGPoint(x: x + a, y: y + b) }
        func path(_ all: [(CGFloat, CGFloat)], close: Bool = false) -> CGMutablePath { let p = CGMutablePath(); for (i, q) in all.enumerated() { if i == 0 { p.move(to: at(q.0, q.1)) } else { p.addLine(to: at(q.0, q.1)) } }; if close { p.closeSubpath() }; return p }
        func line(_ p: CGPath, _ w: CGFloat) { list.stroke(.path(p), .color(ink), ListLine(w, cap: .round, join: .round)) }
        switch self {
        case .shift(let on, let under):
            let p = CGMutablePath()
            if under {
                // Lower and with a bar under it.
                p.move(to: at(10, 0.2)); p.addLine(to: at(19.2, 8.1)); p.addLine(to: at(14, 8.1)); p.addLine(to: at(14, 11.5)); p.addQuadCurve(to: at(13, 12.4), control: at(14, 12.4))
                p.addLine(to: at(7, 12.4)); p.addQuadCurve(to: at(6, 11.5), control: at(6, 12.4)); p.addLine(to: at(6, 8.1)); p.addLine(to: at(0.8, 8.1)); p.closeSubpath()
                list.fill(.path(p), .color(ink))
                line(p, 1.4)
                return list.fill(.rounded(CGRect(x: x + 5, y: y + 14.6, width: 10, height: 4.2), [1.4, 1.4, 1.4, 1.4], smooth: false), .color(ink))
            }
            p.move(to: at(10, 0.95)); p.addLine(to: at(19.1, 9.95)); p.addLine(to: at(14.1, 9.95)); p.addLine(to: at(14.1, 15.5))
            p.addQuadCurve(to: at(13, 16.6), control: at(14.1, 16.6)); p.addLine(to: at(7, 16.6)); p.addQuadCurve(to: at(5.9, 15.5), control: at(5.9, 16.6))
            p.addLine(to: at(5.9, 9.95)); p.addLine(to: at(0.9, 9.95)); p.closeSubpath()
            if on { list.fill(.path(p), .color(ink)) }
            line(p, 1.5)
        case .delete:
            let p = CGMutablePath()
            p.move(to: at(8.7, 0.77)); p.addLine(to: at(17.6, 0.77)); p.addQuadCurve(to: at(19.9, 3.1), control: at(19.9, 0.77)); p.addLine(to: at(19.9, 14.2)); p.addQuadCurve(to: at(17.6, 16.55), control: at(19.9, 16.55))
            p.addLine(to: at(8.7, 16.55)); p.addQuadCurve(to: at(6.9, 15.8), control: at(7.6, 16.55)); p.addLine(to: at(1.2, 9.7)); p.addQuadCurve(to: at(1.2, 7.6), control: at(0.3, 8.65)); p.addLine(to: at(6.9, 1.5)); p.addQuadCurve(to: at(8.7, 0.77), control: at(7.6, 0.77))
            p.closeSubpath()
            line(p, 1.5)
            line(path([(8.65, 5.45), (15.25, 11.85)]), 1.5)
            line(path([(15.25, 5.45), (8.65, 11.85)]), 1.5)
        case .enter:
            let p = CGMutablePath()
            p.move(to: at(11.9, 0.8)); p.addLine(to: at(16.9, 0.8)); p.addQuadCurve(to: at(18.85, 2.8), control: at(18.85, 0.8)); p.addLine(to: at(18.85, 8.8)); p.addQuadCurve(to: at(16.9, 10.75), control: at(18.85, 10.75)); p.addLine(to: at(1, 10.75))
            line(p, 1.55)
            line(path([(6.35, 5.35), (0.95, 10.75), (6.35, 16.15)]), 1.55)
        case .face(let full):
            let c = at(13.5, 13.5), mouth = CGMutablePath()
            mouth.move(to: at(5.4, 15)); mouth.addQuadCurve(to: at(21.6, 15), control: at(13.5, 17.9)); mouth.addCurve(to: at(13.5, 21.9), control1: at(21.2, 19.4), control2: at(18, 21.9)); mouth.addCurve(to: at(5.4, 15), control1: at(9, 21.9), control2: at(5.8, 19.4)); mouth.closeSubpath()
            let lip = CGMutablePath()
            lip.move(to: at(6.2, 17.6)); lip.addQuadCurve(to: at(20.8, 17.6), control: at(13.5, 19.5)); lip.addCurve(to: at(13.5, 21.9), control1: at(19.4, 20.8), control2: at(16.8, 21.9)); lip.addCurve(to: at(6.2, 17.6), control1: at(10.2, 21.9), control2: at(7.6, 20.8)); lip.closeSubpath()
            let at2: [CGFloat] = [9.55, 17.45]
            func eyes() { for e in at2 { list.fill(.ellipse(CGRect(x: x + e - 1.55, y: y + 8.6, width: 3.1, height: 3.8)), .color(ink)) } }
            if full {
                list.layer()
                list.fill(.ellipse(CGRect(x: x, y: y, width: 27, height: 27)), .color(ink))
                list.layer(blend: .destinationOut)
                eyes()
                list.fill(.path(mouth), .color(ink))
                line(mouth, 0.9)
                list.restore()
                let teeth = CGMutablePath()
                teeth.move(to: at(6.5, 15.9)); teeth.addQuadCurve(to: at(20.5, 15.9), control: at(13.5, 18.2)); teeth.addQuadCurve(to: at(19.9, 17.3), control: at(20.3, 16.8)); teeth.addQuadCurve(to: at(7.1, 17.3), control: at(13.5, 19)); teeth.addQuadCurve(to: at(6.5, 15.9), control: at(6.7, 16.8)); teeth.closeSubpath()
                list.fill(.path(teeth), .color(ink))
                list.restore()
            } else {
                let ring = CGMutablePath()
                ring.addArc(center: c, radius: 12.55, startAngle: 0, endAngle: 2 * .pi, clockwise: false)
                ring.closeSubpath()
                line(ring, 1.9)
                eyes()
                list.fill(.path(lip), .color(ink))
                line(mouth, 1.2)
            }
        case .globe:
            let p = CGMutablePath(), c: CGFloat = 13.5
            p.addEllipse(in: CGRect(x: x + 0.95, y: y + 0.95, width: 25.1, height: 25.1))
            p.addEllipse(in: CGRect(x: x + c - 6.4, y: y + 0.95, width: 12.8, height: 25.1))
            for (a, b) in [((c, 0.95), (c, 26.05)), ((0.95, c), (26.05, c))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] { p.move(to: at(a.0, a.1)); p.addLine(to: at(b.0, b.1)) }
            p.move(to: at(4.2, 5.2)); p.addQuadCurve(to: at(22.8, 5.2), control: at(c, 11)); p.move(to: at(4.2, 21.8)); p.addQuadCurve(to: at(22.8, 21.8), control: at(c, 16))
            line(p, 1.7)
        case .mic(let full):
            let r = CGRect(x: x + 5.55, y: y + 0.85, width: 7.6, height: 16.7), u = CGMutablePath()
            if full { list.fill(Looks.capsule(r), .color(ink)) }
            list.stroke(Looks.capsule(r), .color(ink), ListLine(1.7))
            u.move(to: at(0.9, 11.4)); u.addLine(to: at(0.9, 14)); u.addArc(center: at(9.33, 14), radius: 8.43, startAngle: .pi, endAngle: 0, clockwise: true); u.addLine(to: at(17.77, 11.4))
            line(u, 1.7)
            line(path([(9.33, 22.5), (9.33, 27.4)]), 1.7)
            line(path([(3.4, 27.47), (15.3, 27.47)]), 1.7)
        case .search:
            let p = CGMutablePath()
            p.addArc(center: at(7.4, 7.4), radius: 6.6, startAngle: 0, endAngle: 2 * .pi, clockwise: false)
            p.closeSubpath()
            line(p, 1.6)
            line(path([(12.2, 12.2), (17.5, 17.5)]), 1.6)
        case .key:
            let p = CGMutablePath()
            p.addArc(center: at(6.55, 6.55), radius: 6.55, startAngle: 1.98, endAngle: 1.16, clockwise: false)
            for (a, b) in [(9.1, 14.4), (10.4, 16.1), (8.5, 18.1), (10.2, 20.2), (6.5, 23), (4.3, 20.7)] as [(CGFloat, CGFloat)] { p.addLine(to: at(a, b)) }
            p.closeSubpath()
            p.addEllipse(in: CGRect(x: x + 4.9, y: y + 3.2, width: 3.4, height: 3.4))
            list.fill(.path(p), .color(ink), rule: .evenOdd)
        case .go: line(path([(0.8, 7), (16.4, 7)]), 1.6); line(path([(10.4, 0.85), (16.5, 7), (10.4, 13.15)]), 1.6)
        case .done: line(path([(0.85, 9), (5.6, 15.1), (15.15, 0.85)]), 1.6)
        case .send: line(path([(7, 1), (7, 17)]), 1.6); line(path([(0.8, 7), (7, 0.8), (13.2, 7)]), 1.6)
        case .on: line(path([(0.8, 0.85), (6.15, 8), (0.8, 15.15)]), 1.6)
        }
    }
}
extension Looks {
    /// What the keys lie on.
    static func keys(into list: DisplayList, _ r: CGRect, dark: Bool) {
        var g = ListGlass(wide: 2.1, narrow: 2.1, up: 1, down: 1, tone: dark ? ListTone(0.313, [0.1255, 0.09, 0, 0]) : ListTone(0.215, [0.7635, 0.1255, 0, 0], add: [-0.005, 0, 0.018]), dark: dark)
        g.glow = 0
        g.bend = 0
        list.glass(g, in: .rounded(r, [26, 26, 62, 62], smooth: true))
    }
}
