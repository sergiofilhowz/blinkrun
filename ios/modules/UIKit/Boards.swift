import Foundation

// Storyboards and nibs: who an app asks for them, and how the objects that a file tells of are made, tied to each other and woken.
// `BoardFile` reads the file; what an element says of a view is in `BoardViews`, of a control in `BoardControls`, of a controller and
// its segues in `BoardControllers`.

@MainActor @preconcurrency open class UIStoryboard: NSObject {
    let file: BoardFile
    public init(name: String, bundle: Bundle?) {
        let b = bundle ?? .main
        guard let f = BoardFile.find(name, "storyboard", b) else {
            if b.path(forResource: name, ofType: "storyboardc") != nil { unready("the compiled storyboard \(name)") as Void }
            fatalError("Could not find a storyboard named '\(name)' in bundle \(Self.words(b))")
        }
        file = f
    }
    static func words(_ b: Bundle) -> String { "NSBundle <\(b.bundlePath)> (loaded)" }

    /// A controller that an app makes by itself of the coder that it is given
    public typealias Creator = (NSCoder) -> UIViewController?
    open func instantiateInitialViewController() -> UIViewController? { initial(nil) }
    public func instantiateInitialViewController<C: UIViewController>(creator: ((NSCoder) -> C?)? = nil) -> C? { initial(creator.map { f in { f($0) } }).map(Self.same) }
    func initial(_ c: Creator?) -> UIViewController? {
        guard let id = file.root["initialViewController"] else {
            NSLog("%@", "Failed to instantiate the default view controller for UIMainStoryboardFile '\(file.name)' - perhaps the designated entry point is not set?")
            return nil
        }
        return make(id, c)
    }
    open func instantiateViewController(withIdentifier i: String) -> UIViewController { named(i, nil) }
    public func instantiateViewController<C: UIViewController>(identifier i: String, creator: ((NSCoder) -> C?)? = nil) -> C { Self.same(named(i, creator.map { f in { f($0) } })) }
    private static func same<C>(_ c: UIViewController) -> C { c as? C ?? { fatalError("Could not cast value of type '\(type(of: c))' to '\(C.self)'.") }() }
    func named(_ i: String, _ c: Creator?) -> UIViewController {
        guard let id = file.named[i] else { fatalError("Storyboard (\(self)) doesn't contain a view controller with identifier '\(i)'") }
        return make(id, c)
    }
    /// The controller of this id, with what is in its scene. Its view comes once somebody asks for that.
    func make(_ id: String, _ creator: Creator? = nil) -> UIViewController { BoardCoder(file, self).first(id, creator) }
}

@MainActor @preconcurrency open class UINib: NSObject {
    @_foreign("UINibOptionsKey") public nonisolated struct OptionsKey: Hashable, RawRepresentable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let externalObjects = Self(rawValue: "UINibExternalObjects") }
    private let name: String, bundle: Bundle
    public init(nibName n: String, bundle b: Bundle?) { (name, bundle) = (n, b ?? .main) }
    /// A nib is looked for when something is to be made of it.
    private var file: BoardFile?
    /// Out of a storyboard: one element that others are made like
    private var model: BoardNode?
    private weak var seat: BoardSeat?
    init(_ n: BoardNode, _ s: BoardSeat?) { (name, bundle, file, model, seat) = (n["reuseIdentifier"] ?? "", n.file.bundle, n.file, n, s) }
    open func instantiate(withOwner owner: Any?, options: [OptionsKey: Any]? = nil) -> [Any] { all(owner as AnyObject?, options) }
    private func all(_ owner: AnyObject?, _ options: [OptionsKey: Any]?) -> [NSObject] {
        if file == nil { file = BoardFile.find(name, "xib", bundle) ?? BoardFile.find(name, "nib", bundle) }
        guard let file else { fatalError("Could not load NIB in bundle: '\(UIStoryboard.words(bundle))' with name '\(name)'") }
        let coder = BoardCoder(file, seat?.board, seat)
        return model.map { coder.single($0.opened) } ?? coder.nib(owner, options?[.externalObjects] as? [String: Any] ?? [:])
    }
}
extension UINib {
    /// The one cell or header that is in it
    func one<V: UIView>(_ type: V.Type, _ what: String, _ id: String) -> V {
        let all = instantiate(withOwner: nil)
        guard all.count == 1, let v = all[0] as? V else { fatalError("invalid nib registered for identifier (\(id)) - nib must contain exactly one top level object which must be a \(what) instance") }
        return v
    }
}
extension Bundle {
    @MainActor @discardableResult public func loadNibNamed(_ n: String, owner: Any?, options: [UINib.OptionsKey: Any]? = nil) -> [Any]? { UINib(nibName: n, bundle: self).instantiate(withOwner: owner, options: options) }
}
extension NSObject {
    /// Everything that a nib made hears of it once all is tied to what it belongs to.
    @objc open func awakeFromNib() {}
    @objc open func prepareForInterfaceBuilder() {}
}
extension NSCoder { var nib: BoardCoder? { self as? BoardCoder } }

/// Makes the objects of a nib, of a scene or of a controller's view; it's the coder that their `init(coder:)` gets. What an object is like
/// is read by the `init` of each class that it is of, from the element that is `at` then.
@MainActor final class BoardCoder: NSCoder {
    let file: BoardFile, traits: UITraitCollection
    let board: UIStoryboard?
    private(set) var at: BoardNode
    /// The same with what it is in other size classes
    private(set) var raw: BoardNode
    /// Who the ids stand for
    var known: [String: AnyObject] = [:]
    /// All that it made, in order, with the elements that have their ties; and the scene that each is of
    private var made: [(node: BoardNode, object: NSObject, seat: BoardSeat?)] = []
    var seat: BoardSeat?
    /// What isn't on a screen of this size
    private(set) var without = Set<String>()
    /// What comes once all is tied
    var later: [() -> Void] = []
    init(_ f: BoardFile, _ b: UIStoryboard?, _ s: BoardSeat? = nil) {
        (file, board, at, raw, traits, seat) = (f, b, f.root, f.root, s?.controller?.traitCollection ?? UITraitCollection.current, s)
        super.init()
        if let s { known = s.known; if let c = s.controller { known[s.id] = c }; for (id, g) in s.guides { known[id] = g } }
    }

    nonisolated override var allowsKeyedCoding: Bool { true }
    nonisolated override func decodeObject(forKey k: String) -> Any? { nil }
    nonisolated override func containsValue(forKey k: String) -> Bool { false }

    // MARK: Classes

    private static let plain: [String: NSObject.Type] = [
        "view": UIView.self, "containerView": UIView.self, "label": UILabel.self, "button": UIButton.self, "imageView": UIImageView.self, "textField": UITextField.self, "textView": UITextView.self, "switch": UISwitch.self, "slider": UISlider.self,
        "stepper": UIStepper.self, "segmentedControl": UISegmentedControl.self, "progressView": UIProgressView.self, "activityIndicatorView": UIActivityIndicatorView.self, "pageControl": UIPageControl.self, "pickerView": UIPickerView.self,
        "datePicker": UIDatePicker.self, "scrollView": UIScrollView.self, "stackView": UIStackView.self, "tableView": UITableView.self, "tableViewCell": UITableViewCell.self, "collectionView": UICollectionView.self, "collectionViewCell": UICollectionViewCell.self,
        "collectionReusableView": UICollectionReusableView.self, "visualEffectView": UIVisualEffectView.self, "searchBar": UISearchBar.self, "navigationBar": UINavigationBar.self, "toolbar": UIToolbar.self, "tabBar": UITabBar.self, "window": UIWindow.self, "colorWell": UIColorWell.self, "control": UIControl.self,
        "viewController": UIViewController.self, "tableViewController": UITableViewController.self, "collectionViewController": UICollectionViewController.self, "navigationController": UINavigationController.self, "tabBarController": UITabBarController.self,
        "splitViewController": UISplitViewController.self, "pageViewController": UIPageViewController.self, "hostingController": UIViewController.self, "customObject": NSObject.self,
        "tapGestureRecognizer": UITapGestureRecognizer.self, "pinchGestureRecognizer": UIPinchGestureRecognizer.self, "rotationGestureRecognizer": UIRotationGestureRecognizer.self, "swipeGestureRecognizer": UISwipeGestureRecognizer.self, "panGestureRecognizer": UIPanGestureRecognizer.self,
        "screenEdgePanGestureRecognizer": UIScreenEdgePanGestureRecognizer.self, "pongPressGestureRecognizer": UILongPressGestureRecognizer.self, "longPressGestureRecognizer": UILongPressGestureRecognizer.self, "gestureRecognizer": UIGestureRecognizer.self, "hoverGestureRecognizer": UIHoverGestureRecognizer.self,
        "barButtonItem": UIBarButtonItem.self, "navigationItem": UINavigationItem.self, "tabBarItem": UITabBarItem.self, "collectionViewFlowLayout": UICollectionViewFlowLayout.self, "collectionViewLayout": UICollectionViewLayout.self,
    ]
    /// Those of other libraries, which an app has only if it is linked with them
    private static let others = ["wkWebView": "WKWebView", "mapView": "MKMapView", "mtkView": "MTKView", "sceneKitView": "SCNView", "skView": "SKView", "arscnView": "ARSCNView", "arskView": "ARSKView", "glkView": "GLKView", "avPlayerViewController": "AVPlayerViewController", "pdfView": "PDFView"]
    private static var found: [String: NSObject.Type?] = [:]
    /// The names that a class may go by: of the module that the file says, or of the app's own.
    private func lookUp(_ name: String, _ module: String?, own: Bool) -> NSObject.Type? {
        let key = "\(module ?? "") \(name) \(own) \(file.bundle.bundlePath)"
        if let f = Self.found[key] { return f }
        var all = module.map { ["\($0).\(name)"] } ?? []
        if own { all += [file.bundle.ownModule].compactMap { $0 }.map { "\($0).\(name)" } }
        let c = (all + [name]).lazy.compactMap { NSClassFromString($0) as? NSObject.Type }.first { _ in true }
        Self.found[key] = .some(c)
        return c
    }
    /// A class of a segue
    func named(_ name: String, _ n: BoardNode) -> AnyClass? { lookUp(name, n["customModule"], own: n["customModuleProvider"] == "target") }
    private func kind(of n: BoardNode) -> NSObject.Type {
        let usual: NSObject.Type = Self.plain[n.tag] ?? {
            guard let name = Self.others[n.tag] else { unready("<\(n.tag)>, which \(file.name) has") }
            guard let c = lookUp(name, nil, own: false) else { fatalError("Could not instantiate class named \(name) because no class named \(name) was found; the class needs to be defined in source code or linked in from a library (ensure the class is part of the correct target)") }
            return c
        }()
        guard let name = n["customClass"] else { return usual }
        let module = n["customModule"], own = n["customModuleProvider"] == "target"
        if let c = lookUp(name, module, own: own) { return c }
        let m = own ? file.bundle.ownModule ?? module : module
        NSLog("%@", "Unknown class \(m.map { "_TtC\($0.utf8.count)\($0)\(name.utf8.count)\(name)" } ?? name) in Interface Builder file.")
        return usual
    }

    // MARK: Objects

    /// What an element stands for, made by its class.
    @discardableResult func object(_ raw: BoardNode, _ creator: UIStoryboard.Creator? = nil) -> NSObject? {
        let (n, gone) = raw.settled(traits)
        raw.isSeen = true
        without.formUnion(gone)
        let up = (at, self.raw)
        (at, self.raw) = (n, raw)
        defer { (at, self.raw) = up }
        let c = kind(of: n)
        var o: NSObject?
        if let c = c as? UIView.Type { o = c.init(coder: self) }
        else if let c = c as? UIViewController.Type { o = creator?(self) ?? c.init(coder: self) }
        else if let c = c as? UIBarButtonItem.Type { o = c.init(coder: self) }
        else if let c = c as? UINavigationItem.Type { o = c.init(coder: self) }
        else if let c = c as? UITabBarItem.Type { o = c.init(coder: self) }
        else if let c = c as? UICollectionViewLayout.Type { o = c.init(coder: self) }
        else { o = c.init(); if let g = o as? UIGestureRecognizer { read(g) } }
        guard let o else { return nil }
        known[n.id] = o
        made.append((n, o, seat))
        tell(n)
        return o
    }
    /// Something that is there already, as the class made it, is what this element stands for.
    func within(_ raw: BoardNode, _ o: NSObject, _ f: () -> Void) {
        let (n, gone) = raw.settled(traits), up = (at, self.raw)
        without.formUnion(gone)
        (at, self.raw) = (n, raw)
        f()
        (at, self.raw) = up
        known[n.id] = o
        made.append((n, o, seat))
    }
    /// What was made before, and is tied now to what there is since then
    var rest: [(tie: BoardNode, from: NSObject)] = []
    /// A class that reads itself is who its id stands for from then on, for what is in it.
    func stands(_ o: AnyObject) { known[at.id] = o }

    /// All that is in a nib
    func nib(_ owner: AnyObject?, _ others: [String: Any]) -> [NSObject] {
        var top: [NSObject] = []
        for n in file.root.list("objects")!.opened.kids {
            if n.tag == "placeholder" {
                if n["placeholderIdentifier"] == "IBFilesOwner" { known[n.id] = owner; if let o = owner as? NSObject { made.append((n, o, nil)) } }
                else if n["placeholderIdentifier"] != "IBFirstResponder", let id = n["placeholderIdentifier"] {
                    guard let o = others[id] else { fatalError("UINib instantiation failed because the external object \(id) was not given") }
                    known[n.id] = o as AnyObject
                }
            } else if let o = object(n) { top.append(o) }
        }
        finish(except: owner)
        return top
    }
    /// One that is a model for others
    func single(_ n: BoardNode) -> [NSObject] { let o = object(n); finish(); return o.map { [$0] } ?? [] }

    /// Ties all to each other, and wakes it. `lacks`: who takes what goes to an object that isn't here yet
    func finish(except owner: AnyObject? = nil, lacks: ((BoardNode, NSObject, BoardSeat?) -> Void)? = nil) {
        let all = made
        made = []
        for (n, o, _) in all { for a in n.all("userDefinedRuntimeAttributes") { attribute(a, of: o, n.id) } }
        for (c, o) in rest { _ = connect(c, o, seat) }
        for (n, o, s) in all { for c in n.all("connections") where !connect(c, o, s) { lacks?(c, o, s) } }
        let then = later
        (later, rest) = ([], [])
        then.forEach { $0() }
        for (_, o, _) in all where o !== owner { o.awakeFromNib() }
    }

    // MARK: What is tied to what

    /// One of the things of `connections`. False if it goes to an object that isn't here.
    func connect(_ c: BoardNode, _ from: NSObject, _ seat: BoardSeat?) -> Bool {
        switch c.tag {
        case "outlet":
            guard let p = c["property"], let to = known[c["destination"] ?? ""] else { return false }
            from.setValue(to, forKey: p)
        case "outletCollection":
            guard let p = c["property"], let to = known[c["destination"] ?? ""] else { return false }
            if p == "gestureRecognizers", let v = from as? UIView, let g = to as? UIGestureRecognizer { v.addGestureRecognizer(g); return true }
            from.setValue((from.value(forKey: p) as? [AnyObject] ?? []) + [to], forKey: p)
        case "action": action(c, from)
        case "segue": if let seat { segue(c, from, seat) }
        default: unready("<\(c.tag)>, which ties things in \(file.name)") as Void
        }
        return true
    }
    private func action(_ c: BoardNode, _ from: NSObject) {
        guard let s = c["selector"] else { return }
        // Nobody in particular: whoever is first to answer.
        let to = known[c["destination"] ?? ""]
        switch from {
        case let v as UIControl: v.addTarget(to, action: Selector(s), for: Self.events[c["eventType"] ?? ""] ?? .primaryActionTriggered)
        case let b as UIBarButtonItem: (b.target, b.action) = (to, Selector(s))
        case let g as UIGestureRecognizer: if let to { g.addTarget(to, action: Selector(s)) }
        default: unready("an action of \(type(of: from)) in \(file.name)")
        }
    }
    static let events: [String: UIControl.Event] = [
        "touchDown": .touchDown, "touchDownRepeat": .touchDownRepeat, "touchDragInside": .touchDragInside, "touchDragOutside": .touchDragOutside, "touchDragEnter": .touchDragEnter, "touchDragExit": .touchDragExit, "touchUpInside": .touchUpInside, "touchUpOutside": .touchUpOutside, "touchCancel": .touchCancel,
        "valueChanged": .valueChanged, "primaryActionTriggered": .primaryActionTriggered, "editingDidBegin": .editingDidBegin, "editingChanged": .editingChanged, "editingDidEnd": .editingDidEnd, "editingDidEndOnExit": .editingDidEndOnExit,
    ]
    /// One that somebody added to an object by hand: `layer.cornerRadius`. One that it hasn't is only told of.
    private func attribute(_ a: BoardNode, of o: NSObject, _ id: String) {
        guard let path = a["keyPath"], let type = a["type"] else { return }
        let v: Any? = switch type {
        case "nil": nil
        case "boolean": NSNumber(value: a["value"] == "YES")
        case "string": a["value"] ?? a.kid("value")?.text
        case "localizedString": file.words(a["value"] ?? a.kid("value")?.text, id, path)
        case "number": a.kid("value").flatMap { k in k.tag == "integer" ? k.whole("value").map { NSNumber(value: $0) } : k.number("value").map { NSNumber(value: Double($0)) } }
        case "color": color(a, "value")
        case "point": a.kid("value").map { CGPoint(x: $0.number("x") ?? 0, y: $0.number("y") ?? 0) }
        case "size": a.kid("value").map(size)
        case "rect": a.kid("value").map(rect)
        case "range": a.kid("value").map { NSRange(location: $0.whole("location") ?? 0, length: $0.whole("length") ?? 0) }
        case "image": a["value"].flatMap { image($0, a["catalog"]) }
        default: unready("a runtime attribute that is a \(type) in \(file.name)")
        }
        // Apple's sets what it can, and says of the rest that it couldn't.
        let parts = path.split(separator: ".").map(String.init), on = parts.count == 1 ? o : o.value(forKeyPath: parts.dropLast().joined(separator: ".")) as? NSObject
        guard let on else { return }
        if _message(on, parts.last!, 2) == nil {
            return NSLog("%@", "Failed to set (\(path)) user defined inspected property on (\(NSStringFromClass(type(of: o)))): [\(on) setValue:forUndefinedKey:]: this class is not key value coding-compliant for the key \(parts.last!).")
        }
        // A layer wants another kind of colour, and shows none then.
        if on is CALayer, v is UIColor { return }
        on.setValue(v, forKey: parts.last!)
    }

    // MARK: What nobody read

    /// Of no use while an app runs
    private static let idle: Set<String> = ["id", "userLabel", "key", "misplaced", "ambiguous", "sceneMemberID", "customModuleProvider", "customModule", "storyboardIdentifier", "useStoryboardIdentifierAsRestorationIdentifier", "verifyAmbiguity", "fixedFrame", "placeholderIntrinsicWidth", "placeholderIntrinsicHeight", "colorLabel", "dataMode", "customClass", "reuseIdentifier", "adjustsLetterSpacingToFitWidth", "segmentControlStyle", "showsTouchWhenHighlighted", "hidesAccessoryWhenEditing", "reversesTitleShadowWhenHighlighted", "adjustsImageWhenHighlighted", "adjustsImageWhenDisabled", "automaticallyAdjustsScrollViewInsets", "wantsFullScreenLayout", "minimumFontSize", "tableViewCell", "springLoaded", "spineLocation", "autoresizesArchivedViewToFullSize", "frameInset", "connections", "constraints", "subviews", "userDefinedRuntimeAttributes", "variation", "canvasLocation", "point", "default", "trigger", "animations", "gestureRecognizers", "titleInset", "automaticEstimatedItemSize", "textInputTraits", "sceneLocation", "destination", "objects", "nil"]
    private static var told = Set<String>()
    /// The look of a thing may be another than the file says: that is told, and no reason to stop.
    func tell(_ n: BoardNode) {
        for a in n.unread where !Self.idle.contains(a) && !a.hasPrefix("simulated") && Self.told.insert(n.tag + " " + a).inserted { NSLog("%@", "blinkrun doesn't read \"\(a)\" of <\(n.tag)>, which \(file.name) says") }
    }
}
extension Bundle {
    /// The module that is in it: the app's own, or that of a package, whose folder is called after both.
    fileprivate var ownModule: String? {
        let n = (bundlePath as NSString).lastPathComponent
        if let u = n.firstIndex(of: "_"), n.hasSuffix(".bundle") { return String(n[n.index(after: u)...].dropLast(7)) }
        return (infoDictionary?["CFBundleExecutable"] as? String).map { String($0.map { $0.isLetter || $0.isNumber ? $0 : "_" }) }
    }
}
