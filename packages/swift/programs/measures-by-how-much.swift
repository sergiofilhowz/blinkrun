// Units that go with how much there is of something.
// What is expected here is what an iPhone with iOS 27 says.
import Foundation

let measures = MeasurementFormatter(); measures.locale = Locale(identifier: "en_US"); measures.unitOptions = .naturalScale
for (v, u) in [(0.5, UnitLength.meters), (3, .meters), (1500, .meters), (1e-4, .meters)] { print(measures.string(from: Measurement(value: v, unit: u)), terminator: "; ") }
for (v, u) in [(10.0, UnitMass.grams), (900, .grams), (2e6, .grams)] { print(measures.string(from: Measurement(value: v, unit: u)), terminator: "; ") }
measures.locale = Locale(identifier: "de_DE")
for (v, u) in [(0.5, UnitLength.meters), (1500, .meters)] { print(measures.string(from: Measurement(value: v, unit: u)), terminator: "; ") }
print(measures.string(from: Measurement(value: 123_456_789, unit: UnitInformationStorage.bytes)))
