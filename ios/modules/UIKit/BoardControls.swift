import CoreGraphics

// What a file of Interface Builder says of controls, of fields and of what is in bars.

extension BoardCoder {
    func read(_ c: UIControl) {
        let n = at
        if let b = n.bool("enabled") { c.isEnabled = b }
        if let b = n.bool("selected") { c.isSelected = b }
        if let b = n.bool("highlighted") { c.isHighlighted = b }
        if let a = pick(n["contentHorizontalAlignment"], ["center", "left", "right", "fill", "leading", "trailing"]) { c.contentHorizontalAlignment = UIControl.ContentHorizontalAlignment(rawValue: a) ?? .center }
        if let a = pick(n["contentVerticalAlignment"], ["center", "top", "bottom", "fill"]) { c.contentVerticalAlignment = UIControl.ContentVerticalAlignment(rawValue: a) ?? .center }
    }

    // MARK: Buttons

    private static let kinds: [String: UIButton.ButtonType] = ["custom": .custom, "roundedRect": .system, "system": .system, "detailDisclosure": .detailDisclosure, "infoLight": .infoLight, "infoDark": .infoDark, "contactAdd": .contactAdd, "close": .close]
    var buttonType: UIButton.ButtonType { at["buttonType"].flatMap { Self.kinds[$0] } ?? .custom }
    func read(_ b: UIButton) {
        let n = at
        // The 18 points that were once every button's own size are 17 now.
        let own = n.kid("fontDescription"), old = own?["type"] == "system" && own?.number("pointSize") == 18 && own?["weight"] == nil
        b.titleLabel?.font = old ? .systemFont(ofSize: 17) : font(n, "fontDescription") ?? .systemFont(ofSize: b.buttonType == .custom ? 18 : 15)
        if let m = pick(n["lineBreakMode"], ["wordWrap", "characterWrap", "clip", "headTruncation", "tailTruncation", "middleTruncation"]) { b.titleLabel?.lineBreakMode = NSLineBreakMode(rawValue: m)! }
        if let i = n.kid("contentEdgeInsets") { b.contentEdgeInsets = insets(i) }
        if let i = n.kid("titleEdgeInsets") { b.titleEdgeInsets = insets(i) }
        if let i = n.kid("imageEdgeInsets") { b.imageEdgeInsets = insets(i) }
        if let on = n.bool("showsMenuAsPrimaryAction") { b.showsMenuAsPrimaryAction = on }
        if let on = n.bool("changesSelectionAsPrimaryAction") { b.changesSelectionAsPrimaryAction = on }
        if let on = n.bool("pointerInteraction") { _ = on }
        if n.kid("menu") != nil { unready("the menu of a button in \(file.name)") as Void }
        let look = n.kid("configuration")
        for s in n.each("state") {
            let state: UIControl.State = switch s.key { case "highlighted": .highlighted; case "disabled": .disabled; case "selected": .selected; case "focused": .focused; default: .normal }
            // What a configuration says itself counts.
            if look?["title"] == nil || state != .normal, let t = words(s, "title", (s.key ?? "normal") + "Title"), !t.isEmpty { b.setTitle(t, for: state) }
            if let a = attributed(s, "attributedTitle") { b.setAttributedTitle(a, for: state) }
            if let c = color(s, "titleColor") { b.setTitleColor(c, for: state) }
            if let c = color(s, "titleShadowColor") { _ = c }
            if var i = image(s, "image") {
                if let l = symbolConfiguration(s, "preferredSymbolConfiguration") ?? symbolConfiguration(s, "preferredSymbolConfigurationForImage") { i = i.applyingSymbolConfiguration(l) ?? i }
                b.setImage(i, for: state)
            }
            if let i = image(s, "backgroundImage") { b.setBackgroundImage(i, for: state) }
            tell(s)
        }
        if let look { b.configuration = configuration(look) }
    }
    private func configuration(_ n: BoardNode) -> UIButton.Configuration {
        var c: UIButton.Configuration = switch n["style"] {
        case "gray": .gray()
        case "tinted": .tinted()
        case "filled": .filled()
        case "borderless": .borderless()
        case "bordered": .bordered()
        case "borderedTinted": .borderedTinted()
        case "borderedProminent": .borderedProminent()
        case "glass": .glass()
        case "prominentGlass": .prominentGlass()
        case "clearGlass": .clearGlass()
        case "prominentClearGlass": .prominentClearGlass()
        case nil, "plain": .plain()
        default: unready("a button's look that is called \(n["style"]!), which \(file.name) has")
        }
        if let s = pick(n["buttonSize"], ["medium", "small", "mini", "large"]) { c.buttonSize = [.medium, .small, .mini, .large][s] }
        if let s = pick(n["cornerStyle"], ["fixed", "dynamic", "small", "medium", "large", "capsule"]) { c.cornerStyle = [.fixed, .dynamic, .small, .medium, .large, .capsule][s] }
        if let t = words(n, "title", "configuration.title") { c.title = t }
        if let t = words(n, "subtitle", "configuration.subtitle") { c.subtitle = t }
        if let a = attributed(n, "attributedTitle") { c.attributedTitle = AttributedString(a) }
        if let a = attributed(n, "attributedSubtitle") { c.attributedSubtitle = AttributedString(a) }
        if let f = font(n, "titleFontDescription") { c.titleTextAttributesTransformer = .init { var a = $0; a.font = f; return a } }
        if let f = font(n, "subtitleFontDescription") { c.subtitleTextAttributesTransformer = .init { var a = $0; a.font = f; return a } }
        if let i = image(n, "image") { c.image = i }
        if let l = symbolConfiguration(n, "preferredSymbolConfigurationForImage") { c.preferredSymbolConfigurationForImage = l }
        if let p = pick(n["imagePlacement"], ["top", "leading", "bottom", "trailing", "all", "none"]) { c.imagePlacement = [.top, .leading, .bottom, .trailing, .all, []][p] }
        if let p = n.number("imagePadding") { c.imagePadding = p }
        if let p = n.number("titlePadding") { c.titlePadding = p }
        if let a = pick(n["titleAlignment"], ["automatic", "leading", "center", "trailing"]) { c.titleAlignment = [.automatic, .leading, .center, .trailing][a] }
        if let on = n.bool("showsActivityIndicator") { c.showsActivityIndicator = on }
        if let i = pick(n["indicator"], ["automatic", "none", "popup"]) { c.indicator = [.automatic, .none, .popup][i] }
        if let x = color(n, "baseForegroundColor") { c.baseForegroundColor = x }
        if let x = color(n, "baseBackgroundColor") { c.baseBackgroundColor = x }
        if let i = n.kid("contentInsets") { c.contentInsets = directional(i) }
        if let b = n.kid("background") {
            if let x = color(b, "backgroundColor") { c.background.backgroundColor = x }
            if let x = color(b, "strokeColor") { c.background.strokeColor = x }
            if let w = b.number("strokeWidth") { c.background.strokeWidth = w }
            if let w = b.number("strokeOutset") { c.background.strokeOutset = w }
            if let r = b.number("cornerRadius") { c.background.cornerRadius = r }
            if let i = image(b, "image") { c.background.image = i }
            if let i = b.kid("backgroundInsets") { c.background.backgroundInsets = directional(i) }
            if let m = pick(b["imageContentMode"], Self.modes) { c.background.imageContentMode = UIView.ContentMode(rawValue: m)! }
            tell(b)
        }
        tell(n)
        return c
    }

    // MARK: The small ones

    func read(_ s: UISwitch) {
        if let on = at.bool("on") { s.isOn = on }
        if let c = color(at, "onTintColor") { s.onTintColor = c }
        if let c = color(at, "thumbTintColor") { s.thumbTintColor = c }
    }
    func read(_ s: UISlider) {
        if let v = at.number("minValue") { s.minimumValue = Float(v) }
        if let v = at.number("maxValue") { s.maximumValue = Float(v) }
        if let v = at.number("value") { s.value = Float(v) }
        if let b = at.bool("continuous") { s.isContinuous = b }
        if let c = color(at, "minimumTrackTintColor") { s.minimumTrackTintColor = c }
        if let c = color(at, "maximumTrackTintColor") { s.maximumTrackTintColor = c }
        if let c = color(at, "thumbTintColor") { s.thumbTintColor = c }
        if let i = image(at, "minimumValueImage") { s.minimumValueImage = i }
        if let i = image(at, "maximumValueImage") { s.maximumValueImage = i }
    }
    func read(_ s: UIStepper) {
        if let v = at.number("minimumValue") { s.minimumValue = Double(v) }
        if let v = at.number("maximumValue") { s.maximumValue = Double(v) }
        if let v = at.number("stepValue") { s.stepValue = Double(v) }
        if let v = at.number("value") { s.value = Double(v) }
        if let b = at.bool("continuous") { s.isContinuous = b }
        if let b = at.bool("autorepeat") { s.autorepeat = b }
        if let b = at.bool("wraps") { s.wraps = b }
    }
    func read(_ s: UISegmentedControl) {
        for (i, one) in at.all("segments").enumerated() {
            if let p = image(one, "image") { s.insertSegment(with: p, at: i, animated: false) } else { s.insertSegment(withTitle: file.words(one["title"], at.id, "segmentTitles[\(i)]"), at: i, animated: false) }
            if let b = one.bool("enabled") { s.setEnabled(b, forSegmentAt: i) }
            if let w = one.number("width") { s.setWidth(w, forSegmentAt: i) }
            if let o = one.kid("contentOffset") { s.setContentOffset(size(o), forSegmentAt: i) }
            tell(one)
        }
        if let i = at.whole("selectedSegmentIndex") { s.selectedSegmentIndex = i }
        if let b = at.bool("momentary") { s.isMomentary = b }
        if let b = at.bool("apportionsSegmentWidthsByContent") { s.apportionsSegmentWidthsByContent = b }
        if let c = color(at, "selectedSegmentTintColor") { s.selectedSegmentTintColor = c }
    }
    func read(_ p: UIProgressView) {
        if let s = pick(at["progressViewStyle"], ["default", "bar"]) { p.progressViewStyle = UIProgressView.Style(rawValue: s)! }
        if let v = at.number("progress") { p.progress = Float(v) }
        if let c = color(at, "progressTintColor") { p.progressTintColor = c }
        if let c = color(at, "trackTintColor") { p.trackTintColor = c }
        if let i = image(at, "progressImage") { p.progressImage = i }
        if let i = image(at, "trackImage") { p.trackImage = i }
    }
    func read(_ a: UIActivityIndicatorView) {
        // The names of three that there were before there was a dark mode
        switch at["style"] {
        case "large": a.style = .large
        case "whiteLarge": (a.style, a.color) = (.large, .white)
        case "white": a.color = .white
        case "gray": a.color = .gray
        default: break
        }
        if let c = color(at, "color") { a.color = c }
        a.hidesWhenStopped = at.bool("hidesWhenStopped") ?? false
        if at.bool("animating") == true { a.startAnimating() } else if a.hidesWhenStopped { a.isHidden = true }
    }
    func read(_ p: UIPageControl) {
        if let n = at.whole("numberOfPages") { p.numberOfPages = n }
        if let n = at.whole("currentPage") { p.currentPage = n }
        if let b = at.bool("hidesForSinglePage") { p.hidesForSinglePage = b }
        if let c = color(at, "pageIndicatorTintColor") { p.pageIndicatorTintColor = c }
        if let c = color(at, "currentPageIndicatorTintColor") { p.currentPageIndicatorTintColor = c }
    }
    func read(_ d: UIDatePicker) {
        if let m = pick(at["datePickerMode"], ["time", "date", "dateAndTime", "countDownTimer", "yearAndMonth"]) { d.datePickerMode = UIDatePicker.Mode(rawValue: m)! }
        if let s = pick(at["style"], ["automatic", "wheels", "compact", "inline"]) { d.preferredDatePickerStyle = UIDatePickerStyle(rawValue: s)! }
        if let m = at.whole("minuteInterval") { d.minuteInterval = m }
        if let l = at.kid("locale")?["localeIdentifier"] { d.locale = Locale(identifier: l) }
        if let z = at.kid("timeZone")?["name"] { d.timeZone = TimeZone(identifier: z) }
        func day(_ k: String) -> Date? { at.kid(k)?["timeIntervalSinceReferenceDate"].flatMap { Double($0) }.map { Date(timeIntervalSinceReferenceDate: $0) } }
        if let t = day("minimumDate") { d.minimumDate = t }
        if let t = day("maximumDate") { d.maximumDate = t }
        // Without a word about it the day is that of who drew it, and today is meant.
        if at.bool("useCurrentDate") == false, let t = day("date") { d.date = t }
        if let s = at.number("countDownDuration") ?? at.number("countdownDuration"), d.datePickerMode == .countDownTimer { d.countDownDuration = Double(s) }
    }

    // MARK: Words that somebody writes

    func traits(_ n: BoardNode, _ t: some UITextInputTraits) {
        guard let n = n.kid("textInputTraits") else { return }
        t.autocapitalizationType = UITextAutocapitalizationType(rawValue: pick(n["autocapitalizationType"], ["none", "words", "sentences", "allCharacters"]) ?? 0)!
        let three = ["default", "no", "yes"]
        if let v = pick(n["autocorrectionType"], three) { t.autocorrectionType = UITextAutocorrectionType(rawValue: v)! }
        if let v = pick(n["spellCheckingType"], three) { t.spellCheckingType = UITextSpellCheckingType(rawValue: v)! }
        if let v = pick(n["smartDashesType"], three) { t.smartDashesType = UITextSmartDashesType(rawValue: v)! }
        if let v = pick(n["smartQuotesType"], three) { t.smartQuotesType = UITextSmartQuotesType(rawValue: v)! }
        if let v = pick(n["smartInsertDeleteType"], three) { t.smartInsertDeleteType = UITextSmartInsertDeleteType(rawValue: v)! }
        if let v = pick(n["keyboardType"], ["default", "ASCIICapable", "numbersAndPunctuation", "URL", "numberPad", "phonePad", "namePhonePad", "emailAddress", "decimalPad", "twitter", "webSearch", "asciiCapableNumberPad"]) { t.keyboardType = UIKeyboardType(rawValue: v)! }
        if let v = pick(n["keyboardAppearance"], ["default", "dark", "light", "alert"]) { t.keyboardAppearance = v == 3 ? .dark : UIKeyboardAppearance(rawValue: v)! }
        if let v = pick(n["returnKeyType"], ["default", "go", "google", "join", "next", "route", "search", "send", "yahoo", "done", "emergencyCall", "continue"]) { t.returnKeyType = UIReturnKeyType(rawValue: v)! }
        if let b = n.bool("enablesReturnKeyAutomatically") { t.enablesReturnKeyAutomatically = b }
        if let b = n.bool("secureTextEntry") { t.isSecureTextEntry = b }
        if let s = n["textContentType"] { t.textContentType = UITextContentType(rawValue: s) }
        tell(n)
    }
    func read(_ f: UITextField) {
        let n = at
        f.borderStyle = UITextField.BorderStyle(rawValue: pick(n["borderStyle"], ["none", "line", "bezel", "roundedRect"]) ?? 0)!
        f.font = font(n, "fontDescription")
        if let c = color(n, "textColor") { f.textColor = c }
        f.textAlignment = NSTextAlignment(rawValue: pick(n["textAlignment"], ["left", "center", "right", "justified", "natural"]) ?? 0) ?? .natural
        traits(n, f)
        if let a = attributed(n, "attributedText") { f.attributedText = a }
        if let s = words(n, "text") { f.text = s }
        if let s = words(n, "placeholder") { f.placeholder = s }
        if let a = attributed(n, "attributedPlaceholder") { f.attributedPlaceholder = a }
        if let m = pick(n["clearButtonMode"], ["never", "whileEditing", "unlessEditing", "always"]) { f.clearButtonMode = UITextField.ViewMode(rawValue: m)! }
        if let b = n.bool("clearsOnBeginEditing") { f.clearsOnBeginEditing = b }
        f.adjustsFontSizeToFitWidth = n.bool("adjustsFontSizeToFit") ?? true
        if let m = n.number("minimumFontSize") { f.minimumFontSize = m }
        if let b = n.bool("adjustsFontForContentSizeCategory") { f.adjustsFontForContentSizeCategory = b }
        if let b = n.bool("allowsEditingTextAttributes") { f.allowsEditingTextAttributes = b }
    }
    func read(_ v: UITextView) {
        let n = at
        if let f = font(n, "fontDescription") { v.font = f }
        if let c = color(n, "textColor") { v.textColor = c }
        v.textAlignment = NSTextAlignment(rawValue: pick(n["textAlignment"], ["left", "center", "right", "justified", "natural"]) ?? 0) ?? .natural
        traits(n, v)
        if let a = attributed(n, "attributedText") { v.attributedText = a }
        if let s = words(n, "text") { v.text = s }
        if let b = n.bool("editable") { v.isEditable = b }
        if let b = n.bool("selectable") { v.isSelectable = b }
        if let b = n.bool("allowsEditingTextAttributes") { v.allowsEditingTextAttributes = b }
        if let b = n.bool("adjustsFontForContentSizeCategory") { v.adjustsFontForContentSizeCategory = b }
        if let d = n.kid("dataDetectorTypes") {
            var all: UIDataDetectorTypes = []
            for (k, one) in [("phoneNumber", UIDataDetectorTypes.phoneNumber), ("link", .link), ("address", .address), ("calendarEvent", .calendarEvent), ("shipmentTrackingNumber", .shipmentTrackingNumber), ("flightNumber", .flightNumber), ("lookupSuggestion", .lookupSuggestion)] where d.bool(k) == true { all.insert(one) }
            v.dataDetectorTypes = all
            tell(d)
        }
        if let i = n.kid("textContainerInset") { v.textContainerInset = insets(i) }
    }
    func read(_ b: UISearchBar) {
        let n = at
        if let s = pick(n["searchBarStyle"], ["default", "prominent", "minimal"]) { b.searchBarStyle = UISearchBar.Style(rawValue: s)! }
        if let s = pick(n["barStyle"], ["default", "black"]) { b.barStyle = UIBarStyle(rawValue: s)! }
        if let t = n.bool("translucent") { b.isTranslucent = t }
        if let c = color(n, "barTintColor") { b.barTintColor = c }
        if let s = words(n, "text"), !s.isEmpty { b.text = s }
        if let s = words(n, "placeholder") { b.placeholder = s }
        if let s = words(n, "prompt") { b.prompt = s }
        if let on = n.bool("showsSearchResultsButton") { b.showsSearchResultsButton = on }
        if let on = n.bool("searchResultsButtonSelected") { b.isSearchResultsButtonSelected = on }
        if let on = n.bool("showsBookmarkButton") { b.showsBookmarkButton = on }
        if let on = n.bool("showsCancelButton") { b.showsCancelButton = on }
        let all = n.all("scopeButtonTitles").enumerated().map { file.words($1.text, n.id, "scopeButtonTitles[\($0)]") ?? "" }
        if !all.isEmpty { b.scopeButtonTitles = all }
        if let on = n.bool("showsScopeBar") { b.showsScopeBar = on }
        if let i = image(n, "backgroundImage") { b.backgroundImage = i }
        if let i = image(n, "scopeBarBackgroundImage") { b.scopeBarBackgroundImage = i }
        traits(n, b)
    }

    // MARK: Bars and what is in them

    private func item(_ i: UIBarItem) {
        let n = at
        if let s = words(n, "title") { i.title = s }
        if let p = image(n, "image") { i.image = p }
        if let b = n.bool("enabled") { i.isEnabled = b }
        if let t = n.whole("tag") { i.tag = t }
        if let p = image(n, "landscapeImage") { i.landscapeImagePhone = p }
        if let p = image(n, "largeContentSizeImage") { i.largeContentSizeImage = p }
        if let e = n.kid("imageInsets") { i.imageInsets = insets(e) }
    }
    private static let buttons = ["done", "cancel", "edit", "save", "add", "flexibleSpace", "fixedSpace", "compose", "reply", "action", "organize", "bookmarks", "search", "refresh", "stop", "camera", "trash", "play", "pause", "rewind", "fastForward", "undo", "redo", "pageCurl", "close"]
    var barButton: UIBarButtonItem.SystemItem? { pick(at["systemItem"], Self.buttons).flatMap { UIBarButtonItem.SystemItem(rawValue: $0) } }
    func read(_ b: UIBarButtonItem) {
        stands(b)
        item(b)
        let n = at
        // Save and Done of the system, too, stand out only if the file says so.
        b.style = n["style"] == "done" ? .done : .plain
        if let w = n.number("width") { b.width = w }
        if let c = color(n, "tintColor") { b.tintColor = c }
        if let h = n.bool("hidden") { b.isHidden = h }
        // A view in the place of a button is the one thing in it.
        if let v = n.kid("customView"), let o = object(v) as? UIView { b.customView = o }
        if n.kid("menu") != nil { unready("the menu of a bar's button in \(file.name)") as Void }
    }
    private static let tabs = ["more", "favorites", "featured", "topRated", "recents", "contacts", "history", "bookmarks", "search", "downloads", "mostRecent", "mostViewed"]
    var tab: UITabBarItem.SystemItem? { pick(at["systemItem"], Self.tabs).flatMap { UITabBarItem.SystemItem(rawValue: $0) } }
    func read(_ t: UITabBarItem) {
        stands(t)
        item(t)
        if let p = image(at, "selectedImage") { t.selectedImage = p }
        if let s = words(at, "badgeValue") { t.badgeValue = s }
        if let c = color(at, "badgeColor") { t.badgeColor = c }
        if let o = at.kid("titlePositionAdjustment") { t.titlePositionAdjustment = UIOffset(horizontal: o.number("horizontal") ?? 0, vertical: o.number("vertical") ?? 0) }
    }
    func read(_ i: UINavigationItem) {
        stands(i)
        let n = at
        if let s = words(n, "title") { i.title = s }
        if let s = words(n, "prompt") { i.prompt = s }
        if let s = words(n, "backButtonTitle") { i.backButtonTitle = s }
        if let d = pick(n["largeTitleDisplayMode"], ["automatic", "always", "never"]) { i.largeTitleDisplayMode = UINavigationItem.LargeTitleDisplayMode(rawValue: d)! }
        if let b = n.bool("leftItemsSupplementBackButton") { i.leftItemsSupplementBackButton = b }
        if let b = n.bool("hidesBackButton") { i.hidesBackButton = b }
        for k in n.kids {
            switch (k.tag, k.key) {
            case ("barButtonItem", "backBarButtonItem"): i.backBarButtonItem = object(k) as? UIBarButtonItem
            case ("barButtonItem", "leftBarButtonItem"): i.leftBarButtonItem = object(k) as? UIBarButtonItem
            case ("barButtonItem", "rightBarButtonItem"): i.rightBarButtonItem = object(k) as? UIBarButtonItem
            case ("leftBarButtonItems", _): k.isSeen = true; i.leftBarButtonItems = k.kids.compactMap { object($0) as? UIBarButtonItem }
            case ("rightBarButtonItems", _): k.isSeen = true; i.rightBarButtonItems = k.kids.compactMap { object($0) as? UIBarButtonItem }
            case (_, "titleView"): i.titleView = object(k) as? UIView
            default: break
            }
        }
    }
    private func words(_ n: BoardNode, attributes key: String) -> [NSAttributedString.Key: Any]? {
        guard let t = n.kid(key) else { return nil }
        var all: [NSAttributedString.Key: Any] = [:]
        if let f = font(t, "fontDescription") ?? t.list("fontDescription").flatMap(font) { all[.font] = f }
        if let c = color(t, "textColor") { all[.foregroundColor] = c }
        return all
    }
    private func ground(_ n: BoardNode, _ key: String, _ a: UIBarAppearance) -> Bool {
        guard let k = n.kid(key) else { return false }
        switch k["backgroundType"] ?? k["configureWith"] { case "transparent": a.configureWithTransparentBackground(); case "opaque": a.configureWithOpaqueBackground(); default: break }
        if let c = color(k, "backgroundColor") { a.backgroundColor = c }
        if let c = color(k, "shadowColor") { a.shadowColor = c }
        if let b = a as? UINavigationBarAppearance {
            if let t = words(k, attributes: "titleTextAttributes") { b.titleTextAttributes = t }
            if let t = words(k, attributes: "largeTitleTextAttributes") { b.largeTitleTextAttributes = t }
        }
        tell(k)
        return true
    }
    func read(_ b: UINavigationBar) {
        let n = at
        if let on = n.bool("largeTitles") { b.prefersLargeTitles = on }
        if let on = n.bool("translucent") { b.isTranslucent = on }
        if let c = color(n, "barTintColor") { b.barTintColor = c }
        if let t = words(n, attributes: "titleTextAttributes") { b.titleTextAttributes = t }
        let (s, e, c) = (UINavigationBarAppearance(), UINavigationBarAppearance(), UINavigationBarAppearance())
        if ground(n, "standardAppearance", s) { b.standardAppearance = s }
        if ground(n, "scrollEdgeAppearance", e) { b.scrollEdgeAppearance = e }
        if ground(n, "compactAppearance", c) { b.compactAppearance = c }
        let all = n.all("items").compactMap { object($0) as? UINavigationItem }
        if !all.isEmpty { b.setItems(all, animated: false) }
    }
    func read(_ b: UIToolbar) {
        if let on = at.bool("translucent") { b.isTranslucent = on }
        if let c = color(at, "barTintColor") { b.barTintColor = c }
        let (s, e) = (UIToolbarAppearance(), UIToolbarAppearance())
        if ground(at, "standardAppearance", s) { b.standardAppearance = s }
        if ground(at, "scrollEdgeAppearance", e) { b.scrollEdgeAppearance = e }
        let all = at.all("items").compactMap { object($0) as? UIBarButtonItem }
        if !all.isEmpty { b.items = all }
    }
    func read(_ b: UITabBar) {
        if let on = at.bool("translucent") { b.isTranslucent = on }
        if let s = pick(at["barStyle"], ["default", "black"]) { b.barStyle = UIBarStyle(rawValue: s)! }
        if let p = pick(at["itemPositioning"], ["automatic", "fill", "centered"]) { b.itemPositioning = UITabBar.ItemPositioning(rawValue: p)! }
        if let c = color(at, "barTintColor") { b.barTintColor = c }
        if let c = color(at, "selectedImageTintColor") { b.tintColor = c }
        if let c = color(at, "unselectedItemTintColor") { b.unselectedItemTintColor = c }
        if let i = image(at, "backgroundImage") { b.backgroundImage = i }
        let (s, e) = (UITabBarAppearance(), UITabBarAppearance())
        if ground(at, "standardAppearance", s) { b.standardAppearance = s }
        if ground(at, "scrollEdgeAppearance", e) { b.scrollEdgeAppearance = e }
        let all = at.all("items").compactMap { object($0) as? UITabBarItem }
        if !all.isEmpty { b.items = all }
    }

    // MARK: Gestures

    func read(_ g: UIGestureRecognizer) {
        let n = at
        if let b = n.bool("enabled") { g.isEnabled = b }
        if let b = n.bool("cancelsTouchesInView") { g.cancelsTouchesInView = b }
        if let b = n.bool("delaysTouchesBegan") { g.delaysTouchesBegan = b }
        if let b = n.bool("delaysTouchesEnded") { g.delaysTouchesEnded = b }
        switch g {
        case let t as UITapGestureRecognizer:
            if let m = n.whole("numberOfTapsRequired") { t.numberOfTapsRequired = m }
            if let m = n.whole("numberOfTouchesRequired") { t.numberOfTouchesRequired = m }
        case let l as UILongPressGestureRecognizer:
            if let m = n.whole("numberOfTapsRequired") { l.numberOfTapsRequired = m }
            if let m = n.whole("numberOfTouchesRequired") { l.numberOfTouchesRequired = m }
            if let d = n.number("minimumPressDuration") { l.minimumPressDuration = Double(d) }
            if let d = n.number("allowableMovement") { l.allowableMovement = d }
        case let s as UISwipeGestureRecognizer:
            if let m = n.whole("numberOfTouchesRequired") { s.numberOfTouchesRequired = m }
            if let d = pick(n["direction"], ["right", "left", "up", "down"]) { s.direction = [.right, .left, .up, .down][d] }
        case let p as UIPanGestureRecognizer:
            if let m = n.whole("minimumNumberOfTouches") { p.minimumNumberOfTouches = m }
            if let m = n.whole("maximumNumberOfTouches") { p.maximumNumberOfTouches = m }
            if let e = p as? UIScreenEdgePanGestureRecognizer, let k = n.kid("edges") { e.edges = edges(k) }
        case let p as UIPinchGestureRecognizer: if let s = n.number("scale") { p.scale = s }
        case let r as UIRotationGestureRecognizer: if let a = n.number("rotation") { r.rotation = a }
        default: break
        }
    }
    func edges(_ k: BoardNode) -> UIRectEdge {
        var e: UIRectEdge = []
        for (n, one) in [("top", UIRectEdge.top), ("left", .left), ("bottom", .bottom), ("right", .right)] where k.bool(n) == true { e.insert(one) }
        return e
    }
}
