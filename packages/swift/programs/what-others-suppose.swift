// What apps suppose of what nobody has told them yet
import UIKit
extension Sequence where Element: Equatable { func contains<S: Sequence>(_ e: S) -> Bool where S.Element == Element { e.allSatisfy { contains($0) } } }
@MainActor func whatOthersSuppose() {
    print("equal paths", UIBezierPath(ovalIn: CGRect(x: 1, y: 2, width: 3, height: 4)) == UIBezierPath(ovalIn: CGRect(x: 1, y: 2, width: 3, height: 4)))
    let w = UIBezierPath(rect: CGRect(x: 1, y: 2, width: 3, height: 4)); w.lineWidth = 3
    print("another width", w == UIBezierPath(rect: CGRect(x: 1, y: 2, width: 3, height: 4)), w.isEqual(UIBezierPath(rect: CGRect(x: 1, y: 2, width: 3, height: 5))), w.hash == (w.copy() as! UIBezierPath).hash)
    let t = UITableView(); print("sections", t.numberOfSections, t.numberOfRows(inSection: 0))
    let c = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout()); print("sections", c.numberOfSections)
    print("images", UIImage() == UIImage(), UIImage().hash == UIImage().hash)
    let f = UITextField(); f.attributedPlaceholder = NSAttributedString(string: "Held"); print("placeholder", f.placeholder as Any)
    f.attributedPlaceholder = NSAttributedString(string: "Held", attributes: [.foregroundColor: UIColor.blue]); print(f.attributedPlaceholder?.attribute(.foregroundColor, at: 0, effectiveRange: nil) as Any)
    f.placeholder = nil; print(f.attributedPlaceholder as Any)
    f.placeholder = "Plain"; print(f.attributedPlaceholder?.string as Any, f.attributedPlaceholder?.attributes(at: 0, effectiveRange: nil).keys.map(\.rawValue).sorted() as Any)
    let v = UIView(), line = UIView(); line.translatesAutoresizingMaskIntoConstraints = false; v.addSubview(line)
    NSLayoutConstraint.activate([line.heightAnchor.constraint(equalToConstant: 2), line.leadingAnchor.constraint(equalTo: v.leadingAnchor), line.trailingAnchor.constraint(equalTo: v.trailingAnchor), line.bottomAnchor.constraint(equalTo: v.bottomAnchor, constant: 0)])
    print("before a layout", line.frame)
    let m = UIFont(descriptor: UIFont.systemFont(ofSize: 10).fontDescriptor.addingAttributes([.featureSettings: [[UIFontDescriptor.FeatureKey.featureIdentifier: kNumberSpacingType, UIFontDescriptor.FeatureKey.typeIdentifier: kMonospacedNumbersSelector]]]), size: 0)
    print(m.pointSize, (m.fontDescriptor.fontAttributes[.featureSettings] as? [[UIFontDescriptor.AttributeName: Int]])?.first?.map { "\($0.key.rawValue) \($0.value)" }.sorted() as Any)
    print("contains", [1, 2, 3].contains([1, 3]), [1, 2, 3].contains([2, 3]))
}
await whatOthersSuppose()
