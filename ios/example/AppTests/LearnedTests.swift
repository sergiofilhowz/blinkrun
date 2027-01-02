import CoreML
import UIKit
import Vision
import XCTest

/// Models of Core ML's, all written by hand. `Price` is 2 for each `a`, 10 for each `n`, and 5. `Shows` says which colour a picture has most of,
/// and `Finds` finds the same three boxes in every picture, two of which lie on each other.
final class LearnedTests: XCTestCase {
    /// The class that Xcode writes for a model that lies in the project
    func testTheClassOfAModel() async throws {
        let m = try Price(configuration: MLModelConfiguration())
        XCTAssertEqual(try m.prediction(a: 1.5, n: 2).price, 28)
        XCTAssertEqual(try m.predictions(inputs: [PriceInput(a: 0, n: 0), PriceInput(a: 1, n: 1)]).map(\.price), [5, 17])
        let later = try await Price.load()
        let o = try await later.prediction(input: PriceInput(a: -2, n: 1))
        XCTAssertEqual(o.price, 11)
        XCTAssertEqual(o.featureNames, ["price"])
    }

    func testWhatAModelSaysOfItself() throws {
        let d = try MLModel(contentsOf: Price.urlOfModelInThisBundle).modelDescription
        XCTAssertEqual(d.predictedFeatureName, "price")
        XCTAssertEqual(d.inputDescriptionsByName.mapValues(\.type), ["a": .double, "n": .int64])
        XCTAssertEqual(d.metadata[.author] as? String, "Ann")
        XCTAssertEqual(d.metadata[.creatorDefinedKey] as? [String: String], ["made": "by hand"])
    }

    func testWhatIsMissing() throws {
        let m = try MLModel(contentsOf: Price.urlOfModelInThisBundle)
        XCTAssertThrowsError(try m.prediction(from: MLDictionaryFeatureProvider(dictionary: ["a": 1.5]))) { XCTAssertEqual(($0 as NSError).domain, MLModelErrorDomain) }
    }

    func testArrays() throws {
        let a = try MLMultiArray(shape: [2, 3], dataType: .double)
        for i in 0..<6 { a[i] = NSNumber(value: Double(i) * 1.5) }
        XCTAssertEqual(a.strides, [3, 1])
        XCTAssertEqual(a[[1, 2]], 7.5)
        let s = MLShapedArray<Double>(converting: a)
        XCTAssertEqual(s[1].scalars, [4.5, 6, 7.5])
        XCTAssertEqual(s[scalarAt: 1, 0], 4.5)
        XCTAssertEqual(s.transposed().shape, [3, 2])
        XCTAssertEqual(MLMultiArray(concatenating: [a, a], axis: 1, dataType: .float32).shape, [2, 6])
    }

    private func picture(_ c: UIColor) -> CGImage {
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 16, height: 16), format: f).image { c.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 16, height: 16)) }.cgImage!
    }
    private func cpu() -> MLModelConfiguration { let c = MLModelConfiguration(); c.computeUnits = .cpuOnly; return c }

    func testANetworkThatSaysWhatItSees() throws {
        let m = try Shows(configuration: cpu())
        for (c, name) in [(UIColor.red, "red"), (.green, "green"), (.blue, "blue")] { XCTAssertEqual(try m.prediction(imageWith: picture(c)).label, name) }
        let all = try m.prediction(imageWith: picture(.red)).share
        XCTAssertEqual(all.values.reduce(0, +), 1, accuracy: 0.001)
        // e to the 4, beside two times 1
        XCTAssertEqual(all["red"] ?? 0, 0.9647, accuracy: 0.01)
    }

    func testVisionWithAModel() throws {
        let r = VNCoreMLRequest(model: try VNCoreMLModel(for: Shows(configuration: cpu()).model))
        try VNImageRequestHandler(cgImage: picture(.blue)).perform([r])
        let all = try XCTUnwrap(r.results as? [VNClassificationObservation])
        XCTAssertEqual(all.first?.identifier, "blue")
        XCTAssertEqual(all.count, 3)
    }

    func testVisionFindsThings() throws {
        let r = VNCoreMLRequest(model: try VNCoreMLModel(for: Finds(configuration: cpu()).model))
        r.imageCropAndScaleOption = .scaleFill
        try VNImageRequestHandler(cgImage: picture(.blue)).perform([r])
        let all = try XCTUnwrap(r.results as? [VNRecognizedObjectObservation])
        XCTAssertEqual(all.map { $0.labels.first?.identifier }, ["cat", "dog"])
        XCTAssertEqual(all[0].boundingBox.minY, 0.65, accuracy: 0.001)
    }

    func testAModelWithoutAPicture() throws {
        XCTAssertThrowsError(try VNCoreMLModel(for: Price(configuration: cpu()).model))
    }
}
