import CoreGraphics

// Views in an archive of `NSKeyedArchiver`'s: old code makes a copy of one that way. What each kind of view says of itself is in
// one table, under the names of Apple's where these are known. A kind that isn't in it says so, and nothing is left out in silence.

@MainActor private struct PackedPart {
    let writes: (UIView, NSCoder) -> Void, reads: (UIView, NSCoder) -> Void
    /// Something is only written where it isn't as usual.
    static func one<V: UIView, T: Equatable>(_ k: String, _ p: ReferenceWritableKeyPath<V, T>, _ usual: T, _ write: @escaping (NSCoder, T) -> Void, _ read: @escaping (NSCoder) -> T?) -> PackedPart {
        PackedPart(writes: { v, c in let x = (v as! V)[keyPath: p]; if x != usual { write(c, x) } }, reads: { v, c in if c.containsValue(forKey: k), let x = read(c) { (v as! V)[keyPath: p] = x } })
    }
    static func flag<V: UIView>(_ k: String, _ p: ReferenceWritableKeyPath<V, Bool>, _ usual: Bool) -> PackedPart { one(k, p, usual, { $0.encode($1, forKey: k) }, { $0.decodeBool(forKey: k) }) }
    static func whole<V: UIView>(_ k: String, _ p: ReferenceWritableKeyPath<V, Int>, _ usual: Int) -> PackedPart { one(k, p, usual, { $0.encode($1, forKey: k) }, { $0.decodeInteger(forKey: k) }) }
    static func number<V: UIView, N: BinaryFloatingPoint>(_ k: String, _ p: ReferenceWritableKeyPath<V, N>, _ usual: N) -> PackedPart { one(k, p, usual, { $0.encode(Double($1), forKey: k) }, { N($0.decodeDouble(forKey: k)) }) }
    static func choice<V: UIView, E: RawRepresentable & Equatable>(_ k: String, _ p: ReferenceWritableKeyPath<V, E>, _ usual: E) -> PackedPart where E.RawValue: BinaryInteger { one(k, p, usual, { $0.encode(Int($1.rawValue), forKey: k) }, { E(rawValue: E.RawValue($0.decodeInteger(forKey: k))) }) }
    static func words<V: UIView>(_ k: String, _ p: ReferenceWritableKeyPath<V, String?>) -> PackedPart { one(k, p, nil, { $0.encode($1, forKey: k) }, { $0.decodeObject(forKey: k) as? String }) }
    static func thing<V: UIView, T: NSObject>(_ k: String, _ p: ReferenceWritableKeyPath<V, T?>) -> PackedPart { one(k, p, nil, { $0.encode($1, forKey: k) }, { $0.decodeObject(forKey: k) as? T }) }
    static func size<V: UIView>(_ k: String, _ p: ReferenceWritableKeyPath<V, CGSize>) -> PackedPart { one(k, p, .zero, { $0.encode($1, forKey: k) }, { $0.decodeCGSize(forKey: k) }) }
    static func insets<V: UIView>(_ k: String, _ p: ReferenceWritableKeyPath<V, UIEdgeInsets>) -> PackedPart { one(k, p, .zero, { $0.encode(CGRect(x: $1.left, y: $1.top, width: $1.right, height: $1.bottom), forKey: k) }, { let r = $0.decodeCGRect(forKey: k); return UIEdgeInsets(top: r.origin.y, left: r.origin.x, bottom: r.size.height, right: r.size.width) }) }

    /// Whether what is in it is its own, which another one makes for itself
    static let whole: [UIView.Type] = [UILabel.self, UIImageView.self, UISwitch.self, UISlider.self, UITextField.self, UIProgressView.self, UIActivityIndicatorView.self]
    static let all: [(kind: UIView.Type, has: [PackedPart])] = [
        (UIView.self, [
            number("UIAlpha", \UIView.alpha, 1), flag("UIHidden", \UIView.isHidden, false), flag("UIClipsToBounds", \UIView.clipsToBounds, false), choice("UIContentMode", \UIView.contentMode, .scaleToFill), whole("UITag", \UIView.tag, 0),
            one("UIAutoresizingMask", \UIView.autoresizingMask, [], { $0.encode(Int($1.rawValue), forKey: "UIAutoresizingMask") }, { UIView.AutoresizingMask(rawValue: UInt($0.decodeInteger(forKey: "UIAutoresizingMask"))) }), flag("UIAutoresizesSubviews", \UIView.autoresizesSubviews, true),
            flag("UIMultipleTouchEnabled", \UIView.isMultipleTouchEnabled, false), flag("UIExclusiveTouch", \UIView.isExclusiveTouch, false), choice("UIOverrideUserInterfaceStyle", \UIView.overrideUserInterfaceStyle, .unspecified),
            choice("UISemanticContentAttribute", \UIView.semanticContentAttribute, .unspecified), flag("UIPreservesSuperviewLayoutMargins", \UIView.preservesSuperviewLayoutMargins, false), flag("UIInsetsLayoutMarginsFromSafeArea", \UIView.insetsLayoutMarginsFromSafeArea, true), words("UIRestorationIdentifier", \UIView.restorationIdentifier)]),
        (UILabel.self, [
            thing("UIFont", \UILabel.font), thing("UITextColor", \UILabel.textColor), choice("UITextAlignment", \UILabel.textAlignment, .natural), whole("UINumberOfLines", \UILabel.numberOfLines, 1), choice("UILineBreakMode", \UILabel.lineBreakMode, .byTruncatingTail),
            flag("UIAdjustsFontSizeToFit", \UILabel.adjustsFontSizeToFitWidth, false), number("UIMinimumScaleFactor", \UILabel.minimumScaleFactor, 0), number("UIPreferredMaxLayoutWidth", \UILabel.preferredMaxLayoutWidth, 0), flag("UIEnabled", \UILabel.isEnabled, true), choice("UIBaselineAdjustment", \UILabel.baselineAdjustment, .alignBaselines),
            flag("UIAdjustsFontForContentSizeCategory", \UILabel.adjustsFontForContentSizeCategory, false), thing("UIHighlightedColor", \UILabel.highlightedTextColor), thing("UIShadowColor", \UILabel.shadowColor), one("UIShadowOffset", \UILabel.shadowOffset, CGSize(width: 0, height: -1), { $0.encode($1, forKey: "UIShadowOffset") }, { $0.decodeCGSize(forKey: "UIShadowOffset") }), flag("UIHighlighted", \UILabel.isHighlighted, false)]),
        (UIImageView.self, [thing("UIImage", \UIImageView.image), thing("UIHighlightedImage", \UIImageView.highlightedImage), flag("UIHighlighted", \UIImageView.isHighlighted, false)]),
        (UIStackView.self, [
            choice("UIStackViewAxis", \UIStackView.axis, .horizontal), choice("UIStackViewDistribution", \UIStackView.distribution, .fill), choice("UIStackViewAlignment", \UIStackView.alignment, .fill), number("UIStackViewSpacing", \UIStackView.spacing, 0),
            flag("UIStackViewBaselineRelative", \UIStackView.isBaselineRelativeArrangement, false), flag("UIStackViewLayoutMarginsRelative", \UIStackView.isLayoutMarginsRelativeArrangement, false)]),
        (UIControl.self, [
            flag("UIEnabled", \UIControl.isEnabled, true), flag("UISelected", \UIControl.isSelected, false), flag("UIHighlighted", \UIControl.isHighlighted, false), choice("UIContentVerticalAlignment", \UIControl.contentVerticalAlignment, .center), choice("UIContentHorizontalAlignment", \UIControl.contentHorizontalAlignment, .center)]),
        (UIButton.self, [insets("UIContentEdgeInsets", \UIButton.contentEdgeInsets), insets("UITitleEdgeInsets", \UIButton.titleEdgeInsets), insets("UIImageEdgeInsets", \UIButton.imageEdgeInsets)]),
        (UISwitch.self, [flag("UISwitchOn", \UISwitch.isOn, false), thing("UISwitchOnTintColor", \UISwitch.onTintColor), thing("UISwitchThumbTintColor", \UISwitch.thumbTintColor)]),
        (UISlider.self, [number("UIMinValue", \UISlider.minimumValue, 0), number("UIMaxValue", \UISlider.maximumValue, 1), number("UIValue", \UISlider.value, 0), flag("UIContinuous", \UISlider.isContinuous, true), thing("UIMinimumTrackTintColor", \UISlider.minimumTrackTintColor), thing("UIMaximumTrackTintColor", \UISlider.maximumTrackTintColor), thing("UIThumbTintColor", \UISlider.thumbTintColor)]),
        (UIProgressView.self, [choice("UIProgressViewStyle", \UIProgressView.progressViewStyle, .default), number("UIProgress", \UIProgressView.progress, 0), thing("UIProgressTintColor", \UIProgressView.progressTintColor), thing("UITrackTintColor", \UIProgressView.trackTintColor)]),
        (UIActivityIndicatorView.self, [choice("UIActivityIndicatorViewStyle", \UIActivityIndicatorView.style, .medium), flag("UIHidesWhenStopped", \UIActivityIndicatorView.hidesWhenStopped, true), thing("UIColor", \UIActivityIndicatorView.color)]),
        (UITextField.self, [
            words("UIText", \UITextField.text), words("UIPlaceholder", \UITextField.placeholder), thing("UIFont", \UITextField.font), thing("UITextColor", \UITextField.textColor), choice("UITextAlignment", \UITextField.textAlignment, .natural), choice("UIBorderStyle", \UITextField.borderStyle, .none), choice("UIClearButtonMode", \UITextField.clearButtonMode, .never),
            flag("UISecureTextEntry", \UITextField.isSecureTextEntry, false), choice("UIKeyboardType", \UITextField.keyboardType, .default), choice("UIReturnKeyType", \UITextField.returnKeyType, .default), choice("UIAutocapitalizationType", \UITextField.autocapitalizationType, .sentences), choice("UIAutocorrectionType", \UITextField.autocorrectionType, .default)]),
    ]
}

extension UIView: NSCoding {
    @objc open func encode(with c: NSCoder) {
        // The nearest of our own kinds has to be one that is known by heart.
        let own = sequence(first: type(of: self) as AnyClass, next: { ($0 as? NSObject.Type)?.superclass() }).first { let n = NSStringFromClass($0); return !n.contains(".") && !n.hasPrefix("_Tt") }, name = own.map { NSStringFromClass($0) } ?? "UIView"
        guard PackedPart.all.contains(where: { $0.kind as AnyClass === own }) else { unready("a \(name) in an archive") }
        for k in PackedPart.all where isKind(of: k.kind) { for one in k.has { one.writes(self, c) } }
        c.encode(bounds, forKey: "UIBounds")
        c.encode(center, forKey: "UICenter")
        let t = transform
        if !t.isIdentity { c.encode([t.a, t.b, t.c, t.d, t.tx, t.ty].map { NSNumber(value: Double($0)) } as NSArray, forKey: "UITransform") }
        c.encode(isOpaque, forKey: "UIOpaque")
        if !isUserInteractionEnabled { c.encode(true, forKey: "UIUserInteractionDisabled") }
        if let backgroundColor { c.encode(backgroundColor, forKey: "UIBackgroundColor") }
        if let givenTint { c.encode(givenTint, forKey: "UITintColor") }
        if let m = tied?.margins { c.encode(CGRect(x: m.left, y: m.top, width: m.right, height: m.bottom), forKey: "UILayoutMargins") }
        if let m = tied?.ways { c.encode(CGRect(x: m.leading, y: m.top, width: m.trailing, height: m.bottom), forKey: "UIDirectionalLayoutMargins") }
        if !translatesAutoresizingMaskIntoConstraints { c.encode(true, forKey: "UIViewDoesNotTranslateAutoresizingMaskIntoConstraints") }
        for (k, a) in [("Horizontal", NSLayoutConstraint.Axis.horizontal), ("Vertical", .vertical)] {
            if tied?.hugs[a.rawValue] != nil { c.encode(Double(contentHuggingPriority(for: a).rawValue), forKey: "UIViewContent\(k)HuggingPriority") }
            if tied?.resists[a.rawValue] != nil { c.encode(Double(contentCompressionResistancePriority(for: a).rawValue), forKey: "UIViewContent\(k)CompressionResistancePriority") }
        }
        if let l = self as? UILabel { if l.isRich { c.encode(l.attributedText, forKey: "UIAttributedText") } else if let t = l.text { c.encode(t, forKey: "UIText") } }
        (self as? UIButton)?.writes(c)
        let rules = constraints.map { $0.says(in: self) as NSDictionary }
        if !rules.isEmpty { c.encode(rules as NSArray, forKey: "UIViewAutolayoutConstraints") }
        if PackedPart.whole.contains(where: { isKind(of: $0) }) { return }
        let inside = subviews.filter { v in !(self is UIButton) || !(v is UILabel || v is UIImageView) }
        if !inside.isEmpty { c.encode(inside as NSArray, forKey: "UISubviews") }
        if let s = self as? UIStackView, !s.arrangedSubviews.isEmpty { c.encode(s.arrangedSubviews.map { v in NSNumber(value: inside.firstIndex { $0 === v } ?? 0) } as NSArray, forKey: "UIStackViewArrangedSubviews") }
    }
    /// What was written of it comes back, before anything else has its turn that makes one out of an archive.
    final func unpacks(_ c: NSCoder) {
        for k in PackedPart.all where isKind(of: k.kind) { for one in k.has { one.reads(self, c) } }
        if let b = c.decodeObject(forKey: "UIAttributedText") as? NSAttributedString, let l = self as? UILabel { l.attributedText = b } else if let t = c.decodeObject(forKey: "UIText") as? String, let l = self as? UILabel { l.text = t }
        bounds = c.decodeCGRect(forKey: "UIBounds")
        center = c.decodeCGPoint(forKey: "UICenter")
        if let n = (c.decodeObject(forKey: "UITransform") as? [NSNumber])?.map({ CGFloat($0.doubleValue) }), n.count == 6 { transform = CGAffineTransform(a: n[0], b: n[1], c: n[2], d: n[3], tx: n[4], ty: n[5]) }
        isOpaque = c.decodeBool(forKey: "UIOpaque")
        isUserInteractionEnabled = !c.decodeBool(forKey: "UIUserInteractionDisabled")
        backgroundColor = c.decodeObject(forKey: "UIBackgroundColor") as? UIColor
        if let t = c.decodeObject(forKey: "UITintColor") as? UIColor { tintColor = t }
        if c.containsValue(forKey: "UILayoutMargins") { let r = c.decodeCGRect(forKey: "UILayoutMargins"); layoutMargins = UIEdgeInsets(top: r.origin.y, left: r.origin.x, bottom: r.size.height, right: r.size.width) }
        if c.containsValue(forKey: "UIDirectionalLayoutMargins") { let r = c.decodeCGRect(forKey: "UIDirectionalLayoutMargins"); directionalLayoutMargins = NSDirectionalEdgeInsets(top: r.origin.y, leading: r.origin.x, bottom: r.size.height, trailing: r.size.width) }
        for (k, a) in [("Horizontal", NSLayoutConstraint.Axis.horizontal), ("Vertical", .vertical)] {
            if c.containsValue(forKey: "UIViewContent\(k)HuggingPriority") { setContentHuggingPriority(UILayoutPriority(Float(c.decodeDouble(forKey: "UIViewContent\(k)HuggingPriority"))), for: a) }
            if c.containsValue(forKey: "UIViewContent\(k)CompressionResistancePriority") { setContentCompressionResistancePriority(UILayoutPriority(Float(c.decodeDouble(forKey: "UIViewContent\(k)CompressionResistancePriority"))), for: a) }
        }
        (self as? UIButton)?.reads(c)
        let inside = c.decodeObject(forKey: "UISubviews") as? [UIView] ?? []
        for v in inside { addSubview(v) }
        if let s = self as? UIStackView { for n in c.decodeObject(forKey: "UIStackViewArrangedSubviews") as? [NSNumber] ?? [] { s.addArrangedSubview(inside[n.intValue]) } }
        if c.decodeBool(forKey: "UIViewDoesNotTranslateAutoresizingMaskIntoConstraints") { translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate((c.decodeObject(forKey: "UIViewAutolayoutConstraints") as? [[String: Any]] ?? []).compactMap { NSLayoutConstraint.of($0, in: self) })
    }
}

extension NSLayoutConstraint {
    private static let guides = ["UIViewSafeAreaLayoutGuide", "UIViewLayoutMarginsGuide", "UIViewReadableContentGuide"]
    /// An end is a view by the way down to it, and one of the guides that every view has by that view and its name.
    private static func way(_ o: AnyObject?, in top: UIView) -> [String: Any]? {
        guard let o else { return [:] }
        let g = o as? UILayoutGuide
        if let g, !guides.contains(g.identifier) { unready("a constraint to a guide of an app's own in an archive") }
        guard var v = o as? UIView ?? g?.owningView else { return nil }
        var way: [NSNumber] = []
        while v !== top { guard let s = v.superview, let i = s.subviews.firstIndex(where: { $0 === v }) else { return nil }; way.insert(NSNumber(value: i), at: 0); v = s }
        return g.map { ["way": way, "guide": $0.identifier] } ?? ["way": way]
    }
    private static func end(_ d: [String: Any]?, in top: UIView) -> AnyObject? {
        guard let way = d?["way"] as? [NSNumber] else { return nil }
        var v = top
        for n in way { guard n.intValue < v.subviews.count else { return nil }; v = v.subviews[n.intValue] }
        return switch d?["guide"] as? String { case guides[0]: v.safeAreaLayoutGuide; case guides[1]: v.layoutMarginsGuide; case guides[2]: v.readableContentGuide; default: v }
    }
    fileprivate func says(in v: UIView) -> [String: Any] {
        if spans != nil { unready("a constraint between distances in an archive") }
        var d: [String: Any] = ["first": firstAttribute.rawValue, "second": secondAttribute.rawValue, "relation": relation.rawValue, "multiplier": Double(multiplier), "constant": Double(constant), "priority": Double(priority.rawValue)]
        (d["a"], d["b"], d["name"]) = (Self.way(firstItem, in: v), Self.way(secondItem, in: v), identifier)
        return d
    }
    fileprivate static func of(_ d: [String: Any], in v: UIView) -> NSLayoutConstraint? {
        func n(_ k: String) -> Double { (d[k] as? NSNumber)?.doubleValue ?? 0 }
        guard let a = end(d["a"] as? [String: Any], in: v), let first = Attribute(rawValue: Int(n("first"))), let second = Attribute(rawValue: Int(n("second"))), let r = Relation(rawValue: Int(n("relation"))) else { return nil }
        let c = NSLayoutConstraint(item: a, attribute: first, relatedBy: r, toItem: end(d["b"] as? [String: Any], in: v), attribute: second, multiplier: CGFloat(n("multiplier")), constant: CGFloat(n("constant")))
        (c.priority, c.identifier) = (UILayoutPriority(Float(n("priority"))), d["name"] as? String)
        return c
    }
}
