import UIKit
import XCTest

/// Rows and items that are taken along, and what is let go over a list
@MainActor final class CargoTests: XCTestCase {
    private final class Lists: NSObject, UITableViewDataSource, UITableViewDragDelegate, UITableViewDropDelegate, UICollectionViewDataSource, UICollectionViewDragDelegate, UICollectionViewDropDelegate {
        var words = [["a", "b", "c", "d"], ["1", "2", "3"]], said: [String] = []
        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { words[t.tag].count }
        func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { let c = UITableViewCell(); c.textLabel?.text = words[t.tag][i.row]; return c }
        func tableView(_ t: UITableView, itemsForBeginning s: any UIDragSession, at i: IndexPath) -> [UIDragItem] { item(words[t.tag][i.row]) }
        func tableView(_ t: UITableView, dropSessionDidUpdate s: any UIDropSession, withDestinationIndexPath i: IndexPath?) -> UITableViewDropProposal { UITableViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath) }
        func tableView(_ t: UITableView, performDropWith c: any UITableViewDropCoordinator) {}
        func collectionView(_ v: UICollectionView, numberOfItemsInSection s: Int) -> Int { words[v.tag].count }
        func collectionView(_ v: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell { v.dequeueReusableCell(withReuseIdentifier: "a", for: i) }
        func collectionView(_ v: UICollectionView, itemsForBeginning s: any UIDragSession, at i: IndexPath) -> [UIDragItem] { item(words[v.tag][i.item]) }
        func collectionView(_ v: UICollectionView, performDropWith c: any UICollectionViewDropCoordinator) {}
        private func item(_ w: String) -> [UIDragItem] { let i = UIDragItem(itemProvider: NSItemProvider(object: w as NSString)); i.localObject = w; return [i] }
    }
    func testProposalsKeepWhatTheySay() {
        XCTAssertEqual(UITableViewDropProposal(operation: .move).intent, .unspecified)
        let p = UICollectionViewDropProposal(operation: .copy, intent: .insertIntoDestinationIndexPath)
        XCTAssertEqual(p.operation, .copy)
        XCTAssertEqual(p.intent, .insertIntoDestinationIndexPath)
    }
    func testAListHasNothingUnderWayByItself() {
        let l = Lists(), t = UITableView(frame: CGRect(x: 0, y: 0, width: 300, height: 400)), v = UICollectionView(frame: t.frame, collectionViewLayout: UICollectionViewFlowLayout())
        v.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "a")
        (t.dataSource, t.dragDelegate, t.dropDelegate) = (l, l, l)
        (v.dataSource, v.dragDelegate, v.dropDelegate) = (l, l, l)
        t.layoutIfNeeded(); v.layoutIfNeeded()
        XCTAssertFalse(t.hasActiveDrag || t.hasActiveDrop || t.hasUncommittedUpdates || v.hasActiveDrag || v.hasActiveDrop || v.hasUncommittedUpdates)
        XCTAssertTrue(t.dragInteractionEnabled && v.dragInteractionEnabled)
    }
    func testAPreviewKnowsItsPlace() {
        let w = UIWindow.ofThePhone(), v = UIView(frame: CGRect(x: 10, y: 20, width: 100, height: 50))
        w.addSubview(v)
        let p = UITargetedPreview(view: v)
        XCTAssertEqual(p.size, CGSize(width: 100, height: 50))
        XCTAssertTrue(p.target.container === w)
        XCTAssertEqual(p.target.center, CGPoint(x: 60, y: 45))
        let how = UIPreviewParameters()
        how.visiblePath = UIBezierPath(rect: CGRect(x: 5, y: 5, width: 30, height: 20))
        XCTAssertEqual(UITargetedPreview(view: v, parameters: how).size, CGSize(width: 30, height: 20))
    }
}
