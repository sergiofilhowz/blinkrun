import CoreGraphics
import QuartzCore

// How far the page is that is shown, as the dot that stands for it says: by the app's word, or by a clock that goes on to the next page by itself.
// That dot is a step longer than the others, and as full as one of them at least. What it says begins anew with the control and with each page.

@MainActor @preconcurrency public protocol UIPageControlProgressDelegate: NSObjectProtocol {
    func pageControlProgress(_ p: UIPageControlProgress, initialProgressForPage: Int) -> Float
    func pageControlProgressVisibilityDidChange(_ p: UIPageControlProgress)
}
extension UIPageControlProgressDelegate {
    public func pageControlProgress(_ p: UIPageControlProgress, initialProgressForPage: Int) -> Float { 0 }
    public func pageControlProgressVisibilityDidChange(_ p: UIPageControlProgress) {}
}
@MainActor @preconcurrency open class UIPageControlProgress: NSObject {
    weak var heard: (any UIPageControlProgressDelegate)?
    open weak var delegate: (any UIPageControlProgressDelegate)? { get { heard } set { heard = newValue } }
    weak var control: UIPageControl? { didSet { if oldValue !== control { if let control { turned(to: control.currentPage) }; turns() } } }
    open var currentProgress: Float = 0 { didSet { let now = max(0, min(1, currentProgress)); if now != currentProgress { currentProgress = now } else if now != oldValue { control?.setNeedsDisplay(); changed() } } }
    /// It is seen where there are pages.
    open var isProgressVisible: Bool { control.map { $0.numberOfPages > 0 && !$0.isHidden } ?? false }
    func changed() {}
    func turns() {}
    /// Another page is shown, which may have been seen in part before.
    func turned(to p: Int) { currentProgress = heard?.pageControlProgress(self, initialProgressForPage: p) ?? 0 }
}

@MainActor @preconcurrency public protocol UIPageControlTimerProgressDelegate: UIPageControlProgressDelegate {
    func pageControlTimerProgressDidChange(_ p: UIPageControlTimerProgress)
    func pageControlTimerProgress(_ p: UIPageControlTimerProgress, shouldAdvanceToPage: Int) -> Bool
}
extension UIPageControlTimerProgressDelegate {
    public func pageControlTimerProgressDidChange(_ p: UIPageControlTimerProgress) {}
    public func pageControlTimerProgress(_ p: UIPageControlTimerProgress, shouldAdvanceToPage: Int) -> Bool { true }
}
@MainActor @preconcurrency open class UIPageControlTimerProgress: UIPageControlProgress {
    private var ears: (any UIPageControlTimerProgressDelegate)? { heard as? any UIPageControlTimerProgressDelegate }
    open var resetsToInitialPageAfterEnd = false, preferredDuration: TimeInterval
    open private(set) var isRunning = false
    private var own: [Int: TimeInterval] = [:], link: CADisplayLink?, last: CFTimeInterval = 0
    public init(preferredDuration d: TimeInterval) { preferredDuration = d; super.init() }
    open func setDuration(_ d: TimeInterval, forPage p: Int) { own[p] = d }
    open func duration(forPage p: Int) -> TimeInterval { own[p] ?? preferredDuration }
    override func changed() { ears?.pageControlTimerProgressDidChange(self) }
    override func turns() { if control == nil { pauseTimer() } }
    open func resumeTimer() {
        guard !isRunning else { return }
        (isRunning, last) = (true, 0)
        let l = CADisplayLink(target: self, selector: #selector(tick))
        l.add(to: .main, forMode: .common)
        link = l
    }
    open func pauseTimer() { isRunning = false; link?.invalidate(); link = nil }
    @objc private func tick(_ l: CADisplayLink) {
        defer { last = l.timestamp }
        guard last > 0, let c = control, c.numberOfPages > 0 else { return }
        let all = duration(forPage: c.currentPage), part = all > 0 ? Double(currentProgress) + (l.timestamp - last) / all : 1
        guard part >= 1 else { currentProgress = Float(part); return }
        currentProgress = 1
        let next = c.currentPage + 1 < c.numberOfPages ? c.currentPage + 1 : 0
        if next == 0, !resetsToInitialPageAfterEnd || ears?.pageControlTimerProgress(self, shouldAdvanceToPage: 0) == false { return pauseTimer() }
        if next > 0, ears?.pageControlTimerProgress(self, shouldAdvanceToPage: next) == false { return pauseTimer() }
        c.advances(to: next)
    }
}
