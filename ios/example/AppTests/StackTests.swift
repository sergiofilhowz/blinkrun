import UIKit
import XCTest

/// A view that says how large it would like to be.
private final class Box: UIView {
    let own: CGSize
    init(_ w: CGFloat, _ h: CGFloat) { own = CGSize(width: w, height: h); super.init(frame: .zero) }
    required init?(coder: NSCoder) { fatalError() }
    override var intrinsicContentSize: CGSize { own }
}
@MainActor private func said(_ v: CGFloat) -> String { let r = (v * 1000).rounded() / 1000; return r == r.rounded() ? "\(Int(r))" : "\(Double(r))" }
@MainActor private func said(_ v: UIView) -> String { let f = v.frame; return [f.minX, f.minY, f.width, f.height].map { said($0) }.joined(separator: " ") }
@MainActor private func said(_ v: [UIView]) -> String { v.map { said($0) }.joined(separator: " | ") }
@MainActor private func label(_ t: String, _ size: CGFloat = 17, lines: Int = 1) -> UILabel { let l = UILabel(); (l.text, l.font, l.numberOfLines) = (t, .systemFont(ofSize: size), lines); return l }

/// Where constraints and stacks put views. The numbers are those of an iPhone 17 with the same views.
@MainActor final class StackTests: XCTestCase {
    private let room = UIView(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
    private func pin(_ v: UIView, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat? = nil, _ h: CGFloat? = nil, in up: UIView? = nil) {
        let up = up ?? room
        v.translatesAutoresizingMaskIntoConstraints = false
        up.addSubview(v)
        NSLayoutConstraint.activate([v.leftAnchor.constraint(equalTo: up.leftAnchor, constant: x), v.topAnchor.constraint(equalTo: up.topAnchor, constant: y)] + [w.map { v.widthAnchor.constraint(equalToConstant: $0) }, h.map { v.heightAnchor.constraint(equalToConstant: $0) }].compactMap { $0 })
    }
    private func stack(_ axis: NSLayoutConstraint.Axis = .horizontal, _ v: [UIView]? = nil) -> UIStackView { let s = UIStackView(arrangedSubviews: v ?? [Box(50, 20), Box(80, 30), Box(30, 40)]); (s.axis, s.spacing) = (axis, 10); return s }

    func testEveryDistributionAndAlignment() {
        let ways: [String: UIStackView.Distribution] = ["fill": .fill, "equal": .fillEqually, "parts": .fillProportionally, "spacing": .equalSpacing, "centering": .equalCentering]
        let lines: [String: UIStackView.Alignment] = ["fill": .fill, "leading": .leading, "center": .center, "trailing": .trailing, "first": .firstBaseline, "last": .lastBaseline]
        // Across or down, how it shares and lines up, and how wide it is made: 300 by 200, 100 by 60, or as it likes
        for line in """
            0 fill fill 300: 0 0 170 200 | 180 0 80 200 | 270 0 30 200
            0 fill fill 100: 0 0 0 60 | 10 0 50 60 | 70 0 30 60
            0 fill leading 300: 0 0 170 20 | 180 0 80 30 | 270 0 30 40
            0 fill leading 100: 0 0 0 20 | 10 0 50 30 | 70 0 30 40
            0 fill center 300: 0 90 170 20 | 180 85 80 30 | 270 80 30 40
            0 fill center 100: 0 20 0 20 | 10 15 50 30 | 70 10 30 40
            0 fill trailing 300: 0 180 170 20 | 180 170 80 30 | 270 160 30 40
            0 fill trailing 100: 0 40 0 20 | 10 30 50 30 | 70 20 30 40
            0 fill first 300: 0 160 170 20 | 180 160 80 30 | 270 160 30 40
            0 fill first 100: 0 20 0 20 | 10 20 50 30 | 70 20 30 40
            0 fill last 300: 0 20 170 20 | 180 10 80 30 | 270 0 30 40
            0 fill last 100: 0 20 0 20 | 10 10 50 30 | 70 0 30 40
            0 equal fill 300: 0 0 93.333 200 | 103.333 0 93.333 200 | 206.667 0 93.333 200
            0 equal fill 100: 0 0 26.667 60 | 36.667 0 26.667 60 | 73.333 0 26.667 60
            0 equal leading 300: 0 0 93.333 20 | 103.333 0 93.333 30 | 206.667 0 93.333 40
            0 equal leading 100: 0 0 26.667 20 | 36.667 0 26.667 30 | 73.333 0 26.667 40
            0 equal center 300: 0 90 93.333 20 | 103.333 85 93.333 30 | 206.667 80 93.333 40
            0 equal center 100: 0 20 26.667 20 | 36.667 15 26.667 30 | 73.333 10 26.667 40
            0 equal trailing 300: 0 180 93.333 20 | 103.333 170 93.333 30 | 206.667 160 93.333 40
            0 equal trailing 100: 0 40 26.667 20 | 36.667 30 26.667 30 | 73.333 20 26.667 40
            0 equal first 300: 0 160 93.333 20 | 103.333 160 93.333 30 | 206.667 160 93.333 40
            0 equal first 100: 0 20 26.667 20 | 36.667 20 26.667 30 | 73.333 20 26.667 40
            0 equal last 300: 0 20 93.333 20 | 103.333 10 93.333 30 | 206.667 0 93.333 40
            0 equal last 100: 0 20 26.667 20 | 36.667 10 26.667 30 | 73.333 0 26.667 40
            0 parts fill 300: 0 0 83.333 200 | 93.333 0 133.333 200 | 236.667 0 63.333 200
            0 parts fill 100: 0 0 27.667 60 | 37.667 0 44.667 60 | 92.333 0 7.667 60
            0 parts leading 300: 0 0 83.333 20 | 93.333 0 133.333 30 | 236.667 0 63.333 40
            0 parts leading 100: 0 0 27.667 20 | 37.667 0 44.667 30 | 92.333 0 7.667 40
            0 parts center 300: 0 90 83.333 20 | 93.333 85 133.333 30 | 236.667 80 63.333 40
            0 parts center 100: 0 20 27.667 20 | 37.667 15 44.667 30 | 92.333 10 7.667 40
            0 parts trailing 300: 0 180 83.333 20 | 93.333 170 133.333 30 | 236.667 160 63.333 40
            0 parts trailing 100: 0 40 27.667 20 | 37.667 30 44.667 30 | 92.333 20 7.667 40
            0 parts first 300: 0 160 83.333 20 | 93.333 160 133.333 30 | 236.667 160 63.333 40
            0 parts first 100: 0 20 27.667 20 | 37.667 20 44.667 30 | 92.333 20 7.667 40
            0 parts last 300: 0 20 83.333 20 | 93.333 10 133.333 30 | 236.667 0 63.333 40
            0 parts last 100: 0 20 27.667 20 | 37.667 10 44.667 30 | 92.333 0 7.667 40
            0 spacing fill 300: 0 0 50 200 | 120 0 80 200 | 270 0 30 200
            0 spacing fill 100: 0 0 0 60 | 10 0 50 60 | 70 0 30 60
            0 spacing leading 300: 0 0 50 20 | 120 0 80 30 | 270 0 30 40
            0 spacing leading 100: 0 0 0 20 | 10 0 50 30 | 70 0 30 40
            0 spacing center 300: 0 90 50 20 | 120 85 80 30 | 270 80 30 40
            0 spacing center 100: 0 20 0 20 | 10 15 50 30 | 70 10 30 40
            0 spacing trailing 300: 0 180 50 20 | 120 170 80 30 | 270 160 30 40
            0 spacing trailing 100: 0 40 0 20 | 10 30 50 30 | 70 20 30 40
            0 spacing first 300: 0 160 50 20 | 120 160 80 30 | 270 160 30 40
            0 spacing first 100: 0 20 0 20 | 10 20 50 30 | 70 20 30 40
            0 spacing last 300: 0 20 50 20 | 120 10 80 30 | 270 0 30 40
            0 spacing last 100: 0 20 0 20 | 10 10 50 30 | 70 0 30 40
            0 centering fill 300: 0 0 50 200 | 115 0 80 200 | 270 0 30 200
            0 centering fill 100: 0 0 30 60 | 40 0 20 60 | 70 0 30 60
            0 centering leading 300: 0 0 50 20 | 115 0 80 30 | 270 0 30 40
            0 centering leading 100: 0 0 30 20 | 40 0 20 30 | 70 0 30 40
            0 centering center 300: 0 90 50 20 | 115 85 80 30 | 270 80 30 40
            0 centering center 100: 0 20 30 20 | 40 15 20 30 | 70 10 30 40
            0 centering trailing 300: 0 180 50 20 | 115 170 80 30 | 270 160 30 40
            0 centering trailing 100: 0 40 30 20 | 40 30 20 30 | 70 20 30 40
            0 centering first 300: 0 160 50 20 | 115 160 80 30 | 270 160 30 40
            0 centering first 100: 0 20 30 20 | 40 20 20 30 | 70 20 30 40
            0 centering last 300: 0 20 50 20 | 115 10 80 30 | 270 0 30 40
            0 centering last 100: 0 20 30 20 | 40 10 20 30 | 70 0 30 40
            1 fill fill 300: 0 0 300 110 | 0 120 300 30 | 0 160 300 40
            1 fill fill 100: 0 0 100 0 | 0 10 100 0 | 0 20 100 40
            1 fill leading 300: 0 0 50 110 | 0 120 80 30 | 0 160 30 40
            1 fill leading 100: 0 0 50 0 | 0 10 80 0 | 0 20 30 40
            1 fill center 300: 125 0 50 110 | 110 120 80 30 | 135 160 30 40
            1 fill center 100: 25 0 50 0 | 10 10 80 0 | 35 20 30 40
            1 fill trailing 300: 250 0 50 110 | 220 120 80 30 | 270 160 30 40
            1 fill trailing 100: 50 0 50 0 | 20 10 80 0 | 70 20 30 40
            1 equal fill 300: 0 0 300 60 | 0 70 300 60 | 0 140 300 60
            1 equal fill 100: 0 0 100 13.333 | 0 23.333 100 13.333 | 0 46.667 100 13.333
            1 equal leading 300: 0 0 50 60 | 0 70 80 60 | 0 140 30 60
            1 equal leading 100: 0 0 50 13.333 | 0 23.333 80 13.333 | 0 46.667 30 13.333
            1 equal center 300: 125 0 50 60 | 110 70 80 60 | 135 140 30 60
            1 equal center 100: 25 0 50 13.333 | 10 23.333 80 13.333 | 35 46.667 30 13.333
            1 equal trailing 300: 250 0 50 60 | 220 70 80 60 | 270 140 30 60
            1 equal trailing 100: 50 0 50 13.333 | 20 23.333 80 13.333 | 70 46.667 30 13.333
            1 parts fill 300: 0 0 300 36.333 | 0 46.333 300 54.667 | 0 111 300 89
            1 parts fill 100: 0 0 100 11 | 0 21 100 16.333 | 0 47.333 100 12.667
            1 parts leading 300: 0 0 50 36.333 | 0 46.333 80 54.667 | 0 111 30 89
            1 parts leading 100: 0 0 50 11 | 0 21 80 16.333 | 0 47.333 30 12.667
            1 parts center 300: 125 0 50 36.333 | 110 46.333 80 54.667 | 135 111 30 89
            1 parts center 100: 25 0 50 11 | 10 21 80 16.333 | 35 47.333 30 12.667
            1 parts trailing 300: 250 0 50 36.333 | 220 46.333 80 54.667 | 270 111 30 89
            1 parts trailing 100: 50 0 50 11 | 20 21 80 16.333 | 70 47.333 30 12.667
            1 spacing fill 300: 0 0 300 20 | 0 75 300 30 | 0 160 300 40
            1 spacing fill 100: 0 0 100 0 | 0 10 100 0 | 0 20 100 40
            1 spacing leading 300: 0 0 50 20 | 0 75 80 30 | 0 160 30 40
            1 spacing leading 100: 0 0 50 0 | 0 10 80 0 | 0 20 30 40
            1 spacing center 300: 125 0 50 20 | 110 75 80 30 | 135 160 30 40
            1 spacing center 100: 25 0 50 0 | 10 10 80 0 | 35 20 30 40
            1 spacing trailing 300: 250 0 50 20 | 220 75 80 30 | 270 160 30 40
            1 spacing trailing 100: 50 0 50 0 | 20 10 80 0 | 70 20 30 40
            1 centering fill 300: 0 0 300 20 | 0 80 300 30 | 0 160 300 40
            1 centering fill 100: 0 0 100 20 | 0 30 100 0 | 0 40 100 20
            1 centering leading 300: 0 0 50 20 | 0 80 80 30 | 0 160 30 40
            1 centering leading 100: 0 0 50 20 | 0 30 80 0 | 0 40 30 20
            1 centering center 300: 125 0 50 20 | 110 80 80 30 | 135 160 30 40
            1 centering center 100: 25 0 50 20 | 10 30 80 0 | 35 40 30 20
            1 centering trailing 300: 250 0 50 20 | 220 80 80 30 | 270 160 30 40
            1 centering trailing 100: 50 0 50 20 | 20 30 80 0 | 70 40 30 20
            0 fill fill free: 20 100 180 40 | 0 0 50 40 | 60 0 80 40 | 150 0 30 40
            0 fill leading free: 20 100 180 40 | 0 0 50 20 | 60 0 80 30 | 150 0 30 40
            0 fill center free: 20 100 180 40 | 0 10 50 20 | 60 5 80 30 | 150 0 30 40
            0 fill trailing free: 20 100 180 40 | 0 20 50 20 | 60 10 80 30 | 150 0 30 40
            0 fill first free: 20 100 180 40 | 0 0 50 20 | 60 0 80 30 | 150 0 30 40
            0 fill last free: 20 100 180 40 | 0 20 50 20 | 60 10 80 30 | 150 0 30 40
            0 equal fill free: 20 100 260 40 | 0 0 80 40 | 90 0 80 40 | 180 0 80 40
            0 equal leading free: 20 100 260 40 | 0 0 80 20 | 90 0 80 30 | 180 0 80 40
            0 equal center free: 20 100 260 40 | 0 10 80 20 | 90 5 80 30 | 180 0 80 40
            0 equal trailing free: 20 100 260 40 | 0 20 80 20 | 90 10 80 30 | 180 0 80 40
            0 equal first free: 20 100 260 40 | 0 0 80 20 | 90 0 80 30 | 180 0 80 40
            0 equal last free: 20 100 260 40 | 0 20 80 20 | 90 10 80 30 | 180 0 80 40
            0 parts fill free: 20 100 180 40 | 0 0 50 40 | 60 0 80 40 | 150 0 30 40
            0 parts leading free: 20 100 180 40 | 0 0 50 20 | 60 0 80 30 | 150 0 30 40
            0 parts center free: 20 100 180 40 | 0 10 50 20 | 60 5 80 30 | 150 0 30 40
            0 parts trailing free: 20 100 180 40 | 0 20 50 20 | 60 10 80 30 | 150 0 30 40
            0 parts first free: 20 100 180 40 | 0 0 50 20 | 60 0 80 30 | 150 0 30 40
            0 parts last free: 20 100 180 40 | 0 20 50 20 | 60 10 80 30 | 150 0 30 40
            0 spacing fill free: 20 100 180 40 | 0 0 50 40 | 60 0 80 40 | 150 0 30 40
            0 spacing leading free: 20 100 180 40 | 0 0 50 20 | 60 0 80 30 | 150 0 30 40
            0 spacing center free: 20 100 180 40 | 0 10 50 20 | 60 5 80 30 | 150 0 30 40
            0 spacing trailing free: 20 100 180 40 | 0 20 50 20 | 60 10 80 30 | 150 0 30 40
            0 spacing first free: 20 100 180 40 | 0 0 50 20 | 60 0 80 30 | 150 0 30 40
            0 spacing last free: 20 100 180 40 | 0 20 50 20 | 60 10 80 30 | 150 0 30 40
            0 centering fill free: 20 100 190 40 | 0 0 50 40 | 60 0 80 40 | 160 0 30 40
            0 centering leading free: 20 100 190 40 | 0 0 50 20 | 60 0 80 30 | 160 0 30 40
            0 centering center free: 20 100 190 40 | 0 10 50 20 | 60 5 80 30 | 160 0 30 40
            0 centering trailing free: 20 100 190 40 | 0 20 50 20 | 60 10 80 30 | 160 0 30 40
            0 centering first free: 20 100 190 40 | 0 0 50 20 | 60 0 80 30 | 160 0 30 40
            0 centering last free: 20 100 190 40 | 0 20 50 20 | 60 10 80 30 | 160 0 30 40
            1 fill fill free: 20 100 80 110 | 0 0 80 20 | 0 30 80 30 | 0 70 80 40
            1 fill leading free: 20 100 80 110 | 0 0 50 20 | 0 30 80 30 | 0 70 30 40
            1 fill center free: 20 100 80 110 | 15 0 50 20 | 0 30 80 30 | 25 70 30 40
            1 fill trailing free: 20 100 80 110 | 30 0 50 20 | 0 30 80 30 | 50 70 30 40
            1 equal fill free: 20 100 80 140 | 0 0 80 40 | 0 50 80 40 | 0 100 80 40
            1 equal leading free: 20 100 80 140 | 0 0 50 40 | 0 50 80 40 | 0 100 30 40
            1 equal center free: 20 100 80 140 | 15 0 50 40 | 0 50 80 40 | 25 100 30 40
            1 equal trailing free: 20 100 80 140 | 30 0 50 40 | 0 50 80 40 | 50 100 30 40
            1 parts fill free: 20 100 80 110 | 0 0 80 20 | 0 30 80 30 | 0 70 80 40
            1 parts leading free: 20 100 80 110 | 0 0 50 20 | 0 30 80 30 | 0 70 30 40
            1 parts center free: 20 100 80 110 | 15 0 50 20 | 0 30 80 30 | 25 70 30 40
            1 parts trailing free: 20 100 80 110 | 30 0 50 20 | 0 30 80 30 | 50 70 30 40
            1 spacing fill free: 20 100 80 110 | 0 0 80 20 | 0 30 80 30 | 0 70 80 40
            1 spacing leading free: 20 100 80 110 | 0 0 50 20 | 0 30 80 30 | 0 70 30 40
            1 spacing center free: 20 100 80 110 | 15 0 50 20 | 0 30 80 30 | 25 70 30 40
            1 spacing trailing free: 20 100 80 110 | 30 0 50 20 | 0 30 80 30 | 50 70 30 40
            1 centering fill free: 20 100 80 120 | 0 0 80 20 | 0 40 80 30 | 0 80 80 40
            1 centering leading free: 20 100 80 120 | 0 0 50 20 | 0 40 80 30 | 0 80 30 40
            1 centering center free: 20 100 80 120 | 15 0 50 20 | 0 40 80 30 | 25 80 30 40
            1 centering trailing free: 20 100 80 120 | 30 0 50 20 | 0 40 80 30 | 50 80 30 40
            """.split(separator: "\n") {
            let halves = line.components(separatedBy: ": "), name = halves[0].split(separator: " ").map(String.init), s = stack(name[0] == "0" ? .horizontal : .vertical)
            (s.distribution, s.alignment) = (ways[name[1]]!, lines[name[2]]!)
            let free = name[3] == "free"
            pin(s, 20, 100, free ? nil : name[3] == "300" ? 300 : 100, free ? nil : name[3] == "300" ? 200 : 60)
            room.layoutIfNeeded()
            XCTAssertEqual(said((free ? [s] : []) + s.arrangedSubviews), halves[1], halves[0])
            s.removeFromSuperview()
        }
    }

    func testHiddenViewsTakeNoRoom() {
        let s = stack(), all = s.arrangedSubviews
        func there() -> String { room.layoutIfNeeded(); return said([s] + all) }
        pin(s, 20, 100)
        all[1].isHidden = true
        XCTAssertEqual(there(), "20 100 90 40 | 0 0 50 40 | 55 0 0 40 | 60 0 30 40")
        all[1].isHidden = false; all[0].isHidden = true
        XCTAssertEqual(there(), "20 100 120 40 | 0 0 0 40 | 0 0 80 40 | 90 0 30 40")
        all[1].isHidden = true; all[2].isHidden = true
        XCTAssertEqual(there(), "20 100 0 0 | 0 0 0 40 | 0 0 0 40 | 0 0 0 40")
        for a in all { a.isHidden = false }
        s.distribution = .fillEqually
        all[2].isHidden = true
        XCTAssertEqual(there(), "20 100 170 40 | 0 0 80 40 | 90 0 80 40 | 170 0 0 40")
        s.distribution = .equalSpacing
        XCTAssertEqual(there(), "20 100 140 40 | 0 0 50 40 | 60 0 80 40 | 140 0 0 40")
        // One that isn't arranged any more is still in it, and nothing says where.
        s.removeArrangedSubview(all[0])
        XCTAssertEqual(there(), "20 100 80 40 | 0 0 50 20 | 0 0 80 40 | 80 0 0 40")
        XCTAssertTrue(all[0].superview === s)
        all[1].removeFromSuperview()
        XCTAssertEqual(s.arrangedSubviews, [all[2]])
    }

    func testSpacesMarginsAndTheOtherWay() {
        let s = stack(), all = s.arrangedSubviews
        func there() -> String { room.layoutIfNeeded(); return said([s] + s.arrangedSubviews) }
        s.setCustomSpacing(30, after: all[0])
        pin(s, 20, 100)
        XCTAssertEqual(there(), "20 100 200 40 | 0 0 50 40 | 80 0 80 40 | 170 0 30 40")
        XCTAssertEqual(s.customSpacing(after: all[1]), UIStackView.spacingUseDefault)
        all[0].isHidden = true
        XCTAssertEqual(there(), "20 100 120 40 | 0 0 0 40 | 0 0 80 40 | 90 0 30 40")
        all[0].isHidden = false
        s.setCustomSpacing(UIStackView.spacingUseSystem, after: all[0])
        XCTAssertEqual(there(), "20 100 178 40 | 0 0 50 40 | 58 0 80 40 | 148 0 30 40")
        s.spacing = 5
        s.isLayoutMarginsRelativeArrangement = true
        XCTAssertEqual(there(), "20 100 165 40 | 0 0 50 40 | 50 0 80 40 | 135 0 30 40")
        s.layoutMargins = UIEdgeInsets(top: 1, left: 2, bottom: 3, right: 4)
        XCTAssertEqual(there(), "20 100 171 44 | 2 1 50 40 | 52 1 80 40 | 137 1 30 40")
        s.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 11, leading: 12, bottom: 13, trailing: 14)
        XCTAssertEqual(there(), "20 100 191 64 | 12 11 50 40 | 62 11 80 40 | 147 11 30 40")
        s.isLayoutMarginsRelativeArrangement = false
        s.semanticContentAttribute = .forceRightToLeft
        XCTAssertEqual(there(), "20 100 165 40 | 115 0 50 40 | 35 0 80 40 | 0 0 30 40")
        s.insertArrangedSubview(Box(5, 5), at: 1)
        XCTAssertEqual(there(), "20 100 183 40 | 133 0 50 40 | 120 0 5 40 | 35 0 80 40 | 0 0 30 40")
    }

    func testAStackInAStack() {
        let inner = stack(.vertical, [label("One"), label("Two and more")]), picture = Box(40, 40), s = stack(.horizontal, [picture, inner, UISwitch()])
        s.alignment = .center
        pin(s, 16, 100, 370)
        room.layoutIfNeeded()
        XCTAssertEqual(said([s] + s.arrangedSubviews + inner.arrangedSubviews), "16 100 370 50.667 | 0 5.333 181.333 40 | 191.333 0 107.667 50.667 | 309 11.333 63 28 | 0 0 107.667 20.333 | 0 30.333 107.667 20.333")
        picture.setContentHuggingPriority(.required, for: .horizontal)
        room.layoutIfNeeded()
        XCTAssertEqual(said([s] + s.arrangedSubviews), "16 100 370 50.667 | 0 5.333 40 40 | 50 0 249 50.667 | 309 11.333 63 28")
    }

    func testAViewThatIsHiddenInAnAnimationShrinksInIt() {
        let w = UIWindow(frame: room.bounds), s = stack(.vertical), first = s.arrangedSubviews[0]
        w.isHidden = false
        w.addSubview(room)
        pin(s, 20, 100)
        room.layoutIfNeeded()
        UIView.animate(withDuration: 0.3) { first.isHidden = true; self.room.layoutIfNeeded() }
        XCTAssertEqual(said([s] + s.arrangedSubviews), "20 100 80 80 | 0 0 80 0 | 0 0 80 30 | 0 40 80 40")
        XCTAssertNotNil(s.arrangedSubviews[1].layer.animationKeys())
    }

    // MARK: Constraints

    func testWhoGivesWay() {
        let a = label("First of two words"), b = label("Second of the two")
        for v in [a, b] { v.translatesAutoresizingMaskIntoConstraints = false; room.addSubview(v) }
        NSLayoutConstraint.activate([a.leadingAnchor.constraint(equalTo: room.leadingAnchor, constant: 20), a.topAnchor.constraint(equalTo: room.topAnchor, constant: 100), b.leadingAnchor.constraint(equalTo: a.trailingAnchor, constant: 8), b.trailingAnchor.constraint(equalTo: room.trailingAnchor, constant: -20), b.firstBaselineAnchor.constraint(equalTo: a.firstBaselineAnchor)])
        func there() -> String { room.layoutIfNeeded(); return said([a, b]) }
        a.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        XCTAssertEqual(there(), "20 100 135.667 20.333 | 163.667 100 218.333 20.333")
        a.setContentHuggingPriority(.defaultLow, for: .horizontal); b.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        XCTAssertEqual(there(), "20 100 215.333 20.333 | 243.333 100 138.667 20.333")
        a.text = "First of two that are too long for the line"
        a.setContentCompressionResistancePriority(.required, for: .horizontal)
        XCTAssertEqual(there(), "20 100 299.333 20.333 | 327.333 100 54.667 20.333")
        a.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        XCTAssertEqual(there(), "20 100 215.333 20.333 | 243.333 100 138.667 20.333")
    }

    func testGuidesShareTheRoomThatIsLeft() {
        let a = Box(50, 50), b = Box(30, 20), g = UILayoutGuide(), h = UILayoutGuide()
        for v in [a, b] { v.translatesAutoresizingMaskIntoConstraints = false; room.addSubview(v) }
        room.addLayoutGuide(g); room.addLayoutGuide(h)
        NSLayoutConstraint.activate([
            a.leadingAnchor.constraint(equalTo: room.leadingAnchor, constant: 16), a.topAnchor.constraint(equalTo: room.topAnchor, constant: 70), b.topAnchor.constraint(equalToSystemSpacingBelow: a.bottomAnchor, multiplier: 1),
            g.leadingAnchor.constraint(equalTo: a.trailingAnchor), g.trailingAnchor.constraint(equalTo: b.leadingAnchor), g.widthAnchor.constraint(equalTo: h.widthAnchor), h.leadingAnchor.constraint(equalTo: b.trailingAnchor), h.trailingAnchor.constraint(equalTo: room.trailingAnchor, constant: -16),
        ])
        room.layoutIfNeeded()
        XCTAssertEqual(said([a, b]), "16 70 50 50 | 211 128 30 20")
        XCTAssertEqual(g.layoutFrame, CGRect(x: 66, y: 0, width: 145, height: 0))
        XCTAssertEqual(h.layoutFrame, CGRect(x: 241, y: 0, width: 145, height: 0))
    }

    func testPlacesAreOnPixelsWhereTheyAreOnTheScreen() {
        let d = UIView(), e = UIView()
        pin(d, 10.4, 300.2, 99.1, 50.45)
        pin(e, 0.2, 0.5, in: d)
        NSLayoutConstraint.activate([e.widthAnchor.constraint(equalTo: d.widthAnchor, multiplier: 0.5), e.bottomAnchor.constraint(equalTo: d.bottomAnchor, constant: -0.15)])
        room.layoutIfNeeded()
        XCTAssertEqual(said([d, e]), "10.333 300.333 99.333 50.333 | 0.333 0.333 49.333 50")
    }

    func testAScrollViewIsAsLargeAsWhatIsTiedToItsContent() {
        let s = UIScrollView(), c = UIView(), float = UIView()
        pin(s, 0, 0, 402, 874)
        for v in [c, float] { v.translatesAutoresizingMaskIntoConstraints = false; s.addSubview(v) }
        let all = s.contentLayoutGuide, frame = s.frameLayoutGuide
        NSLayoutConstraint.activate([
            c.leadingAnchor.constraint(equalTo: all.leadingAnchor), c.trailingAnchor.constraint(equalTo: all.trailingAnchor), c.topAnchor.constraint(equalTo: all.topAnchor), c.bottomAnchor.constraint(equalTo: all.bottomAnchor), c.widthAnchor.constraint(equalTo: frame.widthAnchor), c.heightAnchor.constraint(equalToConstant: 2000),
            float.topAnchor.constraint(equalTo: frame.topAnchor, constant: 70), float.trailingAnchor.constraint(equalTo: frame.trailingAnchor, constant: -10), float.widthAnchor.constraint(equalToConstant: 40), float.heightAnchor.constraint(equalToConstant: 40),
        ])
        room.layoutIfNeeded()
        XCTAssertEqual(s.contentSize, CGSize(width: 402, height: 2000))
        s.contentOffset.y = 300
        room.layoutIfNeeded()
        XCTAssertEqual(said([c, float]), "0 0 402 2000 | 352 370 40 40")
    }

    func testWhatCannotBeTogetherAndWhatGoesByAFrame() {
        let a = UIView(), w = a.widthAnchor.constraint(equalToConstant: 100), low = a.widthAnchor.constraint(equalToConstant: 300), most = a.widthAnchor.constraint(lessThanOrEqualToConstant: 250)
        func wide(_ n: CGFloat, line: UInt = #line) { room.layoutIfNeeded(); XCTAssertEqual(a.frame.width, n, line: line) }
        pin(a, 0, 0, nil, 20)
        low.priority = .defaultHigh
        NSLayoutConstraint.activate([w, low, most])
        wide(100)
        w.isActive = false; wide(250)
        w.priority = UILayoutPriority(700); w.isActive = true; wide(250)
        w.priority = UILayoutPriority(800); wide(100)
        w.constant = 120; wide(120)
        // One that has a frame of its own, and one that is tied to it from outside
        let b = UIView(frame: CGRect(x: 30, y: 200, width: 120, height: 80)), c = UIView()
        room.addSubview(b); room.addSubview(c)
        c.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([c.topAnchor.constraint(equalTo: b.bottomAnchor, constant: 5), c.leadingAnchor.constraint(equalTo: b.centerXAnchor), c.widthAnchor.constraint(equalTo: b.widthAnchor), c.heightAnchor.constraint(equalToConstant: 10)])
        room.layoutIfNeeded()
        XCTAssertEqual(said(c), "90 285 120 10")
        b.frame = CGRect(x: 50, y: 100, width: 200, height: 100)
        room.layoutIfNeeded()
        XCTAssertEqual(said(c), "150 205 200 10")
        b.removeFromSuperview()
        XCTAssertEqual(room.constraints.count { $0.firstItem === c }, 0)
    }

    func testConstraintsAreSaidFromTheInsideOut() {
        final class Told: UIView {
            static var log: [String] = []
            var name = ""
            override func updateConstraints() { Self.log.append("says \(name)"); super.updateConstraints() }
            override func layoutSubviews() { Self.log.append("lays \(name) \(said(bounds.width))"); super.layoutSubviews() }
        }
        let a = Told(), b = Told()
        (a.name, b.name) = ("a", "b")
        func told() -> [String] { Told.log = []; room.layoutIfNeeded(); return Told.log }
        pin(a, 0, 0, 100, 100); pin(b, 5, 5, 10, 10, in: a)
        XCTAssertEqual(told(), ["says b", "says a", "lays a 100", "lays b 10"])
        a.constraints.first { $0.firstAttribute == .width }!.constant = 200
        XCTAssertEqual(told(), ["lays a 200"])
        b.setNeedsUpdateConstraints()
        XCTAssertEqual(told(), ["says b"])
    }
    /// Only words have a line: what has none begins, or ends, where the first of those does.
    func testLinesOfWordsBesideWhatHasNone() {
        func row(_ a: UIStackView.Alignment, _ order: [Int]) -> [String] {
            let box = UIView(), l = UILabel(), m = UILabel()
            (l.text, l.font, m.text) = ("Large", .boldSystemFont(ofSize: 30), "small")
            NSLayoutConstraint.activate([box.widthAnchor.constraint(equalToConstant: 30), box.heightAnchor.constraint(equalToConstant: 50)])
            let all = [box, l, m], s = UIStackView(arrangedSubviews: order.map { all[$0] }), room = UIView(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
            (s.alignment, s.spacing, s.translatesAutoresizingMaskIntoConstraints) = (a, 10, false)
            room.addSubview(s)
            NSLayoutConstraint.activate([s.topAnchor.constraint(equalTo: room.topAnchor), s.leadingAnchor.constraint(equalTo: room.leadingAnchor)])
            room.layoutIfNeeded()
            return s.arrangedSubviews.map { "\(Int($0.frame.minX.rounded())) \(Int($0.frame.minY.rounded()))" }
        }
        XCTAssertEqual(row(.firstBaseline, [0, 1, 2]), ["0 0", "40 0", "127 12"])
        XCTAssertEqual(row(.firstBaseline, [1, 2, 0]), ["0 0", "87 12", "137 0"])
        XCTAssertEqual(row(.lastBaseline, [1, 0, 2]), ["0 14", "87 0", "127 26"])
    }
    /// What is tied to an effect's own view says how large the effect is, also through another one.
    func testAnEffectIsAsLargeAsWhatIsInIt() {
        func effect(_ v: UIView) -> UIVisualEffectView {
            let e = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
            v.translatesAutoresizingMaskIntoConstraints = false
            e.contentView.addSubview(v)
            NSLayoutConstraint.activate([v.topAnchor.constraint(equalTo: e.contentView.topAnchor, constant: 4), v.bottomAnchor.constraint(equalTo: e.contentView.bottomAnchor, constant: -4), v.leadingAnchor.constraint(equalTo: e.contentView.leadingAnchor, constant: 10), v.trailingAnchor.constraint(equalTo: e.contentView.trailingAnchor, constant: -10)])
            return e
        }
        let one = effect(Box(50, 20)), two = effect(effect(Box(30, 10)))
        pin(one, 7, 9)
        pin(two, 7, 99)
        room.layoutIfNeeded()
        XCTAssertEqual(said([one, one.contentView, one.contentView.subviews[0], two]), "7 9 70 28 | 0 0 70 28 | 10 4 50 20 | 7 99 70 26")
    }
    /// Of two that hold on to their width as much as each other the one gives way of whose width a constraint spoke first.
    func testWhoGivesWayOfTwoAlike() {
        for hug in [251, 1000] as [Float] { for turned in [false, true] { for swapped in [false, true] {
            let box = UIView(frame: CGRect(x: 0, y: 0, width: 400, height: 40)), both = ["Big", "small"].map { t in let l = UILabel(); l.text = t; l.translatesAutoresizingMaskIntoConstraints = false; l.setContentHuggingPriority(UILayoutPriority(hug), for: .horizontal); return l }
            let (a, b) = (both[0], both[1])
            for l in swapped ? [b, a] : [a, b] { box.addSubview(l) }
            let all = [a.leadingAnchor.constraint(equalTo: box.leadingAnchor), b.leadingAnchor.constraint(equalTo: a.trailingAnchor), box.trailingAnchor.constraint(equalTo: b.trailingAnchor)]
            NSLayoutConstraint.activate((turned ? all.reversed() : all) + [a.topAnchor.constraint(equalTo: box.topAnchor), b.topAnchor.constraint(equalTo: box.topAnchor)])
            box.layoutIfNeeded()
            let kept = turned ? a : b
            XCTAssertEqual(kept.frame.width, kept.intrinsicContentSize.width, accuracy: 0.01, "\(hug) \(turned) \(swapped)")
        } } }
    }
}
