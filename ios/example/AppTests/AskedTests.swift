import UIKit
import XCTest

/// What a delegate may leave out is asked for with a `?`, where many things of it have one name.
@MainActor final class AskedTests: XCTestCase {
    private final class Told: NSObject, UITableViewDelegate, UICollectionViewDelegateFlowLayout {
        var heard: [String] = []
        func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) { heard.append("row \(indexPath.row)") }
        func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { 30 + CGFloat(indexPath.row) }
        func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) { heard.append("item \(indexPath.item)") }
        func collectionView(_ collectionView: UICollectionView, layout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize { CGSize(width: 10, height: indexPath.item) }
        func scrollViewDidScroll(_ scrollView: UIScrollView) { heard.append("scrolled") }
    }

    func testATable() throws {
        let table = UITableView(), told = Told()
        table.delegate = told
        table.delegate?.tableView?(table, didSelectRowAt: [0, 1])
        table.delegate?.tableView?(table, didSelectRowAt: IndexPath(row: 2, section: 0))
        let chosen = { table.delegate?.tableView?(table, didSelectRowAt: [0, 3]) }, height = { table.delegate?.tableView?(table, heightForRowAt: [0, 4]) }
        chosen()
        [5, 6].forEach { told.tableView(table, didSelectRowAt: [0, $0]) }
        XCTAssertEqual(told.heard, ["row 1", "row 2", "row 3", "row 5", "row 6"])
        XCTAssertEqual(height(), 34)
        XCTAssertNil(table.delegate?.tableView?(table, heightForHeaderInSection: 0))
        table.delegate?.scrollViewDidScroll?(table)
        XCTAssertEqual(told.heard.last, "scrolled")
    }

    func testACollection() throws {
        let layout = UICollectionViewFlowLayout(), grid = UICollectionView(frame: .zero, collectionViewLayout: layout), told = Told()
        grid.delegate = told
        grid.delegate?.collectionView?(grid, didSelectItemAt: [0, 1])
        let chosen = { grid.delegate?.collectionView?(grid, didSelectItemAt: [0, 2]) }
        chosen()
        XCTAssertEqual(told.heard, ["item 1", "item 2"])
        let flow = grid.delegate as? any UICollectionViewDelegateFlowLayout
        XCTAssertEqual(flow?.collectionView?(grid, layout: layout, sizeForItemAt: [0, 7]), CGSize(width: 10, height: 7))
        XCTAssertNil(flow?.collectionView?(grid, layout: layout, insetForSectionAt: 0))
    }
}
