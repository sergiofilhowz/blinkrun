#if !BLINKRUN_IOS
import SwiftUI
import UIKit

/// What lies on many flat colours, to see what it makes of each: a material, an effect of UIKit's, glass. And on edges, to see how far it blurs.
struct GroundsScreen: View {
    let kind: String
    static let colours: [(Double, Double, Double)] = {
        var all = (0..<16).map { let v = Double($0) / 15; return (v, v, v) }
        for a in [0, 0.5, 1.0] { for b in [0, 0.5, 1.0] { for c in [0, 0.5, 1.0] where !(a == b && b == c) { all.append((a, b, c)) } } }
        for h in 0..<14 { let c = UIColor(hue: CGFloat(h) / 14, saturation: 0.4, brightness: 0.8, alpha: 1); var (r, g, b) = (CGFloat(0), CGFloat(0), CGFloat(0)); c.getRed(&r, green: &g, blue: &b, alpha: nil); all.append((Double(r), Double(g), Double(b))) }
        for h in 0..<16 { let c = UIColor(hue: CGFloat(h) / 16, saturation: 1, brightness: 0.35, alpha: 1); var (r, g, b) = (CGFloat(0), CGFloat(0), CGFloat(0)); c.getRed(&r, green: &g, blue: &b, alpha: nil); all.append((Double(r), Double(g), Double(b))) }
        return all
    }()
    struct Effect: UIViewRepresentable { let make: () -> UIVisualEffect; func makeUIView(context: Context) -> UIVisualEffectView { UIVisualEffectView(effect: make()) }; func updateUIView(_ v: UIVisualEffectView, context: Context) {} }
    @ViewBuilder func plate(_ w: CGFloat, _ h: CGFloat) -> some View {
        let box = Color.clear.frame(width: w, height: h)
        switch kind.split(separator: ".").last ?? "" {
        case "ultraThin": box.background(.ultraThinMaterial)
        case "thin": box.background(.thinMaterial)
        case "regular": box.background(.regularMaterial)
        case "thick": box.background(.thickMaterial)
        case "ultraThick": box.background(.ultraThickMaterial)
        case "bar": box.background(.bar)
        case "xlight": Effect { UIBlurEffect(style: .extraLight) }.frame(width: w, height: h)
        case "light": Effect { UIBlurEffect(style: .light) }.frame(width: w, height: h)
        case "dark": Effect { UIBlurEffect(style: .dark) }.frame(width: w, height: h)
        case "usual": Effect { UIBlurEffect(style: .regular) }.frame(width: w, height: h)
        case "prominent": Effect { UIBlurEffect(style: .prominent) }.frame(width: w, height: h)
        case "glass": box.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 12))
        case "clear": box.glassEffect(.clear, in: RoundedRectangle(cornerRadius: 12))
        case "tinted": box.glassEffect(.regular.tint(.orange), in: RoundedRectangle(cornerRadius: 12))
        default: box
        }
    }
    var body: some View {
        if kind.hasPrefix("edges") {
            VStack(spacing: 0) {
                HStack(spacing: 0) { Color.black; Color.white }.frame(height: 200).overlay { plate(340, 140) }
                HStack(spacing: 0) { Color.white; Color.black.frame(width: 4); Color.white; Color.black.frame(width: 40); Color.white }.frame(height: 160).overlay { plate(340, 100) }
                VStack(spacing: 0) { ForEach(0..<20) { i in Color(white: i % 2 == 0 ? 1 : 0.6) } }.frame(height: 200).overlay { HStack { plate(120, 120); plate(48, 48); plate(120, 48) } }
                Color.white.frame(height: 160).overlay { plate(300, 100) }
            }
            .ignoresSafeArea()
        } else {
            VStack(spacing: 0) {
                ForEach(0..<12) { y in HStack(spacing: 0) { ForEach(0..<6) { x in let n = y * 6 + x, c = n < Self.colours.count ? Self.colours[n] : (1, 1, 1); ZStack { Color(red: c.0, green: c.1, blue: c.2); plate(44, 44) }.frame(width: 67, height: 62) } } }
            }
            .padding(.top, 62).ignoresSafeArea()
        }
    }
}
#endif
