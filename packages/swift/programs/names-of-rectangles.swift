// What of the C names of rectangles a program may still say
import UIKit
func namesOfRectangles() {
    let a = CGRect(x: 0, y: 0, width: 4, height: 2), b = CGRect(x: 2, y: 1, width: 4, height: 4)
    print([a, b].reduce(.null, CGRectUnion))
    print(CGRectUnion(a, b))
    print(CGRectIntersection(a, b))
    print(CGRectGetWidth(a), CGRectGetHeight(a), CGRectGetMinX(b), CGRectGetMidY(b), CGRectGetMaxX(b))
    print(CGRectEqualToRect(a, b), CGPointEqualToPoint(a.origin, b.origin), CGSizeEqualToSize(a.size, b.size))
    print(CGRectContainsPoint(a, b.origin), CGRectContainsRect(a, b), CGRectIntersectsRect(a, b))
    print(CGRectInset(a, 1, 1), CGRectOffset(a, 1, 1), CGRectIntegral(a), CGRectStandardize(a))
    print(CGRectMake(1, 2, 3, 4), CGPointMake(1, 2), CGSizeMake(3, 4))
    print(CGRectIsNull(a), CGRectIsEmpty(a), CGRectIsInfinite(a))
    print(a.equalTo(b), a.origin.equalTo(b.origin), a.size.equalTo(b.size))
}
namesOfRectangles()
