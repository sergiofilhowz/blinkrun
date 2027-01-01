import SwiftUI

/// An animation that goes a part of the way and stays there: what is half way can be looked at.
struct Held: CustomAnimation {
    var part = 0.35
    func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? { var v = value; v.scale(by: part); return v }
}
struct Leaning: Shape {
    var by: Double
    var animatableData: Double { get { by } set { by = newValue } }
    func path(in r: CGRect) -> Path { Path { p in p.move(to: CGPoint(x: r.minX + r.width * by, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.closeSubpath() } }
}
struct Wide: ViewModifier { let on: Bool; func body(content: Content) -> some View { content.scaleEffect(x: on ? 1 : 0.2).opacity(on ? 1 : 0.5) } }
struct Shifted: GeometryEffect {
    var by: CGFloat
    var animatableData: CGFloat { get { by } set { by = newValue } }
    func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(translationX: by * size.width, y: 0)) }
}
/// Says the number that it is given on the way.
struct Counting: View, Animatable {
    var n: Double
    var animatableData: Double { get { n } set { n = newValue } }
    var body: some View { Text("\(n, specifier: "%.1f")").font(.system(size: 20)).monospacedDigit() }
}

/// Something in a room of its own that has changed a part of the way.
private struct Half<V: View>: View {
    @State private var on = false
    let part: Double, content: (Bool) -> V
    init(_ part: Double = 0.35, @ViewBuilder _ content: @escaping (Bool) -> V) { (self.part, self.content) = (part, content) }
    var body: some View {
        ZStack { Color(.systemGray6); content(on) }.frame(width: 84, height: 72)
            .onAppear { DispatchQueue.main.async { withAnimation(Animation(Held(part: part))) { on = true } } }
    }
}
private struct Halves4<V: View>: View {
    @ViewBuilder let content: V
    var body: some View { LazyVGrid(columns: Array(repeating: GridItem(.fixed(84), spacing: 8), count: 4), spacing: 8) { content }.frame(maxHeight: .infinity, alignment: .top).padding(.top, 8).background(Color(.systemBackground)) }
}

/// What modifiers say.
struct HalvesScreen: View {
    private var box: some View { Color.blue.frame(width: 30, height: 30) }
    var body: some View {
        Halves4 {
            Half { on in box.opacity(on ? 0 : 1) }
            Half { on in box.offset(x: on ? 24 : -24, y: on ? 10 : -10) }
            Half { on in box.scaleEffect(on ? 2 : 0.5) }
            Half { on in box.scaleEffect(x: on ? 2 : 1, y: on ? 0.5 : 1, anchor: on ? .topLeading : .center) }
            Half { on in box.rotationEffect(.degrees(on ? 200 : 0)) }
            Half { on in box.rotation3DEffect(.degrees(on ? 120 : 0), axis: (x: 0, y: 1, z: 0)) }
            Half { on in box.blur(radius: on ? 12 : 0) }
            Half { on in Color.blue.frame(width: 40, height: 40).cornerRadius(on ? 20 : 0) }
            Half { on in box.shadow(color: on ? .red : .black, radius: on ? 12 : 0, x: on ? 10 : 0, y: 4) }
            Half { on in box.brightness(on ? 0.5 : 0) }
            Half { on in box.saturation(on ? 0 : 1) }
            Half { on in box.hueRotation(.degrees(on ? 120 : 0)) }
            Half { on in (on ? Color.red : .blue).frame(width: 40, height: 40) }
            Half { on in Circle().fill(on ? Color.green : .red).frame(width: 40, height: 40) }
            Half { on in Text("Word").foregroundStyle(on ? Color.red : .blue) }
            Half { on in Text("Word").padding(8).background(on ? Color.yellow : .green) }
            Half { on in Circle().trim(from: 0, to: on ? 1 : 0.2).stroke(.blue, lineWidth: on ? 12 : 2).frame(width: 40, height: 40) }
            Half { on in Leaning(by: on ? 1 : 0).fill(.blue).frame(width: 40, height: 40) }
            Half { on in RoundedRectangle(cornerRadius: on ? 20 : 2).fill(.blue).frame(width: on ? 70 : 20, height: on ? 40 : 60) }
            Half { on in Color.blue.frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: on ? 22 : 0)) }
            Half { on in Color.blue.frame(width: 44, height: 44).border(on ? Color.red : .black, width: on ? 10 : 1) }
            Half { on in Rectangle().fill(LinearGradient(colors: on ? [.red, .yellow] : [.blue, .green], startPoint: on ? .top : .leading, endPoint: on ? .bottom : .trailing)).frame(width: 60, height: 50) }
            Half { on in box.modifier(Shifted(by: on ? 1 : -1)) }
            Half { on in Counting(n: on ? 100 : 0) }
            Half { on in Text("Word").font(.system(size: on ? 26 : 13)) }
            Half { on in Text(on ? "After" : "Before") }
            Half { on in Image(systemName: on ? "star.fill" : "star").font(.system(size: 30)) }
            Half { on in Text(on ? "128" : "95").contentTransition(.numericText()) }
            Half { on in Color.blue.frame(width: 60, height: 50).mask(alignment: .leading) { Color.black.frame(width: on ? 60 : 10) } }
            Half { on in Text("Word").tracking(on ? 6 : 0) }
            Half { on in ProgressView(value: on ? 1 : 0.1).frame(width: 70) }
            Half { on in Toggle("", isOn: .constant(on)).labelsHidden() }
        }
    }
}

/// Where things are, and what comes and goes.
struct ComesScreen: View {
    private var box: some View { Color.blue.frame(width: 30, height: 30) }
    private func coming(_ t: AnyTransition) -> some View { Half { on in if on { box.transition(t) } } }
    private func going(_ t: AnyTransition) -> some View { Half { on in if !on { box.transition(t) } } }
    var body: some View {
        Halves4 {
            Half { on in if on { box } }
            Half { on in if on { box } else { Color.red.frame(width: 50, height: 20) } }
            coming(.move(edge: .leading))
            coming(.move(edge: .bottom))
            going(.move(edge: .top))
            coming(.scale)
            coming(.scale(scale: 0.5, anchor: .topLeading).combined(with: .opacity))
            going(.slide)
            coming(.offset(x: 20, y: -20))
            coming(.asymmetric(insertion: .move(edge: .trailing), removal: .scale))
            going(.asymmetric(insertion: .move(edge: .trailing), removal: .scale))
            coming(.modifier(active: Wide(on: false), identity: Wide(on: true)))
            coming(.push(from: .bottom))
            going(.push(from: .leading))
            coming(AnyTransition(.blurReplace))
            coming(.identity)
            Half { on in VStack(spacing: 4) { Color.red.frame(width: 40, height: 12); if on { Color.green.frame(width: 40, height: 12) }; Color.blue.frame(width: 40, height: 12) } }
            Half { on in HStack(spacing: on ? 20 : 2) { box.frame(width: 14); box.frame(width: 14) } }
            Half { on in box.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: on ? .bottomTrailing : .topLeading) }
            Half { on in box.padding(on ? 20 : 0).background(Color.yellow) }
            Half { on in let l = on ? AnyLayout(HStackLayout(spacing: 4)) : AnyLayout(VStackLayout(spacing: 4)); l { Color.red.frame(width: 20, height: 20); Color.blue.frame(width: 20, height: 20) } }
            Half { on in VStack(spacing: 4) { ForEach(on ? [3, 1, 2] : [1, 2, 3], id: \.self) { n in Text("\(n)").font(.system(size: 13)).frame(width: CGFloat(20 * n)).background(Color.teal) } } }
            Half { on in Text(on ? "Words that need two lines" : "Words").padding(4).background(Color.yellow) }
            Half { on in HStack(spacing: 2) { Text("Left").font(.system(size: 13)); if on { Spacer() }; Text("Right").font(.system(size: 13)) } }
            Half { on in box.position(x: on ? 60 : 20, y: on ? 50 : 20) }
            Half { on in ZStack { Color.gray.frame(width: 60, height: 60); if on { Text("Up").font(.system(size: 13)).padding(4).background(.red).transition(.move(edge: .bottom).combined(with: .opacity)) } } }
            Matched()
            Half { on in Color.clear.overlay(alignment: on ? .top : .bottom) { box } }
            Half { on in ScrollView { VStack(spacing: 4) { if on { Color.red.frame(height: 20) }; Color.blue.frame(height: 20); Color.green.frame(height: 20) } } }
            Half { on in box.animation(nil, value: on).offset(x: on ? 20 : -20) }
            Half { on in box.offset(x: on ? 20 : -20).animation(nil, value: on) }
            Half { on in box.offset(x: on ? 20 : -20).animation(Animation(Held(part: 0.8)), value: on).offset(y: on ? 20 : -20) }
        }
    }
}
private struct Matched: View {
    @Namespace private var space
    var body: some View {
        Half { on in
            if on { Color.red.matchedGeometryEffect(id: 1, in: space).frame(width: 60, height: 20).frame(maxHeight: .infinity, alignment: .bottom) }
            else { Color.blue.matchedGeometryEffect(id: 1, in: space).frame(width: 20, height: 30).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading) }
        }
    }
}

/// How words and symbols become others, at several points of the way.
struct FadesScreen: View {
    private let parts = [0.1, 0.2, 0.5, 0.8]
    // Each room has an id of its own: a lazy container of Apple's shows one that comes twice only once.
    var body: some View {
        Halves4 {
            ForEach(parts.map { $0 + 1 }, id: \.self) { p in Half(p - 1) { on in Image(systemName: on ? "star.fill" : "star").font(.system(size: 30)) } }
            ForEach(parts.map { $0 + 2 }, id: \.self) { p in Half(p - 2) { on in Image(systemName: on ? "pause.fill" : "play.fill").font(.system(size: 30)) } }
            ForEach(parts.map { $0 + 3 }, id: \.self) { p in Half(p - 3) { on in Text(on ? "After" : "Before") } }
            ForEach(parts.map { $0 + 4 }, id: \.self) { p in Half(p - 4) { on in Text(on ? "Wide words" : "Few").font(.system(size: 13)).frame(maxWidth: .infinity, alignment: .leading) } }
            ForEach(parts.map { $0 + 5 }, id: \.self) { p in Half(p - 5) { on in Text(on ? "Wide words" : "Few").font(.system(size: 13)).frame(maxWidth: .infinity, alignment: .trailing) } }
            ForEach(parts.map { $0 + 6 }, id: \.self) { p in Half(p - 6) { on in Text("Word").font(.system(size: on ? 26 : 13)).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading) } }
            ForEach(parts.map { $0 + 7 }, id: \.self) { p in Half(p - 7) { on in Text("Some words on several lines").font(.system(size: on ? 11 : 15)).frame(width: on ? 80 : 60, alignment: .leading) } }
            ForEach(parts.map { $0 + 8 }, id: \.self) { p in Half(p - 8) { on in Text("Word").fontWeight(on ? .black : .thin).foregroundStyle(on ? .red : .blue) } }
        }
    }
}

/// What goes away. Something that is told to stay a part of the way out is gone at once on Apple's, so there it is a slow
/// animation, and the line at the bottom says how far it had come.
struct LeavesScreen: View {
    #if BLINKRUN_IOS
    private let slow = Animation(Held(part: ProcessInfo.processInfo.environment["PART"].flatMap { Double($0) } ?? 0.1))
    #else
    private let slow = Animation.linear(duration: 20)
    #endif
    @State private var on = true
    @Namespace private var space
    private var box: some View { Color.blue.frame(width: 30, height: 30) }
    private func room<V: View>(@ViewBuilder _ v: () -> V) -> some View { ZStack { Color(.systemGray6); v() }.frame(width: 84, height: 72) }
    var body: some View {
        VStack(alignment: .leading) {
            Halves4 {
                Group {
                    room { if on { box } }
                    room { if on { Color.red.frame(width: 50, height: 20) } else { box } }
                    room { if on { box.transition(.move(edge: .top)) } }
                    room { if on { box.transition(.slide) } }
                    room { if on { box.transition(.asymmetric(insertion: .move(edge: .trailing), removal: .scale)) } }
                    room { if on { box.transition(.push(from: .leading)) } }
                    room { if on { box.transition(.offset(x: 80, y: -80).combined(with: .opacity)) } }
                    room { if on { box.transition(.blurReplace) } }
                }
                Group {
                    room { VStack(spacing: 4) { Color.red.frame(width: 40, height: 12); if on { Color.green.frame(width: 40, height: 12) }; Color.blue.frame(width: 40, height: 12) } }
                    room { Color.gray.frame(width: 60, height: 60); if on { Color.red.frame(width: 30, height: 30) } }
                    room { Color.gray.frame(width: 60, height: 60); if on { Color.red.frame(width: 30, height: 30).zIndex(1) } }
                    room { Color.gray.frame(width: 60, height: 60); if on { Color.red.frame(width: 30, height: 30) }; Color.green.frame(width: 10, height: 50) }
                    room { if on { box.transition(.modifier(active: Wide(on: false), identity: Wide(on: true))) } }
                    room { if on { box.transition(.identity) } }
                    room { VStack(spacing: 2) { ForEach(on ? [1, 2, 3] : [1, 3], id: \.self) { n in Color.teal.frame(width: CGFloat(20 * n), height: 14) } } }
                    room {
                        if on { Color.blue.matchedGeometryEffect(id: 1, in: space).frame(width: 20, height: 30).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading) }
                        else { Color.red.matchedGeometryEffect(id: 1, in: space).frame(width: 60, height: 20).frame(maxHeight: .infinity, alignment: .bottom) }
                    }
                }
                Group {
                    room { ZStack { if on { Text("Gone").transition(.scale) } else { Text("Come").transition(.scale) } } }
                    room { VStack { if on { Text("Top") }; Text("Under") }.background(Color.yellow) }
                    room { ScrollView { VStack(spacing: 4) { if on { Color.red.frame(height: 20) }; Color.blue.frame(height: 20); Color.green.frame(height: 20) } } }
                    room { Text(on ? "One" : "Two").id(on) }
                }
            }
            Color.black.frame(width: on ? 0 : 400, height: 10)
        }
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { withAnimation(slow) { on = false } } }
    }
}

/// Pages, sheets, alerts, the keyboard and a switch, each coming and going by itself, a second and a half after the other: to be filmed.
struct GoesScreen: View {
    static let every = 1.5
    @State private var path: [Int] = []
    @State private var sheet = false
    @State private var half = false
    @State private var cover = false
    @State private var alert = false
    @State private var asks = false
    @State private var on = false
    @State private var words = ""
    @FocusState private var here: Bool
    private var lines: some View {
        ZStack(alignment: .topLeading) {
            Color.white
            ForEach([100, 200, 300], id: \.self) { x in Color.blue.frame(width: 4).offset(x: CGFloat(x)) }
            ForEach([300, 500], id: \.self) { y in Color.green.frame(height: 4).offset(y: CGFloat(y)) }
        }.ignoresSafeArea()
    }
    var body: some View {
        NavigationStack(path: $path) {
            ZStack(alignment: .top) {
                lines
                VStack { TextField("Name", text: $words).focused($here); Toggle("On", isOn: $on) }.padding(.horizontal, 20).background(.white)
            }
            .navigationTitle("Root").navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Int.self) { _ in Color.red.ignoresSafeArea().navigationTitle("Next") }
        }
        .sheet(isPresented: $sheet) { Color.red.ignoresSafeArea() }
        .sheet(isPresented: $half) { Color.red.ignoresSafeArea().presentationDetents([.medium]) }
        .fullScreenCover(isPresented: $cover) { Color.red.ignoresSafeArea() }
        .alert("Title", isPresented: $alert) { Button("Fine") {} } message: { Text("Words") }
        .confirmationDialog("Title", isPresented: $asks, titleVisibility: .visible) { Button("One") {}; Button("Two") {} }
        .task {
            for (i, go) in [{ path = [1] }, { path = [] }, { sheet = true }, { sheet = false }, { half = true }, { half = false }, { cover = true }, { cover = false }, { alert = true }, { alert = false }, { asks = true }, { asks = false }, { here = true }, { here = false }, { withAnimation { on = true } }, { on = false }].enumerated() {
                try? await Task.sleep(for: .seconds(i == 0 ? 2 : Self.every))
                go()
            }
        }
    }
}

/// Menus, popovers and questions that open by themselves, and pictures that become others slowly: to be filmed.
struct OpensScreen: View {
    @State private var popover = false
    @State private var asks = false
    @State private var on = false
    @State private var words = 0
    private let button = Opener()
    private struct Menued: UIViewRepresentable {
        let own: Opener
        func makeUIView(context: Context) -> UIButton {
            let b = own.button
            b.setTitle("Menu", for: .normal)
            b.setTitleColor(.systemBlue, for: .normal)
            b.showsMenuAsPrimaryAction = true
            b.menu = UIMenu(children: ["One", "Two", "Three"].map { UIAction(title: $0) { _ in } })
            return b
        }
        func updateUIView(_ b: UIButton, context: Context) {}
    }
    @MainActor final class Opener { let button = UIButton(type: .system) }
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.white
            ForEach([100, 200, 300], id: \.self) { x in Color.blue.frame(width: 4).offset(x: CGFloat(x)) }
            ForEach([300, 500], id: \.self) { y in Color.green.frame(height: 4).offset(y: CGFloat(y)) }
            Menued(own: button).frame(width: 80, height: 40).offset(x: 40, y: 200)
            Text("Popover").popover(isPresented: $popover) { Text("Words in it").padding(20).presentationCompactAdaptation(.popover) }.offset(x: 160, y: 210)
            Text("Asks").confirmationDialog("Title", isPresented: $asks, titleVisibility: .visible) { Button("One") {}; Button("Two") {} }.offset(x: 310, y: 210)
            Image(systemName: on ? "star.fill" : "star").font(.system(size: 60)).offset(x: 40, y: 600)
            Image(systemName: on ? "pause.fill" : "play.fill").font(.system(size: 60)).offset(x: 160, y: 600)
            Text("\(words)").font(.system(size: 60)).contentTransition(.numericText()).offset(x: 280, y: 600)
        }
        .ignoresSafeArea()
        .task {
            for (i, go) in [{ button.button.performPrimaryAction() }, { button.button.contextMenuInteraction?.dismissMenu() }, { popover = true }, { popover = false }, { asks = true }, { asks = false }, { withAnimation(.linear(duration: 2)) { on = true } }, { withAnimation { on = false } }, { withAnimation { words = 1 } }, { withAnimation(.linear(duration: 2)) { words = 128 } }].enumerated() {
                try? await Task.sleep(for: .seconds(i == 0 ? 2 : i == 7 || i == 9 ? 2.5 : 1.5))
                go()
            }
        }
    }
}
