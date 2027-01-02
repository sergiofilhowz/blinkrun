import UIKit
import XCTest

/// What rows keep free at their sides and how high they are, as measured on Apple's.
@MainActor final class RowRoomTests: XCTestCase {
    private final class Rows: NSObject, UITableViewDataSource, UICollectionViewDataSource {
        var made: (UITableViewCell, Int) -> Void = { c, i in c.textLabel?.text = "Row \(i)" }, tied: (UIView, Int) -> Void = { _, _ in }
        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 4 }
        func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { let c = UITableViewCell(); made(c, i.row); return c }
        func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { 4 }
        func collectionView(_ c: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell { let k = c.dequeueReusableCell(withReuseIdentifier: "c", for: i); if k.contentView.subviews.isEmpty { tied(k.contentView, i.item) }; return k }
    }
    private let rows = Rows(), window = UIWindow.ofThePhone()
    private func table(_ s: UITableView.Style = .plain, _ dress: (UITableView) -> Void = { _ in }) -> UITableView {
        let t = UITableView(frame: CGRect(x: 0, y: 0, width: 402, height: 874), style: s), c = UIViewController()
        t.dataSource = rows; dress(t); c.view.addSubview(t); window.rootViewController = c; window.isHidden = false; window.layoutIfNeeded()
        return t
    }
    /// The rows of cards are in a view that is as wide as the cards, and say where they are in it.
    func testRowsOfCardsLieInAViewOfTheirOwn() throws {
        let t = table(.insetGrouped), c = try XCTUnwrap(t.cellForRow(at: [0, 1]))
        XCTAssertEqual(c.frame.minX, 0); XCTAssertEqual(c.frame.width, 370); XCTAssertEqual(t.rectForRow(at: [0, 1]).minX, 16)
        XCTAssertEqual(c.convert(c.bounds, to: t), t.rectForRow(at: [0, 1])); XCTAssertFalse(c.superview === t); XCTAssertTrue(c.superview?.superview === t)
        XCTAssertEqual(t.indexPath(for: c), [0, 1])
    }
    /// What an app gives a line counts from the edge, or from the margins; words don't begin before these.
    func testWhereALineAndTheWordsBegin() throws {
        func cell(_ of: (UITableView) -> Void) throws -> UITableViewCell { try XCTUnwrap(table(.plain, of).cellForRow(at: [0, 0])) }
        let given = UIEdgeInsets(top: 0, left: 40, bottom: 0, right: 10)
        let plain = try cell { $0.separatorInset = given }, edited = try cell { $0.separatorInset = given; $0.isEditing = true }, beyond = try cell { $0.separatorInset = given; $0.separatorInsetReference = .fromAutomaticInsets }
        XCTAssertEqual(plain.textLabel?.frame.minX, 40)
        XCTAssertEqual(edited.textLabel?.frame.minX, 16); XCTAssertEqual(edited.contentView.frame.minX, 44); XCTAssertEqual(edited.separatorInset, given)
        XCTAssertEqual(beyond.separatorInset, UIEdgeInsets(top: 0, left: 56, bottom: 0, right: 26)); XCTAssertEqual(beyond.textLabel?.frame.minX, 56)
    }
    /// Who says only where the line of a new row begins leaves its end to the table, and eight points more.
    func testALineOfWhichOnlyTheBeginningIsSaid() throws {
        rows.made = { c, _ in c.separatorInset.left = 60 }
        XCTAssertEqual(table { $0.separatorInset = UIEdgeInsets(top: 0, left: 40, bottom: 0, right: 10) }.cellForRow(at: [0, 0])?.separatorInset, UIEdgeInsets(top: 0, left: 60, bottom: 0, right: 18))
        XCTAssertEqual(table().cellForRow(at: [0, 0])?.separatorInset, UIEdgeInsets(top: 0, left: 60, bottom: 0, right: 8))
    }
    /// A table that goes from right to left takes its rows with it; words stay on the side that the language says.
    func testRowsGoTheWayOfTheirTable() throws {
        let c = try XCTUnwrap(table { $0.semanticContentAttribute = .forceRightToLeft }.cellForRow(at: [0, 0]))
        XCTAssertEqual(c.effectiveUserInterfaceLayoutDirection, .rightToLeft); XCTAssertEqual(c.textLabel?.frame.minX, 16)
    }
    private func ties(_ v: UIView, _ way: Int) {
        let m = UIView(); m.translatesAutoresizingMaskIntoConstraints = false; v.addSubview(m)
        switch way {
        case 0: NSLayoutConstraint.activate([m.topAnchor.constraint(equalTo: v.topAnchor, constant: 30), m.heightAnchor.constraint(equalToConstant: 8)])
        case 1, 2: NSLayoutConstraint.activate([m.topAnchor.constraint(equalTo: v.topAnchor), m.bottomAnchor.constraint(equalTo: v.bottomAnchor), m.heightAnchor.constraint(equalToConstant: way == 1 ? 0 : 7)])
        default: break
        }
    }
    /// A row that is free to have any height has nearly the usual one; one that has to be nothing is only its line.
    func testHowHighARowIsThatIsFree() {
        rows.made = { [self] c, i in ties(c.contentView, i) }
        let t = table()
        XCTAssertEqual((0..<4).map { t.rectForRow(at: [0, $0]).height }, [51, 1, 8, 52])
    }
    /// An item that is free stays as large as it was guessed to be.
    func testHowHighAnItemIsThatIsFree() {
        rows.tied = { [self] in ties($0, $1) }
        let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(44))
        let c = UICollectionView(frame: CGRect(x: 0, y: 0, width: 402, height: 400), collectionViewLayout: UICollectionViewCompositionalLayout(section: NSCollectionLayoutSection(group: .vertical(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)]))))
        c.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "c"); c.dataSource = rows
        window.rootViewController = UIViewController(); window.rootViewController!.view.addSubview(c); window.isHidden = false; window.layoutIfNeeded()
        XCTAssertEqual((0..<4).map { c.layoutAttributesForItem(at: [0, $0])?.frame.height }, [44, 0, 7, 44])
    }
}
