// Two or three columns side by side. What its parts are called is here; the columns themselves aren't yet.

@MainActor @preconcurrency open class UISplitViewController: UIViewController {
    @_foreign public nonisolated enum DisplayMode: Int, Sendable {
        case automatic, secondaryOnly, oneBesideSecondary, oneOverSecondary, twoBesideSecondary, twoOverSecondary, twoDisplaceSecondary
        public static let primaryHidden = Self.secondaryOnly, allVisible = Self.oneBesideSecondary, primaryOverlay = Self.oneOverSecondary
    }
    @_foreign public nonisolated enum DisplayModeButtonVisibility: Int, Sendable { case automatic, never, always }
    @_foreign public nonisolated enum SplitBehavior: Int, Sendable { case automatic, tile, overlay, displace }
    @_foreign public nonisolated enum Column: Int, Sendable { case primary, supplementary, secondary, compact, inspector }
    @_foreign public nonisolated enum Style: Int, Sendable { case unspecified, doubleColumn, tripleColumn }
    @_foreign public nonisolated enum PrimaryEdge: Int, Sendable { case leading, trailing }
    @_foreign public nonisolated enum BackgroundStyle: Int, Sendable { case none, sidebar }
    @_foreign public nonisolated enum LayoutEnvironment: Int, Sendable { case none, expanded, collapsed }
    public init(style: Style) { unready("UISplitViewController") }
    public override init(nibName: String?, bundle: Bundle?) { unready("UISplitViewController") }
    public required init?(coder: NSCoder) { unready("UISplitViewController") }
}
