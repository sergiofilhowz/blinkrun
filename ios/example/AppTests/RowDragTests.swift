@_spi(Fingers) import UIKit
import XCTest
@testable import App

/// Rows and items that a finger takes along: who hears what of it, in which order, and what is seen of the one that is on its way. Apple's simulator was asked with the same lists.
@MainActor final class RowDragTests: XCTestCase {
    private class Lists: NSObject, UITableViewDataSource, UITableViewDelegate, UITableViewDragDelegate, UITableViewDropDelegate, UICollectionViewDataSource, UICollectionViewDragDelegate, UICollectionViewDropDelegate {
        var words = [(0..<8).map { "Row \($0)" }, (0..<8).map { "Other \($0)" }], said: [String] = [], how = UIDropOperation.move, sizes: [CGSize] = [], intents: [Int] = [], intent = UITableViewDropProposal.Intent.insertAtDestinationIndexPath
        var tables: [UITableView] = [], grids: [UICollectionView] = []
        func say(_ s: String) { if said.last != s { said.append(s) } }
        private func item(_ w: String) -> [UIDragItem] { let i = UIDragItem(itemProvider: NSItemProvider(object: w as NSString)); i.localObject = w; return [i] }

        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { words[t.tag].count }
        func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { let c = UITableViewCell(); c.textLabel?.text = words[t.tag][i.row]; return c }
        func tableView(_ t: UITableView, targetIndexPathForMoveFromRowAt a: IndexPath, toProposedIndexPath b: IndexPath) -> IndexPath { say("target \(b.row)"); return b }
        func tableView(_ t: UITableView, itemsForBeginning s: any UIDragSession, at i: IndexPath) -> [UIDragItem] { say("items \(i.row)"); return item(words[t.tag][i.row]) }
        func tableView(_ t: UITableView, dragPreviewParametersForRowAt i: IndexPath) -> UIDragPreviewParameters? { say("drag parameters \(i.row)"); return nil }
        func tableView(_ t: UITableView, dragSessionWillBegin s: any UIDragSession) { say("drag begins") }
        func tableView(_ t: UITableView, dragSessionDidEnd s: any UIDragSession) { say("drag ended") }
        func tableView(_ t: UITableView, dragSessionAllowsMoveOperation s: any UIDragSession) -> Bool { say("allows move?"); return true }
        func tableView(_ t: UITableView, dragSessionIsRestrictedToDraggingApplication s: any UIDragSession) -> Bool { say("restricted?"); return false }
        func tableView(_ t: UITableView, canHandle s: any UIDropSession) -> Bool { say("can \(t.tag)"); return true }
        func tableView(_ t: UITableView, dropSessionDidEnter s: any UIDropSession) { say("enters \(t.tag)") }
        func tableView(_ t: UITableView, dropSessionDidExit s: any UIDropSession) { say("exits \(t.tag)") }
        func tableView(_ t: UITableView, dropSessionDidEnd s: any UIDropSession) { say("drop ended \(t.tag)") }
        func tableView(_ t: UITableView, dropSessionDidUpdate s: any UIDropSession, withDestinationIndexPath i: IndexPath?) -> UITableViewDropProposal { say("over \(i.map { "\($0.row)" } ?? "nil")"); return UITableViewDropProposal(operation: how, intent: intent) }
        func tableView(_ t: UITableView, dropPreviewParametersForRowAt i: IndexPath) -> UIDragPreviewParameters? { say("drop parameters \(i.row)"); return nil }
        func tableView(_ t: UITableView, performDropWith c: any UITableViewDropCoordinator) {
            say("drops at \(c.destinationIndexPath?.row ?? -1)")
            sizes.append(c.items[0].previewSize); intents.append(c.proposal.intent.rawValue)
            let to = c.destinationIndexPath!, w = c.items[0].dragItem.localObject as! String
            t.performBatchUpdates {
                if let from = c.items[0].sourceIndexPath { words[t.tag].remove(at: from.row); t.deleteRows(at: [from], with: .automatic) }
                words[t.tag].insert(w, at: to.row); t.insertRows(at: [to], with: .automatic)
            }
            c.drop(c.items[0].dragItem, toRowAt: to).addCompletion { _ in self.say("has landed") }
        }
        func collectionView(_ v: UICollectionView, numberOfItemsInSection s: Int) -> Int { words[v.tag].count }
        func collectionView(_ v: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell { v.dequeueReusableCell(withReuseIdentifier: "a", for: i) }
        func collectionView(_ v: UICollectionView, itemsForBeginning s: any UIDragSession, at i: IndexPath) -> [UIDragItem] { say("items \(i.item)"); return item(words[v.tag][i.item]) }
        func collectionView(_ v: UICollectionView, dragSessionDidEnd s: any UIDragSession) { say("drag ended") }
        func collectionView(_ v: UICollectionView, dropSessionDidUpdate s: any UIDropSession, withDestinationIndexPath i: IndexPath?) -> UICollectionViewDropProposal { say("over \(i.map { "\($0.item)" } ?? "nil")"); return UICollectionViewDropProposal(operation: how, intent: .insertAtDestinationIndexPath) }
        func collectionView(_ v: UICollectionView, dropSessionDidEnd s: any UIDropSession) { say("drop ended \(v.tag)") }
        func collectionView(_ v: UICollectionView, performDropWith c: any UICollectionViewDropCoordinator) { say("drops at \(c.destinationIndexPath?.item ?? -1)") }
    }
    /// One whose source moves them itself
    private final class Sorts: Lists {
        func tableView(_ t: UITableView, moveRowAt a: IndexPath, to b: IndexPath) { say("moves \(a.row) to \(b.row)"); words[t.tag].insert(words[t.tag].remove(at: a.row), at: b.row) }
        func collectionView(_ v: UICollectionView, moveItemAt a: IndexPath, to b: IndexPath) { say("moves \(a.item) to \(b.item)"); words[v.tag].insert(words[v.tag].remove(at: a.item), at: b.item) }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.rootViewController = UIViewController(); window.makeKeyAndVisible() }
    override func tearDown() async throws { window.isHidden = true }
    private func table(_ l: Lists, _ n: Int = 0, drops: Bool = true) -> UITableView {
        let t = UITableView(frame: CGRect(x: 0, y: 80 + CGFloat(n) * 380, width: 402, height: 360))
        (t.tag, t.rowHeight, t.dataSource, t.delegate, t.dragDelegate, t.dropDelegate) = (n, 44, l, l, l, drops ? l : nil)
        l.tables.append(t)
        window.rootViewController!.view.addSubview(t); window.layoutIfNeeded()
        return t
    }
    private func grid(_ l: Lists, drops: Bool = true) -> UICollectionView {
        let p = UICollectionViewFlowLayout()
        (p.itemSize, p.sectionInset) = (CGSize(width: 90, height: 60), UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10))
        let v = UICollectionView(frame: CGRect(x: 0, y: 80, width: 402, height: 360), collectionViewLayout: p)
        v.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "a")
        (v.dataSource, v.dragDelegate, v.dropDelegate) = (l, l, drops ? l : nil)
        window.rootViewController!.view.addSubview(v); window.layoutIfNeeded()
        return v
    }
    /// Takes what is at one point to another, and looks there before it lets go.
    private func carry(_ a: CGPoint, _ b: CGPoint, _ l: Lists, look: () -> Void = {}) async {
        let f = Finger(a, in: window)
        f.down()
        await until { l.said.first?.hasPrefix("items") == true }
        for k in 1...20 { f.move(to: CGPoint(x: a.x + (b.x - a.x) * CGFloat(k) / 20, y: a.y + (b.y - a.y) * CGFloat(k) / 20)); try? await Task.sleep(for: .milliseconds(8)) }
        look()
        f.up()
        await until { l.said.contains("drag ended") }
        try? await Task.sleep(for: .milliseconds(1100))
    }
    private func without(_ l: Lists, _ s: [String]) -> [String] { l.said.filter { one in !s.contains { one.hasPrefix($0) } } }

    func testWhoHearsWhatOfARowThatIsDropped() async {
        let l = Lists(), t = table(l)
        await carry(CGPoint(x: 200, y: 146), CGPoint(x: 200, y: 246), l) { XCTAssertTrue(t.hasActiveDrag); XCTAssertEqual(t.cellForRow(at: IndexPath(row: 1, section: 0))?.alpha, 0.5) }
        XCTAssertEqual(without(l, ["over", "target"]), ["items 1", "drag parameters 1", "restricted?", "allows move?", "drag begins", "can 0", "enters 0", "drops at 3", "drop parameters 3", "drag ended", "has landed", "drop ended 0"])
        // Each time it is asked both, also while nothing changes.
        var order: [String] = []
        for one in l.said where (one.hasPrefix("over") || one.hasPrefix("target")) && !order.contains(one) { order.append(one) }
        XCTAssertEqual(order, ["over 1", "target 1", "over 2", "target 2", "over 3", "target 3"])
        XCTAssertEqual(l.sizes, [CGSize(width: 402, height: 44)])
    }
    /// Whoever gets it isn't asked if the source moves the rows itself.
    func testARowThatItsSourceMoves() async {
        let l = Sorts(); _ = table(l)
        await carry(CGPoint(x: 200, y: 146), CGPoint(x: 200, y: 246), l)
        XCTAssertEqual(l.said.suffix(4), ["moves 1 to 3", "drop parameters 3", "drag ended", "drop ended 0"])
        XCTAssertEqual(l.words[0].prefix(4), ["Row 0", "Row 2", "Row 3", "Row 1"])
    }
    /// The list has done with what it may not have before the picture is back.
    func testARowThatNobodyMayHave() async {
        let l = Lists(), t = table(l)
        l.how = .forbidden
        await carry(CGPoint(x: 200, y: 146), CGPoint(x: 200, y: 246), l) { XCTAssertEqual(t.cellForRow(at: IndexPath(row: 1, section: 0))?.alpha, 0.5) }
        XCTAssertEqual(l.said.suffix(3), ["drag parameters 1", "drop ended 0", "drag ended"])
        XCTAssertEqual(t.cellForRow(at: IndexPath(row: 1, section: 0))?.alpha, 1)
    }
    /// It goes before the row in whose upper half the finger is, where that is once the others have made room.
    func testARowFromAnotherTable() async {
        let l = Lists(); _ = table(l); _ = table(l, 1)
        l.intent = .automatic
        await carry(CGPoint(x: 200, y: 146), CGPoint(x: 200, y: 460 + 96), l)
        XCTAssertTrue(l.said.contains("drops at 1"), "\(l.said)")
        XCTAssertEqual(l.intents, [1])
        XCTAssertEqual(l.sizes[0].width, 160)
        XCTAssertEqual(l.sizes[0].height, 44 * 160 / 402, accuracy: 0.01)
    }
    /// Items change their places only by who gets them, also if the source could move them.
    func testAnItemIsDroppedAndNotMoved() async {
        let l = Sorts(), v = grid(l)
        await carry(CGPoint(x: 200, y: 120), CGPoint(x: 230, y: 190), l)
        XCTAssertEqual(l.said.filter { $0.hasPrefix("moves") }, [])
        XCTAssertEqual(l.said.suffix(3), ["drops at 4", "drag ended", "drop ended 0"])
        XCTAssertEqual(without(l, ["items", "drops", "drag", "drop"]), ["over 1", "over 4", "over 1"])
        XCTAssertEqual(v.cellForItem(at: IndexPath(item: 1, section: 0))?.alpha, 1)
    }
    func testAnItemThatNobodyGetsStays() async {
        let l = Sorts(), v = grid(l, drops: false)
        await carry(CGPoint(x: 200, y: 120), CGPoint(x: 230, y: 190), l) { XCTAssertEqual(v.cellForItem(at: IndexPath(item: 1, section: 0))?.alpha, 0.5) }
        XCTAssertEqual(l.said, ["items 1", "drag ended"])
    }
}
