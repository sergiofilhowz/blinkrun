import CoreGraphics
import Foundation

// What an app says of a chart for who hears it as a tune or has it told point by point. Kept as it was said.

@MainActor @preconcurrency public protocol AXChart: NSObjectProtocol { var accessibilityChartDescriptor: AXChartDescriptor? { get set } }
public protocol AXDataAxisDescriptor: NSCopying { var title: String { get set }; var attributedTitle: NSAttributedString { get set } }
open class AXNumericDataAxisDescriptor: NSObject, AXDataAxisDescriptor, @unchecked Sendable {
    @_foreign public enum ScaleType: Int, Sendable { case linear, log10, ln }
    open var title: String { get { attributedTitle.string } set { attributedTitle = NSAttributedString(string: newValue) } }
    open var attributedTitle: NSAttributedString, scaleType = ScaleType.linear, range: ClosedRange<Double>, gridlinePositions: [Double], valueDescriptionProvider: (Double) -> String
    public init(title: String, range: ClosedRange<Double>, gridlinePositions: [Double] = [], valueDescriptionProvider f: @escaping (Double) -> String) { (attributedTitle, self.range, self.gridlinePositions, valueDescriptionProvider) = (NSAttributedString(string: title), range, gridlinePositions, f) }
    public init(attributedTitle t: NSAttributedString, range: ClosedRange<Double>, gridlinePositions: [Double] = [], valueDescriptionProvider f: @escaping (Double) -> String) { (attributedTitle, self.range, self.gridlinePositions, valueDescriptionProvider) = (t, range, gridlinePositions, f) }
    public func copy(with: NSZone? = nil) -> Any { let c = AXNumericDataAxisDescriptor(attributedTitle: attributedTitle, range: range, gridlinePositions: gridlinePositions, valueDescriptionProvider: valueDescriptionProvider); c.scaleType = scaleType; return c }
}
open class AXCategoricalDataAxisDescriptor: NSObject, AXDataAxisDescriptor, @unchecked Sendable {
    open var title: String { get { attributedTitle.string } set { attributedTitle = NSAttributedString(string: newValue) } }
    open var attributedTitle: NSAttributedString, categoryOrder: [String]
    public init(title: String, categoryOrder: [String]) { (attributedTitle, self.categoryOrder) = (NSAttributedString(string: title), categoryOrder) }
    public init(attributedTitle t: NSAttributedString, categoryOrder: [String]) { (attributedTitle, self.categoryOrder) = (t, categoryOrder) }
    public func copy(with: NSZone? = nil) -> Any { AXCategoricalDataAxisDescriptor(attributedTitle: attributedTitle, categoryOrder: categoryOrder) }
}
open class AXDataPointValue: NSObject, NSCopying, @unchecked Sendable {
    open var number: Double, category: String?
    public init(number: Double) { (self.number, category) = (number, nil) }
    public init(category: String) { (number, self.category) = (0, category) }
    public func copy(with: NSZone? = nil) -> Any { let c = AXDataPointValue(number: number); c.category = category; return c }
}
open class AXDataPoint: NSObject, NSCopying, @unchecked Sendable {
    public enum Value: Sendable { case number(Double), category(String) }
    open var xValue: AXDataPointValue, yValue: AXDataPointValue?, additionalValues: [Value], attributedLabel: NSAttributedString?
    open var label: String? { get { attributedLabel?.string } set { attributedLabel = newValue.map { NSAttributedString(string: $0) } } }
    private init(_ x: AXDataPointValue, _ y: AXDataPointValue?, _ more: [Value], _ l: NSAttributedString?) { (xValue, yValue, additionalValues, attributedLabel) = (x, y, more, l) }
    public convenience init(x: Double, y: Double? = nil, additionalValues: [Value] = [], label: String? = nil) { self.init(AXDataPointValue(number: x), y.map { AXDataPointValue(number: $0) }, additionalValues, label.map { NSAttributedString(string: $0) }) }
    public convenience init(x: String, y: Double? = nil, additionalValues: [Value] = [], label: String? = nil) { self.init(AXDataPointValue(category: x), y.map { AXDataPointValue(number: $0) }, additionalValues, label.map { NSAttributedString(string: $0) }) }
    public func copy(with: NSZone? = nil) -> Any { AXDataPoint(xValue, yValue, additionalValues, attributedLabel) }
}
open class AXDataSeriesDescriptor: NSObject, NSCopying, @unchecked Sendable {
    open var name: String? { get { attributedName?.string } set { attributedName = newValue.map { NSAttributedString(string: $0) } } }
    open var attributedName: NSAttributedString?, isContinuous: Bool, dataPoints: [AXDataPoint]
    public init(name: String, isContinuous: Bool, dataPoints: [AXDataPoint]) { (attributedName, self.isContinuous, self.dataPoints) = (NSAttributedString(string: name), isContinuous, dataPoints) }
    public init(attributedName n: NSAttributedString, isContinuous: Bool, dataPoints: [AXDataPoint]) { (attributedName, self.isContinuous, self.dataPoints) = (n, isContinuous, dataPoints) }
    public func copy(with: NSZone? = nil) -> Any { AXDataSeriesDescriptor(attributedName: attributedName ?? NSAttributedString(string: ""), isContinuous: isContinuous, dataPoints: dataPoints) }
}
open class AXChartDescriptor: NSObject, NSCopying, @unchecked Sendable {
    @_foreign public enum ContentDirection: Int, Sendable { case leftToRight, rightToLeft, topToBottom, bottomToTop, radialClockwise, radialCounterClockwise }
    open var title: String? { get { attributedTitle?.string } set { attributedTitle = newValue.map { NSAttributedString(string: $0) } } }
    open var attributedTitle: NSAttributedString?, summary: String?, contentDirection = ContentDirection.leftToRight, contentFrame = CGRect.zero
    open var series: [AXDataSeriesDescriptor], xAxis: any AXDataAxisDescriptor, yAxis: AXNumericDataAxisDescriptor?, additionalAxes: [any AXDataAxisDescriptor]?
    public init(title: String? = nil, summary: String? = nil, xAxis: any AXDataAxisDescriptor, yAxis: AXNumericDataAxisDescriptor? = nil, additionalAxes: [any AXDataAxisDescriptor] = [], series: [AXDataSeriesDescriptor]) { (attributedTitle, self.summary, self.xAxis, self.yAxis, self.additionalAxes, self.series) = (title.map { NSAttributedString(string: $0) }, summary, xAxis, yAxis, additionalAxes, series) }
    @_disfavoredOverload public init(attributedTitle t: NSAttributedString? = nil, summary: String? = nil, xAxis: any AXDataAxisDescriptor, yAxis: AXNumericDataAxisDescriptor? = nil, additionalAxes: [any AXDataAxisDescriptor] = [], series: [AXDataSeriesDescriptor]) { (attributedTitle, self.summary, self.xAxis, self.yAxis, self.additionalAxes, self.series) = (t, summary, xAxis, yAxis, additionalAxes, series) }
    public func copy(with: NSZone? = nil) -> Any { let c = AXChartDescriptor(attributedTitle: attributedTitle, summary: summary, xAxis: xAxis, yAxis: yAxis, additionalAxes: additionalAxes ?? [], series: series); (c.contentDirection, c.contentFrame) = (contentDirection, contentFrame); return c }
}
