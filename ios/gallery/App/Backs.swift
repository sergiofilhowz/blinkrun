import SwiftUI
import UIKit

/// One screen over another, and what each is told as a finger draws the upper one away, or lets it come back.
struct BacksScreen: View {
    enum Kind { case uikit, swiftui, edges }
    let log = DragLog()
    let kind: Kind
    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch kind {
                case .uikit: Stack(log: log)
                case .swiftui: Pages(log: log)
                case .edges: Edges(log: log)
                }
            }
            .frame(height: 430)
            Divider()
            VStack(alignment: .leading, spacing: 0) { ForEach(Array(log.lines.enumerated()), id: \.offset) { Text($0.element).font(.system(size: 9)) } }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
            Spacer(minLength: 0)
        }
        .ignoresSafeArea()
    }

    private struct Pages: View {
        let log: DragLog
        @State private var path = [1]
        var body: some View {
            NavigationStack(path: $path) {
                page("Below").navigationDestination(for: Int.self) { page("Page \($0)") }
            }
            .onChange(of: path) { log.say("path \(path)") }
        }
        private func page(_ name: String) -> some View {
            List(0..<20) { NavigationLink("\(name), row \($0)", value: $0) }
                .navigationTitle(name)
                .onAppear { log.say("\(name) appears") }
                .onDisappear { log.say("\(name) goes") }
        }
    }

    private struct Stack: UIViewControllerRepresentable {
        let log: DragLog
        func makeCoordinator() -> Ear { Ear(log) }
        func makeUIViewController(context: Context) -> UINavigationController {
            let n = UINavigationController(rootViewController: Page("Below", log))
            n.pushViewController(Page("Page", log), animated: false)
            n.delegate = context.coordinator
            n.interactivePopGestureRecognizer?.addTarget(context.coordinator, action: #selector(Ear.pulls))
            n.interactiveContentPopGestureRecognizer?.addTarget(context.coordinator, action: #selector(Ear.pulls))
            return n
        }
        func updateUIViewController(_ n: UINavigationController, context: Context) {}
    }
    private final class Ear: NSObject, UINavigationControllerDelegate {
        let log: DragLog
        init(_ l: DragLog) { log = l }
        private func state(_ n: UINavigationController) -> String {
            let t = n.transitionCoordinator
            return "\(n.viewControllers.count) \(n.topViewController?.title ?? "-") " + (t.map { "\($0.initiallyInteractive) \($0.isInteractive) \($0.isCancelled)" } ?? "still")
        }
        func navigationController(_ n: UINavigationController, willShow c: UIViewController, animated: Bool) {
            log.say("will show \(c.title ?? "") \(animated), \(state(n))")
            n.transitionCoordinator?.notifyWhenInteractionChanges { [log] in log.say("let go: \($0.isCancelled) \(String(format: "%.2f", $0.percentComplete))") }
            n.transitionCoordinator?.animate(alongsideTransition: nil) { [log] in log.say("over: \($0.isCancelled)") }
        }
        func navigationController(_ n: UINavigationController, didShow c: UIViewController, animated: Bool) { log.say("did show \(c.title ?? "") \(animated), \(state(n))") }
        @objc func pulls(_ g: UIGestureRecognizer) {
            guard g.state != .changed else { return }
            log.say("\(g is UIScreenEdgePanGestureRecognizer ? "edge" : "finger") \(g.state.rawValue)")
        }
    }
    private final class Page: UIViewController {
        let log: DragLog
        init(_ t: String, _ l: DragLog) { log = l; super.init(nibName: nil, bundle: nil); title = t }
        required init?(coder: NSCoder) { nil }
        private func say(_ s: String) { log.say("\(title ?? "") \(s) \(navigationController?.viewControllers.count ?? -1) \(isMovingFromParent)") }
        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .systemBackground
            let l = UILabel(frame: CGRect(x: 16, y: 200, width: 300, height: 30))
            l.text = title
            view.addSubview(l)
            let b = UIButton(type: .system, primaryAction: UIAction(title: "Next") { [weak self] _ in
                guard let self else { return }
                navigationController?.pushViewController(Page("Next", log), animated: true)
            })
            b.frame = CGRect(x: 16, y: 240, width: 100, height: 40)
            view.addSubview(b)
        }
        override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); say("will appear") }
        override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); say("is there") }
        override func viewWillDisappear(_ a: Bool) { super.viewWillDisappear(a); say("will go") }
        override func viewDidDisappear(_ a: Bool) { super.viewDidDisappear(a); say("is gone") }
        override func willMove(toParent p: UIViewController?) { super.willMove(toParent: p); say("moves to \(p == nil ? "none" : "one")") }
        override func didMove(toParent p: UIViewController?) { super.didMove(toParent: p); say("moved to \(p == nil ? "none" : "one")") }
    }
    /// Says from where a finger is one that comes over an edge.
    private struct Edges: UIViewRepresentable {
        let log: DragLog
        @MainActor final class Ear: NSObject {
            let log: DragLog
            init(_ l: DragLog) { log = l }
            @objc func pulls(_ g: UIScreenEdgePanGestureRecognizer) {
                let p = g.location(in: nil), t = g.translation(in: nil)
                log.say("\(g.edges.rawValue) \(g.state.rawValue) at \(DragLog.at(p)) by \(DragLog.at(t))", often: g.state == .changed)
            }
        }
        func makeCoordinator() -> Ear { Ear(log) }
        func makeUIView(context: Context) -> UIView {
            let v = UIView()
            v.backgroundColor = .secondarySystemBackground
            for e in [UIRectEdge.left, .right, .bottom] {
                let g = UIScreenEdgePanGestureRecognizer(target: context.coordinator, action: #selector(Ear.pulls))
                g.edges = e
                v.addGestureRecognizer(g)
            }
            return v
        }
        func updateUIView(_ v: UIView, context: Context) {}
    }
}
