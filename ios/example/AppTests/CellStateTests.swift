@testable import Showcase
import XCTest
@_spi(Fingers) import UIKit

/// What the cells of a collection know of something that is dragged, and how often they are asked.
@MainActor final class CellStateTests: XCTestCase, UICollectionViewDataSource, UICollectionViewDragDelegate, UICollectionViewDropDelegate {
    final class Cell: UICollectionViewCell {
        static var said: [String] = [], times = 0
        var name = 0
        override func updateConfiguration(using s: UICellConfigurationState) {
            super.updateConfiguration(using: s)
            Self.times += 1
            var t = UIListContentConfiguration.cell()
            t.text = "\(name)"
            contentConfiguration = t
            backgroundConfiguration = UIBackgroundConfiguration.listGroupedCell().updated(for: s)
            if s.cellDragState != .none || s.cellDropState != .none { Self.said.append("\(name) \(s.cellDragState) \(s.cellDropState)") }
        }
    }
    func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { 4 }
    func collectionView(_ c: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell { let e = c.dequeueReusableCell(withReuseIdentifier: "b", for: i) as! Cell; e.name = i.item; return e }
    func collectionView(_ c: UICollectionView, itemsForBeginning s: any UIDragSession, at i: IndexPath) -> [UIDragItem] { [UIDragItem(itemProvider: NSItemProvider(object: "a" as NSString))] }
    func collectionView(_ c: UICollectionView, dropSessionDidUpdate s: any UIDropSession, withDestinationIndexPath i: IndexPath?) -> UICollectionViewDropProposal { UICollectionViewDropProposal(operation: .copy, intent: .insertIntoDestinationIndexPath) }
    func collectionView(_ c: UICollectionView, performDropWith k: any UICollectionViewDropCoordinator) {}
    func testWhatIsDraggedOverThem() async {
        let w = UIWindow.ofThePhone(), l = UICollectionViewFlowLayout()
        l.itemSize = CGSize(width: 110, height: 80)
        let c = UICollectionView(frame: CGRect(x: 0, y: 100, width: 402, height: 500), collectionViewLayout: l)
        c.register(Cell.self, forCellWithReuseIdentifier: "b")
        (c.dataSource, c.dragDelegate, c.dropDelegate, c.dragInteractionEnabled) = (self, self, self, true)
        w.rootViewController = UIViewController()
        w.makeKeyAndVisible()
        w.rootViewController!.view.addSubview(c)
        w.layoutIfNeeded()
        // One that says anew what it shows isn't asked again for that.
        XCTAssertEqual(Cell.times, 4)
        Cell.said = []
        let f = Finger(CGPoint(x: 60, y: 140), in: w)
        f.down()
        await until { Cell.said.contains("0 lifting none") }
        XCTAssertEqual(Cell.said, ["0 lifting none"])
        try? await Task.sleep(for: .seconds(0.6))
        for x in stride(from: CGFloat(70), through: 200, by: 10) { f.move(to: CGPoint(x: x, y: 140)) }
        await until { Cell.said.contains("1 none targeted") }
        XCTAssertTrue(Cell.said.contains("3 none notTargeted"))
        XCTAssertTrue(Cell.said.contains("0 dragging notTargeted"))
        f.up()
    }
}
