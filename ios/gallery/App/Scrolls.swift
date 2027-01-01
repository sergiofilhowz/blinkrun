import SwiftUI
import UIKit

/// Scroll views of UIKit that write down where they are and when: how far a flick goes, what the end gives way, how pages turn.
struct ScrollsScreen: UIViewControllerRepresentable {
    let kind: Int
    final class Own: UIViewController, UIScrollViewDelegate {
        var kind = 0
        private let scroll = UIScrollView()
        private var log: [String] = [], began = CACurrentMediaTime()
        private func say(_ what: String) {
            let p = scroll.contentOffset, g = scroll.panGestureRecognizer, m = g.translation(in: view), v = g.velocity(in: view)
            log.append(what + String(format: " %.4f %.3f %.3f | %.2f %.2f | %.1f %.1f", CACurrentMediaTime() - began, p.x, p.y, m.x, m.y, v.x, v.y))
        }
        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .systemBackground
            scroll.frame = view.bounds
            scroll.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            scroll.delegate = self
            view.addSubview(scroll)
            let size = kind == 1 ? CGSize(width: 402 * 6, height: 874) : kind >= 5 && kind != 7 && kind != 8 ? CGSize(width: 402, height: kind == 5 ? 400 : kind == 9 ? 60_000 : 1500) : CGSize(width: 402, height: 6000)
            scroll.contentSize = size
            (scroll.isPagingEnabled, scroll.alwaysBounceVertical) = (kind == 1, kind == 5)
            if kind == 4 || kind == 8 { scroll.decelerationRate = .fast }
            for i in 0..<60 {
                let v = UIView(frame: kind == 1 ? CGRect(x: CGFloat(i) * 402, y: 0, width: 201, height: 874) : CGRect(x: 0, y: CGFloat(i) * 100, width: 402, height: 50))
                v.backgroundColor = i % 3 == 0 ? .systemTeal : i % 3 == 1 ? .systemYellow : .systemPink
                if (kind == 1 ? v.frame.maxX <= size.width : v.frame.maxY <= size.height) { scroll.addSubview(v) }
            }
            if kind == 3 { let r = UIRefreshControl(); r.addAction(UIAction { [weak self, weak r] _ in self?.say("refresh"); self?.save(); DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self?.say("refreshed"); r?.endRefreshing(); self?.save() } }, for: .valueChanged); scroll.refreshControl = r }
        }
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            say("inset \(scroll.adjustedContentInset.top) \(scroll.adjustedContentInset.bottom)")
            guard kind == 2 else { return }
            for (i, y) in [500.0, 520, 5000, 0].enumerated() { DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) + 0.5) { [self] in say("goes"); scroll.setContentOffset(CGPoint(x: 0, y: y), animated: true) } }
        }
        func scrollViewDidScroll(_ v: UIScrollView) { say(v.isTracking ? "hand" : v.isDecelerating ? "coast" : "moves") }
        func scrollViewWillBeginDragging(_ v: UIScrollView) { say("begin") }
        func scrollViewWillEndDragging(_ v: UIScrollView, withVelocity s: CGPoint, targetContentOffset t: UnsafeMutablePointer<CGPoint>) { say(String(format: "leaves %.4f %.4f to %.3f %.3f", s.x, s.y, t.pointee.x, t.pointee.y)); if kind == 7 || kind == 8 { t.pointee.y = (t.pointee.y / 300).rounded() * 300 } }
        func scrollViewDidEndDragging(_ v: UIScrollView, willDecelerate on: Bool) { say("left \(on)") }
        func scrollViewWillBeginDecelerating(_ v: UIScrollView) { say("begins to coast") }
        func scrollViewDidEndDecelerating(_ v: UIScrollView) { say("stands"); save() }
        func scrollViewDidEndScrollingAnimation(_ v: UIScrollView) { say("is there"); save() }
        private func save() {
            guard let folder = ProcessInfo.processInfo.environment["MEASURE"] else { return }
            try? log.joined(separator: "\n").write(toFile: folder + "/scrolls\(kind).log", atomically: true, encoding: .utf8)
        }
    }
    func makeUIViewController(context: Context) -> Own { let c = Own(); c.kind = kind; return c }
    func updateUIViewController(_ c: Own, context: Context) {}
}

#if !BLINKRUN_IOS
/// Rows that a swipe takes away, in cards, from edge to edge, and while they are edited.
struct SwipeAwayScreen: View {
    let kind: Int
    @State private var rows = Array(0..<8)
    var body: some View {
        NavigationStack {
            Group {
                if kind == 1 { List { inside }.listStyle(.plain) } else { List { inside } }
            }
            .navigationTitle("Rows").navigationBarTitleDisplayMode(.inline)
            .toolbar { EditButton() }
        }
    }
    private var inside: some View {
        ForEach(rows, id: \.self) { i in
            if i % 2 == 0 { Label("Row \(i)", systemImage: "star") } else { VStack(alignment: .leading) { Text("Row \(i)"); Text("Two lines high").font(.footnote).foregroundStyle(.secondary) } }
        }
        .onDelete { rows.remove(atOffsets: $0) }
        .onMove { rows.move(fromOffsets: $0, toOffset: $1) }
    }
}
#else
struct SwipeAwayScreen: View { let kind: Int; var body: some View { Text("Not yet") } }
#endif
/// Pages and cards that a finger moves along, and what the scroll view says about it.
struct SlidesScreen: View {
    let kind: Int
    @State private var at: Int? = 0
    @State private var phase = "idle"
    var body: some View {
        VStack(spacing: 20) {
            if kind == 0 {
                ScrollView(.horizontal) { LazyHStack(spacing: 0) { ForEach(Array(0..<5), id: \.self) { i in Color(hue: Double(i) / 5, saturation: 0.7, brightness: 0.9).overlay { Text("\(i)").font(.largeTitle) }.containerRelativeFrame(.horizontal) } }.scrollTargetLayout() }
                    .scrollTargetBehavior(.paging).scrollPosition(id: $at).onScrollPhaseChange { _, p in phase = "\(p)" }.frame(height: 300)
            } else {
                ScrollView(.horizontal) { LazyHStack(spacing: 12) { ForEach(0..<12) { i in RoundedRectangle(cornerRadius: 20).fill(Color(hue: Double(i) / 12, saturation: 0.7, brightness: 0.9)).overlay { Text("\(i)").font(.largeTitle) }.frame(width: 250) } }.scrollTargetLayout() }
                    .contentMargins(.horizontal, 20, for: .scrollContent).scrollTargetBehavior(.viewAligned).scrollPosition(id: $at).onScrollPhaseChange { _, p in phase = "\(p)" }.frame(height: 300)
            }
            Text("At \(at ?? -1), \(phase)")
            TabView { ForEach(0..<3) { i in Text("Page \(i)").frame(maxWidth: .infinity, maxHeight: .infinity).background(i == 1 ? .yellow : .mint) } }.tabViewStyle(.page).frame(height: 200)
        }
    }
}
/// Pulled down, it gets what is new.
struct RefreshScreen: View {
    @State private var times = 0
    var body: some View {
        NavigationStack {
            List { ForEach(0..<30) { Text("Row \($0), \(times)") } }
                .refreshable { try? await Task.sleep(for: .seconds(1.5)); times += 1 }
                .navigationTitle("Refresh")
        }
    }
}
