import CoreGraphics

// What a collection asks an app, and tells it.

@MainActor @preconcurrency public protocol UICollectionViewDataSource: NSObjectProtocol {
    func numberOfSections(in c: UICollectionView) -> Int
    func collectionView(_ c: UICollectionView, numberOfItemsInSection: Int) -> Int
    func collectionView(_ c: UICollectionView, cellForItemAt: IndexPath) -> UICollectionViewCell
    func collectionView(_ c: UICollectionView, viewForSupplementaryElementOfKind: String, at: IndexPath) -> UICollectionReusableView
    func collectionView(_ c: UICollectionView, canMoveItemAt: IndexPath) -> Bool
    func collectionView(_ c: UICollectionView, moveItemAt: IndexPath, to: IndexPath)
    func indexTitles(for c: UICollectionView) -> [String]?
    func collectionView(_ c: UICollectionView, indexPathForIndexTitle: String, at: Int) -> IndexPath
}
extension UICollectionViewDataSource {
    public func numberOfSections(in c: UICollectionView) -> Int { 1 }
    public func collectionView(_ c: UICollectionView, viewForSupplementaryElementOfKind k: String, at: IndexPath) -> UICollectionReusableView { fatalError("the view returned from -collectionView:viewForSupplementaryElementOfKind:atIndexPath: (\(k),\(at)) was not retrieved: the data source doesn't have that method") }
    public func collectionView(_ c: UICollectionView, canMoveItemAt: IndexPath) -> Bool { true }
    public func collectionView(_ c: UICollectionView, moveItemAt: IndexPath, to: IndexPath) {}
    public func indexTitles(for c: UICollectionView) -> [String]? { nil }
    public func collectionView(_ c: UICollectionView, indexPathForIndexTitle: String, at: Int) -> IndexPath { IndexPath(row: 0, section: 0) }
}
@MainActor @preconcurrency public protocol UICollectionViewDataSourcePrefetching: NSObjectProtocol {
    func collectionView(_ c: UICollectionView, prefetchItemsAt: [IndexPath])
    func collectionView(_ c: UICollectionView, cancelPrefetchingForItemsAt: [IndexPath])
}
extension UICollectionViewDataSourcePrefetching { public func collectionView(_ c: UICollectionView, cancelPrefetchingForItemsAt: [IndexPath]) {} }

@MainActor @preconcurrency public protocol UICollectionViewDelegate: UIScrollViewDelegate {
    func collectionView(_ c: UICollectionView, shouldHighlightItemAt: IndexPath) -> Bool
    func collectionView(_ c: UICollectionView, didHighlightItemAt: IndexPath)
    func collectionView(_ c: UICollectionView, didUnhighlightItemAt: IndexPath)
    func collectionView(_ c: UICollectionView, shouldSelectItemAt: IndexPath) -> Bool
    func collectionView(_ c: UICollectionView, shouldUpdateFocusIn: UICollectionViewFocusUpdateContext) -> Bool
    func collectionView(_ c: UICollectionView, didUpdateFocusIn: UICollectionViewFocusUpdateContext, with: UIFocusAnimationCoordinator)
    func indexPathForPreferredFocusedView(in collectionView: UICollectionView) -> IndexPath?
    func collectionView(_ c: UICollectionView, shouldDeselectItemAt: IndexPath) -> Bool
    func collectionView(_ c: UICollectionView, canPerformPrimaryActionForItemAt: IndexPath) -> Bool
    func collectionView(_ c: UICollectionView, performPrimaryActionForItemAt: IndexPath)
    func collectionView(_ c: UICollectionView, didSelectItemAt: IndexPath)
    func collectionView(_ c: UICollectionView, didDeselectItemAt: IndexPath)
    func collectionView(_ c: UICollectionView, willDisplay: UICollectionViewCell, forItemAt: IndexPath)
    func collectionView(_ c: UICollectionView, willDisplaySupplementaryView: UICollectionReusableView, forElementKind: String, at: IndexPath)
    func collectionView(_ c: UICollectionView, didEndDisplaying: UICollectionViewCell, forItemAt: IndexPath)
    func collectionView(_ c: UICollectionView, didEndDisplayingSupplementaryView: UICollectionReusableView, forElementOfKind: String, at: IndexPath)
    func collectionView(_ c: UICollectionView, transitionLayoutForOldLayout: UICollectionViewLayout, newLayout: UICollectionViewLayout) -> UICollectionViewTransitionLayout
    func collectionView(_ c: UICollectionView, canFocusItemAt: IndexPath) -> Bool
    func collectionView(_ c: UICollectionView, selectionFollowsFocusForItemAt: IndexPath) -> Bool
    func collectionView(_ c: UICollectionView, targetIndexPathForMoveOfItemFromOriginalIndexPath: IndexPath, atCurrentIndexPath: IndexPath, toProposedIndexPath: IndexPath) -> IndexPath
    func collectionView(_ c: UICollectionView, targetIndexPathForMoveFromItemAt: IndexPath, toProposedIndexPath: IndexPath) -> IndexPath
    func collectionView(_ c: UICollectionView, targetContentOffsetForProposedContentOffset: CGPoint) -> CGPoint
    func collectionView(_ c: UICollectionView, canEditItemAt: IndexPath) -> Bool
    func collectionView(_ c: UICollectionView, shouldBeginMultipleSelectionInteractionAt: IndexPath) -> Bool
    func collectionView(_ c: UICollectionView, didBeginMultipleSelectionInteractionAt: IndexPath)
    func collectionView(_ c: UICollectionView, contextMenuConfigurationForItemsAt: [IndexPath], point: CGPoint) -> UIContextMenuConfiguration?
    /// Two fingers that open a cell into a window of its own; a phone has one window, and asks for none.
    func collectionView(_ c: UICollectionView, sceneActivationConfigurationForItemAt: IndexPath, point: CGPoint) -> UIWindowScene.ActivationConfiguration?
    func collectionView(_ c: UICollectionView, contextMenuConfigurationForItemAt: IndexPath, point: CGPoint) -> UIContextMenuConfiguration?
    // Apple's collections don't ask for these any more: a finger that rests on an item only chooses it.
    func collectionView(_ c: UICollectionView, shouldShowMenuForItemAt: IndexPath) -> Bool
    func collectionView(_ c: UICollectionView, canPerformAction: Selector, forItemAt: IndexPath, withSender: Any?) -> Bool
    func collectionView(_ c: UICollectionView, performAction: Selector, forItemAt: IndexPath, withSender: Any?)
    func collectionView(_ c: UICollectionView, contextMenuConfiguration: UIContextMenuConfiguration, highlightPreviewForItemAt: IndexPath) -> UITargetedPreview?
    func collectionView(_ c: UICollectionView, contextMenuConfiguration: UIContextMenuConfiguration, dismissalPreviewForItemAt: IndexPath) -> UITargetedPreview?
    // Both as they were while a menu was of one item only
    func collectionView(_ c: UICollectionView, previewForHighlightingContextMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview?
    func collectionView(_ c: UICollectionView, previewForDismissingContextMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview?
    func collectionView(_ c: UICollectionView, willPerformPreviewActionForMenuWith: UIContextMenuConfiguration, animator: any UIContextMenuInteractionCommitAnimating)
    func collectionView(_ c: UICollectionView, willDisplayContextMenu: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?)
    func collectionView(_ c: UICollectionView, willEndContextMenuInteraction: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?)
    func collectionViewDidEndMultipleSelectionInteraction(_ c: UICollectionView)
}
extension UICollectionViewDelegate {
    public func collectionView(_ c: UICollectionView, shouldHighlightItemAt: IndexPath) -> Bool { true }
    public func collectionView(_ c: UICollectionView, didHighlightItemAt: IndexPath) {}
    public func collectionView(_ c: UICollectionView, didUnhighlightItemAt: IndexPath) {}
    public func collectionView(_ c: UICollectionView, shouldSelectItemAt: IndexPath) -> Bool { true }
    public func collectionView(_ c: UICollectionView, shouldUpdateFocusIn: UICollectionViewFocusUpdateContext) -> Bool { true }
    public func collectionView(_ c: UICollectionView, didUpdateFocusIn: UICollectionViewFocusUpdateContext, with: UIFocusAnimationCoordinator) {}
    public func indexPathForPreferredFocusedView(in collectionView: UICollectionView) -> IndexPath? { nil }
    public func collectionView(_ c: UICollectionView, shouldDeselectItemAt: IndexPath) -> Bool { true }
    public func collectionView(_ c: UICollectionView, canPerformPrimaryActionForItemAt: IndexPath) -> Bool { true }
    public func collectionView(_ c: UICollectionView, performPrimaryActionForItemAt: IndexPath) {}
    public func collectionView(_ c: UICollectionView, didSelectItemAt: IndexPath) {}
    public func collectionView(_ c: UICollectionView, didDeselectItemAt: IndexPath) {}
    public func collectionView(_ c: UICollectionView, willDisplay: UICollectionViewCell, forItemAt: IndexPath) {}
    public func collectionView(_ c: UICollectionView, willDisplaySupplementaryView: UICollectionReusableView, forElementKind: String, at: IndexPath) {}
    public func collectionView(_ c: UICollectionView, didEndDisplaying: UICollectionViewCell, forItemAt: IndexPath) {}
    public func collectionView(_ c: UICollectionView, didEndDisplayingSupplementaryView: UICollectionReusableView, forElementOfKind: String, at: IndexPath) {}
    public func collectionView(_ c: UICollectionView, transitionLayoutForOldLayout a: UICollectionViewLayout, newLayout b: UICollectionViewLayout) -> UICollectionViewTransitionLayout { UICollectionViewTransitionLayout(currentLayout: a, nextLayout: b) }
    public func collectionView(_ c: UICollectionView, canFocusItemAt: IndexPath) -> Bool { true }
    public func collectionView(_ c: UICollectionView, selectionFollowsFocusForItemAt: IndexPath) -> Bool { false }
    public func collectionView(_ c: UICollectionView, targetIndexPathForMoveOfItemFromOriginalIndexPath: IndexPath, atCurrentIndexPath i: IndexPath, toProposedIndexPath p: IndexPath) -> IndexPath { collectionView(c, targetIndexPathForMoveFromItemAt: i, toProposedIndexPath: p) }
    public func collectionView(_ c: UICollectionView, targetIndexPathForMoveFromItemAt: IndexPath, toProposedIndexPath p: IndexPath) -> IndexPath { p }
    public func collectionView(_ c: UICollectionView, targetContentOffsetForProposedContentOffset p: CGPoint) -> CGPoint { p }
    public func collectionView(_ c: UICollectionView, canEditItemAt: IndexPath) -> Bool { true }
    public func collectionView(_ c: UICollectionView, shouldBeginMultipleSelectionInteractionAt: IndexPath) -> Bool { false }
    public func collectionView(_ c: UICollectionView, didBeginMultipleSelectionInteractionAt: IndexPath) {}
    public func collectionView(_ c: UICollectionView, contextMenuConfigurationForItemsAt: [IndexPath], point: CGPoint) -> UIContextMenuConfiguration? { nil }
    public func collectionView(_ c: UICollectionView, sceneActivationConfigurationForItemAt: IndexPath, point: CGPoint) -> UIWindowScene.ActivationConfiguration? { nil }
    public func collectionView(_ c: UICollectionView, contextMenuConfigurationForItemAt: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? { nil }
    public func collectionView(_ c: UICollectionView, shouldShowMenuForItemAt: IndexPath) -> Bool { false }
    public func collectionView(_ c: UICollectionView, canPerformAction: Selector, forItemAt: IndexPath, withSender: Any?) -> Bool { false }
    public func collectionView(_ c: UICollectionView, performAction: Selector, forItemAt: IndexPath, withSender: Any?) {}
    public func collectionView(_ c: UICollectionView, contextMenuConfiguration: UIContextMenuConfiguration, highlightPreviewForItemAt: IndexPath) -> UITargetedPreview? { nil }
    public func collectionView(_ c: UICollectionView, contextMenuConfiguration: UIContextMenuConfiguration, dismissalPreviewForItemAt: IndexPath) -> UITargetedPreview? { nil }
    public func collectionView(_ c: UICollectionView, previewForHighlightingContextMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview? { nil }
    public func collectionView(_ c: UICollectionView, previewForDismissingContextMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview? { nil }
    public func collectionView(_ c: UICollectionView, willPerformPreviewActionForMenuWith: UIContextMenuConfiguration, animator: any UIContextMenuInteractionCommitAnimating) {}
    public func collectionView(_ c: UICollectionView, willDisplayContextMenu: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) {}
    public func collectionView(_ c: UICollectionView, willEndContextMenuInteraction: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) {}
    public func collectionViewDidEndMultipleSelectionInteraction(_ c: UICollectionView) {}
}
