import SwiftUI

private struct Flag: Shape {
    var stays = false
    var layoutDirectionBehavior: LayoutDirectionBehavior { stays ? .fixed : .mirrors }
    func path(in r: CGRect) -> Path { var p = Path(); p.move(to: r.origin); p.addLine(to: CGPoint(x: r.maxX, y: r.midY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.closeSubpath(); return p }
}
/// Everything that is turned over where words go from the right to the left, and what isn't.
struct TurnedScreen: View {
    private func cell<V: View>(@ViewBuilder _ v: () -> V) -> some View { v().frame(width: 84, height: 44).border(.gray.opacity(0.5)) }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                cell { Path(CGRect(x: 0, y: 0, width: 30, height: 20)).fill(.red) }
                cell { Flag().fill(.blue) }
                cell { Flag(stays: true).fill(.blue) }
                cell { Flag().stroke(.green, lineWidth: 3) }
            }
            HStack(spacing: 8) {
                cell { Color.red.frame(width: 20, height: 20).offset(x: 15) }
                cell { Color.red.frame(width: 20, height: 20).position(x: 20, y: 20) }
                cell { Color.red.frame(width: 40, height: 10).rotationEffect(.degrees(20)) }
                cell { Color.red.frame(width: 40, height: 10).rotationEffect(.degrees(20), anchor: .leading) }
            }
            HStack(spacing: 8) {
                cell { LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing) }
                cell { LinearGradient(colors: [.red, .blue], startPoint: .topLeading, endPoint: .bottomTrailing).clipShape(Flag()) }
                cell { RadialGradient(colors: [.red, .blue], center: .leading, startRadius: 0, endRadius: 60) }
                cell { AngularGradient(colors: [.red, .blue], center: .center) }
            }
            HStack(spacing: 8) {
                cell { Circle().trim(from: 0, to: 0.3).stroke(.red, lineWidth: 4).padding(4) }
                cell { UnevenRoundedRectangle(topLeadingRadius: 20, bottomTrailingRadius: 8).fill(.teal) }
                cell { Color.orange.frame(width: 40, height: 20).shadow(color: .black, radius: 0, x: 8, y: 4) }
                cell { Canvas { c, _ in c.fill(Path(CGRect(x: 0, y: 0, width: 30, height: 20)), with: .color(.red)) } }
            }
            HStack(spacing: 8) {
                cell { Image(systemName: "chevron.right") }
                cell { Image(systemName: "chevron.forward") }
                cell { Image(systemName: "arrow.right").flipsForRightToLeftLayoutDirection(true) }
                cell { Color.red.frame(width: 40, height: 10).scaleEffect(x: 0.5, anchor: .leading) }
            }
            HStack(spacing: 8) {
                cell { Color.red.frame(width: 30, height: 20).transformEffect(CGAffineTransform(translationX: 12, y: 0)) }
                cell { Color.red.frame(width: 40, height: 30).rotation3DEffect(.degrees(50), axis: (x: 0, y: 1, z: 0), anchor: .leading) }
                cell { Color.red.visualEffect { v, _ in v.offset(x: 20) }.frame(width: 20, height: 20) }
                cell { Flag().offset(x: 10, y: 0).fill(.purple) }
            }
            HStack(spacing: 8) {
                cell { Color.yellow.overlay(alignment: .topLeading) { Color.red.frame(width: 10, height: 10) } }
                cell { Color.yellow.mask(alignment: .leading) { Color.red.frame(width: 30) } }
                cell { Flag().fill(LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing)) }
                cell { GeometryReader { g in Path(CGRect(x: 0, y: 0, width: g.size.width / 3, height: 10)).fill(.red) } }
            }
            Text("Two lines of words that stand\nat their start").padding(.leading, 20).border(.red)
            Text("And at their end\nwith another under it").multilineTextAlignment(.trailing).border(.red)
            Toggle("Switch", isOn: .constant(true))
            Slider(value: .constant(0.3))
            ProgressView(value: 0.3)
            Stepper("Steps", value: .constant(3))
            HStack { Label("Label", systemImage: "star"); Spacer(); Button("Button") {}.buttonStyle(.bordered) }
        }
        .padding(16)
        .environment(\.layoutDirection, .rightToLeft)
    }
}
