@_spi(Modules) import Charts
import Spatial

// What charts with depth are turned by.

extension Chart3DPose {
    public var azimuth: Angle2D { get { Angle2D(degrees: around) } set { around = newValue.degrees } }
    public var inclination: Angle2D { get { Angle2D(degrees: up) } set { up = newValue.degrees } }
    public init(azimuth a: Angle2D, inclination i: Angle2D) { self.init(a.degrees, i.degrees) }
}
/// The chart that it is in says that it can't be drawn.
extension Chart3DContent { public nonisolated func symbolRotation(_ r: Rotation3D) -> some Chart3DContent { self } }
