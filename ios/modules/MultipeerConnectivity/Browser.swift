// The sheet in which who holds the phone picks whom to invite. What it looks like and the words on it are ours.

@MainActor @preconcurrency @objc public protocol MCBrowserViewControllerDelegate: NSObjectProtocol {
    func browserViewControllerDidFinish(_ browserViewController: MCBrowserViewController)
    func browserViewControllerWasCancelled(_ browserViewController: MCBrowserViewController)
    @objc optional func browserViewController(_ browserViewController: MCBrowserViewController, shouldPresentNearbyPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) -> Bool
}

/// Finds by itself, if the browser has no delegate; or else shows what the app tells it as one.
@MainActor @preconcurrency open class MCBrowserViewController: UIViewController, @preconcurrency MCNearbyServiceBrowserDelegate, UITableViewDataSource, UITableViewDelegate {
    public let browser: MCNearbyServiceBrowser?, session: MCSession
    open weak var delegate: (any MCBrowserViewControllerDelegate)?
    /// With the one who asks, and from 2 to 8
    open var minimumNumberOfPeers = kMCSessionMinimumNumberOfPeers { didSet { minimumNumberOfPeers = min(max(minimumNumberOfPeers, kMCSessionMinimumNumberOfPeers), kMCSessionMaximumNumberOfPeers); show() } }
    open var maximumNumberOfPeers = kMCSessionMaximumNumberOfPeers { didSet { maximumNumberOfPeers = min(max(maximumNumberOfPeers, kMCSessionMinimumNumberOfPeers), kMCSessionMaximumNumberOfPeers); show() } }
    /// Who is there, and what came of asking them: nil before that
    private var found: [(peer: MCPeerID, state: MCSessionState?)] = []
    private var manages = false
    private let table = UITableView(frame: .zero, style: .insetGrouped), page = UIViewController()

    public init(browser b: MCNearbyServiceBrowser, session s: MCSession) { (browser, session) = (b, s); super.init(nibName: nil, bundle: nil) }
    public convenience init(serviceType type: String, session s: MCSession) { self.init(browser: MCNearbyServiceBrowser(peer: s.myPeerID, serviceType: type), session: s) }
    public required init?(coder: NSCoder) { unready("an MCBrowserViewController of a storyboard") }

    open override func viewDidLoad() {
        super.viewDidLoad()
        page.navigationItem.title = browser?.serviceType
        page.navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancelled))
        page.navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(finished))
        (table.dataSource, table.delegate) = (self, self)
        page.view = table
        let bar = UINavigationController(rootViewController: page)
        addChild(bar)
        bar.view.frame = view.bounds
        bar.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(bar.view)
        bar.didMove(toParent: self)
        show()
    }
    open override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        session.watcher = { [weak self] p, s in DispatchQueue.main.async { MainActor.assumeIsolated { self?.changed(p, s) } } }
        for p in session.connectedPeers { changed(p, .connected) }
        if let browser, browser.delegate == nil { manages = true; browser.delegate = self; browser.startBrowsingForPeers() }
    }
    open override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        session.watcher = nil
        if manages, let browser { manages = false; browser.stopBrowsingForPeers(); browser.delegate = nil }
    }
    @objc private func cancelled() { delegate?.browserViewControllerWasCancelled(self) }
    @objc private func finished() { delegate?.browserViewControllerDidFinish(self) }

    private func changed(_ p: MCPeerID, _ s: MCSessionState) {
        if let i = found.firstIndex(where: { $0.peer == p }) { found[i].state = s } else if s != .notConnected { found.append((p, s)) }
        show()
    }
    private func show() {
        guard isViewLoaded else { return }
        page.navigationItem.rightBarButtonItem?.isEnabled = found.filter { $0.state == .connected }.count + 1 >= minimumNumberOfPeers
        table.reloadData()
    }

    // MARK: Who is found

    public func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) {
        if found.contains(where: { $0.peer == peerID }) || delegate?.browserViewController?(self, shouldPresentNearbyPeer: peerID, withDiscoveryInfo: info) == false { return }
        found.append((peerID, nil))
        show()
    }
    /// Who has joined stays, though they aren't to be found any more.
    public func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) { found.removeAll { $0.peer == peerID && $0.state != .connected }; show() }

    // MARK: The list

    public func tableView(_ t: UITableView, numberOfRowsInSection n: Int) -> Int { found.count }
    public func tableView(_ t: UITableView, titleForHeaderInSection n: Int) -> String? { "Devices" }
    public func tableView(_ t: UITableView, cellForRowAt at: IndexPath) -> UITableViewCell {
        let c = UITableViewCell(style: .value1, reuseIdentifier: nil), one = found[at.row]
        c.textLabel?.text = one.peer.displayName
        c.detailTextLabel?.text = one.state.map { $0 == .connected ? "Connected" : $0 == .connecting ? "Connecting…" : "Declined" }
        return c
    }
    public func tableView(_ t: UITableView, didSelectRowAt at: IndexPath) {
        t.deselectRow(at: at, animated: true)
        let one = found[at.row]
        if one.state == .connected || one.state == .connecting || found.filter({ $0.state == .connected || $0.state == .connecting }).count + 1 >= maximumNumberOfPeers { return }
        found[at.row].state = .connecting
        show()
        browser?.invitePeer(one.peer, to: session, withContext: nil, timeout: 0)
    }
}
