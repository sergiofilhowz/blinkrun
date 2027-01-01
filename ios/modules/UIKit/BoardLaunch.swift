// The launch screen: what is on the screen from the touch of an app's icon until the app has a picture of its own. An iPhone takes a
// picture of it when the app is installed, so that no line of the app's has a part in it.

@MainActor enum BoardLaunch {
    private final class Still: UIViewController {
        let info: [String: Any]
        init(_ i: [String: Any]) { info = i; super.init(nibName: nil, bundle: nil) }
        required init?(coder: NSCoder) { nil }
        override var prefersStatusBarHidden: Bool { info["UIStatusBarHidden"] as? Bool ?? false }
        override var preferredStatusBarStyle: UIStatusBarStyle { ["UIStatusBarStyleLightContent": .lightContent, "UIStatusBarStyleDarkContent": .darkContent][info["UIStatusBarStyle"] as? String ?? ""] ?? .default }
        override func loadView() {
            view = UIView(frame: UIScreen.main.bounds)
            view.backgroundColor = .systemBackground
        }
        /// What the dictionary `UILaunchScreen` has in place of a storyboard: a colour, and a picture in the middle
        func says(_ look: [String: Any]) {
            if let c = (look["UIColorName"] as? String).flatMap({ UIColor(named: $0) }) { view.backgroundColor = c }
            guard let i = (look["UIImageName"] as? String).flatMap({ UIImage(named: $0) }) else { return }
            let v = UIImageView(image: i), safe = look["UIImageRespectsSafeAreaInsets"] as? Bool == true
            v.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(v)
            NSLayoutConstraint.activate([v.centerXAnchor.constraint(equalTo: safe ? view.safeAreaLayoutGuide.centerXAnchor : view.centerXAnchor), v.centerYAnchor.constraint(equalTo: safe ? view.safeAreaLayoutGuide.centerYAnchor : view.centerYAnchor)])
        }
        func holds(_ c: UIViewController) {
            addChild(c)
            c.view.frame = view.bounds
            view.addSubview(c.view)
            c.didMove(toParent: self)
        }
    }
    /// A window with it, for who takes the picture; nil for an app that has none
    static func window() -> UIWindow? {
        let info = Bundle.main.infoDictionary ?? [:], name = info["UILaunchStoryboardName"] as? String, look = info["UILaunchScreen"] as? [String: Any]
        guard name != nil || look != nil, let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return nil }
        let w = UIWindow(windowScene: scene), still = Still(info)
        if let name, Bundle.main.path(forResource: name, ofType: "storyboard") != nil { if let c = UIStoryboard(name: name, bundle: nil).instantiateInitialViewController() { still.holds(c) } }
        else if let name, Bundle.main.path(forResource: name, ofType: "xib") != nil { if let v = UINib(nibName: name, bundle: nil).instantiate(withOwner: nil).lazy.compactMap({ $0 as? UIView }).first { v.frame = still.view.bounds; still.view.addSubview(v) } }
        else if let look { still.says(look) }
        w.rootViewController = still
        return w
    }
}
