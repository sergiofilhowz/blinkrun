import CoreGraphics

// Who tells a table what it shows, and who is told what is done with it.

@MainActor @preconcurrency public protocol UITableViewDataSource: NSObjectProtocol {
    func tableView(_ t: UITableView, numberOfRowsInSection: Int) -> Int
    func tableView(_ t: UITableView, cellForRowAt: IndexPath) -> UITableViewCell
    func numberOfSections(in t: UITableView) -> Int
    func tableView(_ t: UITableView, titleForHeaderInSection: Int) -> String?
    func tableView(_ t: UITableView, titleForFooterInSection: Int) -> String?
    func tableView(_ t: UITableView, canEditRowAt: IndexPath) -> Bool
    func tableView(_ t: UITableView, canMoveRowAt: IndexPath) -> Bool
    func sectionIndexTitles(for t: UITableView) -> [String]?
    func tableView(_ t: UITableView, sectionForSectionIndexTitle: String, at: Int) -> Int
    func tableView(_ t: UITableView, commit: UITableViewCell.EditingStyle, forRowAt: IndexPath)
    func tableView(_ t: UITableView, moveRowAt: IndexPath, to: IndexPath)
}
extension UITableViewDataSource {
    public func numberOfSections(in t: UITableView) -> Int { 1 }
    public func tableView(_ t: UITableView, titleForHeaderInSection: Int) -> String? { nil }
    public func tableView(_ t: UITableView, titleForFooterInSection: Int) -> String? { nil }
    public func tableView(_ t: UITableView, canEditRowAt: IndexPath) -> Bool { true }
    public func tableView(_ t: UITableView, canMoveRowAt: IndexPath) -> Bool { true }
    public func sectionIndexTitles(for t: UITableView) -> [String]? { nil }
    public func tableView(_ t: UITableView, sectionForSectionIndexTitle: String, at i: Int) -> Int { i }
    public func tableView(_ t: UITableView, commit: UITableViewCell.EditingStyle, forRowAt: IndexPath) {}
    public func tableView(_ t: UITableView, moveRowAt: IndexPath, to: IndexPath) {}
}
@MainActor @preconcurrency public protocol UITableViewDataSourcePrefetching: NSObjectProtocol {
    func tableView(_ t: UITableView, prefetchRowsAt: [IndexPath])
    func tableView(_ t: UITableView, cancelPrefetchingForRowsAt: [IndexPath])
}
extension UITableViewDataSourcePrefetching { public func tableView(_ t: UITableView, cancelPrefetchingForRowsAt: [IndexPath]) {} }

@MainActor @preconcurrency public protocol UITableViewDelegate: UIScrollViewDelegate {
    func tableView(_ t: UITableView, willDisplay: UITableViewCell, forRowAt: IndexPath)
    func tableView(_ t: UITableView, willDisplayHeaderView: UIView, forSection: Int)
    func tableView(_ t: UITableView, willDisplayFooterView: UIView, forSection: Int)
    func tableView(_ t: UITableView, didEndDisplaying: UITableViewCell, forRowAt: IndexPath)
    func tableView(_ t: UITableView, didEndDisplayingHeaderView: UIView, forSection: Int)
    func tableView(_ t: UITableView, didEndDisplayingFooterView: UIView, forSection: Int)
    func tableView(_ t: UITableView, heightForRowAt: IndexPath) -> CGFloat
    func tableView(_ t: UITableView, heightForHeaderInSection: Int) -> CGFloat
    func tableView(_ t: UITableView, heightForFooterInSection: Int) -> CGFloat
    func tableView(_ t: UITableView, estimatedHeightForRowAt: IndexPath) -> CGFloat
    func tableView(_ t: UITableView, estimatedHeightForHeaderInSection: Int) -> CGFloat
    func tableView(_ t: UITableView, estimatedHeightForFooterInSection: Int) -> CGFloat
    func tableView(_ t: UITableView, viewForHeaderInSection: Int) -> UIView?
    func tableView(_ t: UITableView, viewForFooterInSection: Int) -> UIView?
    func tableView(_ t: UITableView, accessoryButtonTappedForRowWith: IndexPath)
    func tableView(_ t: UITableView, shouldHighlightRowAt: IndexPath) -> Bool
    func tableView(_ t: UITableView, didHighlightRowAt: IndexPath)
    func tableView(_ t: UITableView, didUnhighlightRowAt: IndexPath)
    func tableView(_ t: UITableView, willSelectRowAt: IndexPath) -> IndexPath?
    func tableView(_ t: UITableView, willDeselectRowAt: IndexPath) -> IndexPath?
    func tableView(_ t: UITableView, didSelectRowAt: IndexPath)
    func tableView(_ t: UITableView, didDeselectRowAt: IndexPath)
    func tableView(_ t: UITableView, canPerformPrimaryActionForRowAt: IndexPath) -> Bool
    func tableView(_ t: UITableView, performPrimaryActionForRowAt: IndexPath)
    func tableView(_ t: UITableView, shouldUpdateFocusIn: UITableViewFocusUpdateContext) -> Bool
    func tableView(_ t: UITableView, didUpdateFocusIn: UITableViewFocusUpdateContext, with: UIFocusAnimationCoordinator)
    func indexPathForPreferredFocusedView(in tableView: UITableView) -> IndexPath?
    func tableView(_ t: UITableView, editingStyleForRowAt: IndexPath) -> UITableViewCell.EditingStyle
    func tableView(_ t: UITableView, titleForDeleteConfirmationButtonForRowAt: IndexPath) -> String?
    func tableView(_ t: UITableView, leadingSwipeActionsConfigurationForRowAt: IndexPath) -> UISwipeActionsConfiguration?
    func tableView(_ t: UITableView, trailingSwipeActionsConfigurationForRowAt: IndexPath) -> UISwipeActionsConfiguration?
    func tableView(_ t: UITableView, editActionsForRowAt: IndexPath) -> [UITableViewRowAction]?
    func tableView(_ t: UITableView, shouldIndentWhileEditingRowAt: IndexPath) -> Bool
    func tableView(_ t: UITableView, willBeginEditingRowAt: IndexPath)
    func tableView(_ t: UITableView, didEndEditingRowAt: IndexPath?)
    func tableView(_ t: UITableView, targetIndexPathForMoveFromRowAt: IndexPath, toProposedIndexPath: IndexPath) -> IndexPath
    func tableView(_ t: UITableView, indentationLevelForRowAt: IndexPath) -> Int
    func tableView(_ t: UITableView, contextMenuConfigurationForRowAt: IndexPath, point: CGPoint) -> UIContextMenuConfiguration?
    // The menu that a row had before that one
    func tableView(_ t: UITableView, shouldShowMenuForRowAt: IndexPath) -> Bool
    func tableView(_ t: UITableView, canPerformAction: Selector, forRowAt: IndexPath, withSender: Any?) -> Bool
    func tableView(_ t: UITableView, performAction: Selector, forRowAt: IndexPath, withSender: Any?)
    func tableView(_ t: UITableView, previewForHighlightingContextMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview?
    func tableView(_ t: UITableView, previewForDismissingContextMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview?
    func tableView(_ t: UITableView, willPerformPreviewActionForMenuWith: UIContextMenuConfiguration, animator: any UIContextMenuInteractionCommitAnimating)
    func tableView(_ t: UITableView, willDisplayContextMenu: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?)
    func tableView(_ t: UITableView, willEndContextMenuInteraction: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?)
    func tableView(_ t: UITableView, selectionFollowsFocusForRowAt: IndexPath) -> Bool
    func tableView(_ t: UITableView, canFocusRowAt: IndexPath) -> Bool
    func tableView(_ t: UITableView, shouldBeginMultipleSelectionInteractionAt: IndexPath) -> Bool
    func tableView(_ t: UITableView, didBeginMultipleSelectionInteractionAt: IndexPath)
    func tableViewDidEndMultipleSelectionInteraction(_ t: UITableView)
}
extension UITableViewDelegate {
    public func tableView(_ t: UITableView, willDisplay: UITableViewCell, forRowAt: IndexPath) {}
    public func tableView(_ t: UITableView, willDisplayHeaderView: UIView, forSection: Int) {}
    public func tableView(_ t: UITableView, willDisplayFooterView: UIView, forSection: Int) {}
    public func tableView(_ t: UITableView, didEndDisplaying: UITableViewCell, forRowAt: IndexPath) {}
    public func tableView(_ t: UITableView, didEndDisplayingHeaderView: UIView, forSection: Int) {}
    public func tableView(_ t: UITableView, didEndDisplayingFooterView: UIView, forSection: Int) {}
    public func tableView(_ t: UITableView, heightForRowAt: IndexPath) -> CGFloat { t.rowHeight }
    public func tableView(_ t: UITableView, heightForHeaderInSection: Int) -> CGFloat { t.sectionHeaderHeight }
    public func tableView(_ t: UITableView, heightForFooterInSection: Int) -> CGFloat { t.sectionFooterHeight }
    public func tableView(_ t: UITableView, estimatedHeightForRowAt: IndexPath) -> CGFloat { t.estimatedRowHeight }
    public func tableView(_ t: UITableView, estimatedHeightForHeaderInSection: Int) -> CGFloat { t.estimatedSectionHeaderHeight }
    public func tableView(_ t: UITableView, estimatedHeightForFooterInSection: Int) -> CGFloat { t.estimatedSectionFooterHeight }
    public func tableView(_ t: UITableView, viewForHeaderInSection: Int) -> UIView? { nil }
    public func tableView(_ t: UITableView, viewForFooterInSection: Int) -> UIView? { nil }
    public func tableView(_ t: UITableView, accessoryButtonTappedForRowWith: IndexPath) {}
    public func tableView(_ t: UITableView, shouldHighlightRowAt: IndexPath) -> Bool { true }
    public func tableView(_ t: UITableView, didHighlightRowAt: IndexPath) {}
    public func tableView(_ t: UITableView, didUnhighlightRowAt: IndexPath) {}
    public func tableView(_ t: UITableView, shouldUpdateFocusIn: UITableViewFocusUpdateContext) -> Bool { true }
    public func tableView(_ t: UITableView, didUpdateFocusIn: UITableViewFocusUpdateContext, with: UIFocusAnimationCoordinator) {}
    public func indexPathForPreferredFocusedView(in tableView: UITableView) -> IndexPath? { nil }
    public func tableView(_ t: UITableView, willSelectRowAt i: IndexPath) -> IndexPath? { i }
    public func tableView(_ t: UITableView, willDeselectRowAt i: IndexPath) -> IndexPath? { i }
    public func tableView(_ t: UITableView, didSelectRowAt: IndexPath) {}
    public func tableView(_ t: UITableView, didDeselectRowAt: IndexPath) {}
    public func tableView(_ t: UITableView, canPerformPrimaryActionForRowAt: IndexPath) -> Bool { true }
    public func tableView(_ t: UITableView, performPrimaryActionForRowAt: IndexPath) {}
    public func tableView(_ t: UITableView, editingStyleForRowAt: IndexPath) -> UITableViewCell.EditingStyle { .delete }
    public func tableView(_ t: UITableView, titleForDeleteConfirmationButtonForRowAt: IndexPath) -> String? { nil }
    public func tableView(_ t: UITableView, leadingSwipeActionsConfigurationForRowAt: IndexPath) -> UISwipeActionsConfiguration? { nil }
    public func tableView(_ t: UITableView, trailingSwipeActionsConfigurationForRowAt: IndexPath) -> UISwipeActionsConfiguration? { nil }
    public func tableView(_ t: UITableView, editActionsForRowAt: IndexPath) -> [UITableViewRowAction]? { nil }
    public func tableView(_ t: UITableView, shouldIndentWhileEditingRowAt: IndexPath) -> Bool { true }
    public func tableView(_ t: UITableView, willBeginEditingRowAt: IndexPath) {}
    public func tableView(_ t: UITableView, didEndEditingRowAt: IndexPath?) {}
    public func tableView(_ t: UITableView, targetIndexPathForMoveFromRowAt: IndexPath, toProposedIndexPath i: IndexPath) -> IndexPath { i }
    public func tableView(_ t: UITableView, indentationLevelForRowAt: IndexPath) -> Int { 0 }
    public func tableView(_ t: UITableView, contextMenuConfigurationForRowAt: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? { nil }
    public func tableView(_ t: UITableView, shouldShowMenuForRowAt: IndexPath) -> Bool { false }
    public func tableView(_ t: UITableView, canPerformAction: Selector, forRowAt: IndexPath, withSender: Any?) -> Bool { false }
    public func tableView(_ t: UITableView, performAction: Selector, forRowAt: IndexPath, withSender: Any?) {}
    public func tableView(_ t: UITableView, previewForHighlightingContextMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview? { nil }
    public func tableView(_ t: UITableView, previewForDismissingContextMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview? { nil }
    public func tableView(_ t: UITableView, willPerformPreviewActionForMenuWith: UIContextMenuConfiguration, animator: any UIContextMenuInteractionCommitAnimating) {}
    public func tableView(_ t: UITableView, willDisplayContextMenu: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) {}
    public func tableView(_ t: UITableView, willEndContextMenuInteraction: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) {}
    public func tableView(_ t: UITableView, selectionFollowsFocusForRowAt: IndexPath) -> Bool { false }
    public func tableView(_ t: UITableView, canFocusRowAt: IndexPath) -> Bool { true }
    public func tableView(_ t: UITableView, shouldBeginMultipleSelectionInteractionAt: IndexPath) -> Bool { false }
    public func tableView(_ t: UITableView, didBeginMultipleSelectionInteractionAt: IndexPath) {}
    public func tableViewDidEndMultipleSelectionInteraction(_ t: UITableView) {}
}
/// Which of the methods that an app needn't have it has: where a table does something else without one, and not the same as by a
/// value that it gives.
@MainActor struct Says {
    private let who: NSObject?
    private var known: [String: Bool] = [:]
    init(_ w: (any NSObjectProtocol)?) { who = w as? NSObject }
    mutating func has(_ name: String) -> Bool {
        if let k = known[name] { return k }
        let k = who?.responds(to: Selector(name)) == true
        known[name] = k
        return k
    }
}
