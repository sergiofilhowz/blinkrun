import SwiftUI
import UIKit

/// The fonts that an iPhone has by name.
struct FacesScreen: View {
    private let names = ["Helvetica", "Helvetica-Bold", "Helvetica-Oblique", "HelveticaNeue-Light", "ArialMT", "Georgia", "Georgia-Bold", "TimesNewRomanPSMT", "AvenirNext-Regular", "AvenirNext-DemiBold", "Futura-Medium", "Palatino-Roman", "Baskerville", "Verdana", "TrebuchetMS", "GillSans", "Optima-Regular", "Didot", "AmericanTypewriter", "Menlo-Regular", "CourierNewPSMT", "Rockwell-Regular", "MarkerFelt-Thin", "Copperplate"]
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(names, id: \.self) { n in Text("\(n) AVATAR To 0123").font(.custom(n, size: 17)).background(Color.yellow.opacity(0.2)) }
            Text("The system's with serifs AVATAR").font(.system(size: 17, design: .serif)).background(Color.yellow.opacity(0.2))
            Text("The same in bold and slanted").font(.system(size: 17, weight: .bold, design: .serif)).italic()
            HStack { Text("Georgia bold").font(.custom("Georgia", size: 15)).bold(); Text("italic").font(.custom("Georgia", size: 15)).italic(); Text("heavy").font(.custom("AvenirNext-Regular", size: 15).weight(.heavy)) }
        }
    }
}
