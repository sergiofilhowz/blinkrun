import SwiftUI

/// Who has a finger where something is cut, moved, seen through or larger than its place: each cell says how often its front and its
/// ground were tapped.
struct HitsScreen: View {
    @State private var front = [Int](repeating: 0, count: 24)
    @State private var ground = [Int](repeating: 0, count: 24)
    private func cell(_ n: Int, _ name: String, @ViewBuilder _ v: () -> some View) -> some View {
        HStack(spacing: 4) {
            Color.yellow.opacity(0.5).frame(width: 100, height: 56)
                .onTapGesture { ground[n] += 1 }
                .overlay { v().onTapGesture { front[n] += 1 } }
            Text("\(name)\n\(front[n]) \(ground[n])").font(.system(size: 11)).frame(width: 76, alignment: .leading)
        }
    }
    private var wide: some View { Rectangle().fill(.blue).frame(width: 80, height: 40) }
    var body: some View {
        LazyVGrid(columns: [GridItem(.fixed(184)), GridItem(.fixed(184))], spacing: 8) {
            Group {
                cell(0, "clipped") { wide.frame(width: 40, height: 40).clipped() }
                cell(1, "clipShape") { wide.frame(width: 40, height: 40).clipShape(.rect) }
                cell(2, "circle") { wide.clipShape(.circle) }
                cell(3, "corner") { wide.frame(width: 40, height: 40).cornerRadius(4) }
                cell(4, "mask small") { wide.mask { Rectangle().frame(width: 40) } }
                cell(5, "mask wide") { Rectangle().fill(.blue).frame(width: 40, height: 40).mask { Rectangle().frame(width: 90) } }
                cell(6, "faint") { wide.opacity(0.02) }
                cell(7, "gone") { wide.opacity(0) }
            }
            Group {
                cell(8, "clear") { Color.clear.frame(width: 80, height: 40) }
                cell(9, "fill clear") { Rectangle().fill(.clear).frame(width: 80, height: 40) }
                cell(10, "faint ink") { Rectangle().fill(.blue.opacity(0.01)).frame(width: 80, height: 40) }
                cell(11, "stroke") { Rectangle().stroke(.blue, lineWidth: 4).frame(width: 80, height: 40) }
                cell(12, "offset") { Rectangle().fill(.blue).frame(width: 40, height: 40).offset(x: 24) }
                cell(13, "larger") { Rectangle().fill(.blue).frame(width: 40, height: 20).scaleEffect(2) }
                cell(14, "smaller") { wide.scaleEffect(0.5) }
                cell(15, "turned") { Rectangle().fill(.blue).frame(width: 80, height: 10).rotationEffect(.degrees(45)) }
            }
            Group {
                cell(16, "hidden") { wide.hidden() }
                cell(17, "over") { Rectangle().fill(.blue).frame(width: 30, height: 30).overlay { Rectangle().stroke(.red).frame(width: 80, height: 40) } }
                cell(18, "ground") { Rectangle().fill(.blue).frame(width: 30, height: 30).background { Color.green.frame(width: 80, height: 40) } }
                cell(19, "picture") { Image(systemName: "circle").font(.system(size: 40)) }
                cell(20, "words") { Text("i i").font(.system(size: 30)).frame(width: 80) }
                cell(21, "stack") { HStack(spacing: 40) { Color.blue.frame(width: 20, height: 40); Color.blue.frame(width: 20, height: 40) } }
                cell(22, "shaped") { wide.frame(width: 40, height: 40).clipped().contentShape(.rect) }
                cell(23, "gradient") { LinearGradient(colors: [.clear, .clear], startPoint: .top, endPoint: .bottom).frame(width: 80, height: 40) }
            }
        }
    }
}
