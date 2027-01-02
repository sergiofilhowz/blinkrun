import CoreGraphics

// A tree of layers as operations of a display list.

extension CATransform3D {
    /// First this one, then `b`: points are rows here.
    public func then(_ b: CATransform3D) -> CATransform3D {
        let x = [m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43, m44], y = [b.m11, b.m12, b.m13, b.m14, b.m21, b.m22, b.m23, b.m24, b.m31, b.m32, b.m33, b.m34, b.m41, b.m42, b.m43, b.m44]
        var out = [CGFloat](repeating: 0, count: 16)
        for r in 0..<4 { for c in 0..<4 { out[4 * r + c] = x[4 * r] * y[c] + x[4 * r + 1] * y[4 + c] + x[4 * r + 2] * y[8 + c] + x[4 * r + 3] * y[12 + c] } }
        return CATransform3D(out)
    }
    init(_ m: [CGFloat]) { self.init(); (m11, m12, m13, m14, m21, m22, m23, m24) = (m[0], m[1], m[2], m[3], m[4], m[5], m[6], m[7]); (m31, m32, m33, m34, m41, m42, m43, m44) = (m[8], m[9], m[10], m[11], m[12], m[13], m[14], m[15]) }
    /// Whether what lies in the plane of the screen stays in it, seen from straight ahead.
    public var isFlat: Bool { m13 == 0 && m23 == 0 && m14 == 0 && m24 == 0 && m44 == 1 }
    /// What it does to the plane, as three rows that a column of x, y and 1 goes through.
    public var onPlane: [CGFloat] { [m11, m21, m41, m12, m22, m42, m14, m24, m44] }
}
public func CATransform3DIsAffine(_ t: CATransform3D) -> Bool { t.isFlat && t.m31 == 0 && t.m32 == 0 && t.m33 == 1 && t.m34 == 0 && t.m43 == 0 }
/// Number by number: an app may have a `==` of its own for them, which asks this.
public func CATransform3DEqualToTransform(_ a: CATransform3D, _ b: CATransform3D) -> Bool {
    a.m11 == b.m11 && a.m12 == b.m12 && a.m13 == b.m13 && a.m14 == b.m14 && a.m21 == b.m21 && a.m22 == b.m22 && a.m23 == b.m23 && a.m24 == b.m24
        && a.m31 == b.m31 && a.m32 == b.m32 && a.m33 == b.m33 && a.m34 == b.m34 && a.m41 == b.m41 && a.m42 == b.m42 && a.m43 == b.m43 && a.m44 == b.m44
}
public func CATransform3DConcat(_ a: CATransform3D, _ b: CATransform3D) -> CATransform3D { a.then(b) }
public func CATransform3DTranslate(_ t: CATransform3D, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D { CATransform3DMakeTranslation(x, y, z).then(t) }
public func CATransform3DScale(_ t: CATransform3D, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D { CATransform3DMakeScale(x, y, z).then(t) }
public func CATransform3DRotate(_ t: CATransform3D, _ a: CGFloat, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D { CATransform3DMakeRotation(a, x, y, z).then(t) }
/// Around the line from the middle to x, y, z.
public func CATransform3DMakeRotation(_ a: CGFloat, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D {
    let n = (x * x + y * y + z * z).squareRoot()
    guard n > 0 else { return CATransform3DIdentity }
    let (x, y, z) = (x / n, y / n, z / n), (c, s) = (cos(a), sin(a)), k = 1 - c
    return CATransform3D([c + x * x * k, x * y * k + z * s, x * z * k - y * s, 0, y * x * k - z * s, c + y * y * k, y * z * k + x * s, 0, z * x * k + y * s, z * y * k - x * s, c + z * z * k, 0, 0, 0, 0, 1])
}
public func CATransform3DInvert(_ t: CATransform3D) -> CATransform3D {
    var a = [[t.m11, t.m12, t.m13, t.m14], [t.m21, t.m22, t.m23, t.m24], [t.m31, t.m32, t.m33, t.m34], [t.m41, t.m42, t.m43, t.m44]], b: [[CGFloat]] = [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1]]
    for i in 0..<4 {
        var best = i
        for r in i..<4 where abs(a[r][i]) > abs(a[best][i]) { best = r }
        // One that flattens everything has no inverse, and stays as it is.
        guard a[best][i] != 0 else { return t }
        a.swapAt(i, best); b.swapAt(i, best)
        let k = a[i][i]
        for c in 0..<4 { a[i][c] /= k; b[i][c] /= k }
        for r in 0..<4 where r != i { let f = a[r][i]; if f != 0 { for c in 0..<4 { a[r][c] -= f * a[i][c]; b[r][c] -= f * b[i][c] } } }
    }
    return CATransform3D(b.flatMap { $0 })
}

extension CALayer {
    /// The shape of its background, with its corners.
    public var outline: Outline { outline(bounds, inset: 0) }
    private func outline(_ r: CGRect, inset: CGFloat) -> Outline {
        if let own = corners { return .rounded(r.insetBy(dx: inset, dy: inset), own.map { max(0, $0 - inset) }, smooth: true) }
        let r = r.insetBy(dx: inset, dy: inset), most = min(bounds.width, bounds.height) / 2, k = max(0, min(cornerRadius, most) - inset)
        guard k > 0 else { return .rect(r) }
        func of(_ c: CACornerMask) -> CGFloat { maskedCorners.contains(c) ? k : 0 }
        return .rounded(r, [of(.layerMinXMinYCorner), of(.layerMaxXMinYCorner), of(.layerMaxXMaxYCorner), of(.layerMinXMaxYCorner)], smooth: true)
    }
    /// Edges that lie askew show their steps, unless the layer is asked to smooth them; round corners are smooth in any case, and so are those of a picture made of the layer first.
    @_spi(Modules) public var isSmooth: Bool { shouldRasterize || allowsEdgeAntialiasing && !edgeAntialiasingMask.isEmpty || corners != nil || cornerRadius > 0 }
    /// Whether a picture in it ends at the smooth edges that cut it off, or beyond them.
    @_spi(Modules) public func holds(_ picture: CGRect) -> Bool { masksToBounds && isSmooth && picture.insetBy(dx: -0.01, dy: -0.01).contains(bounds) }
    /// Whether what is written now is turned on the screen.
    nonisolated(unsafe) private static var isAskew = false
    /// How much is seen of each thing in a layer whose opacity isn't that of its group.
    nonisolated(unsafe) private static var handed: CGFloat = 1
    /// Whether its edges lie between the px.
    private func liesBetween(_ scale: CGFloat) -> Bool {
        if Self.isAskew { return !allowsEdgeAntialiasing }
        guard transform.isFlat else { return false }
        let r = bounds.applying(toSuper)
        return [r.minX, r.minY, r.maxX, r.maxY].contains { abs($0 * scale - ($0 * scale).rounded()) > 0.02 }
    }
    /// From its own space to its superlayer's, depth and all.
    var toSuper3D: CATransform3D {
        let t = CATransform3DMakeTranslation(-bounds.minX - anchorPoint.x * bounds.width, -bounds.minY - anchorPoint.y * bounds.height, -anchorPointZ).then(transform).then(CATransform3DMakeTranslation(position.x, position.y, zPosition))
        let side = turnsOver ? CATransform3D(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 2 * bounds.midX, ty: 0)).then(t) : t
        return isGeometryFlipped ? CATransform3D(over).then(side) : side
    }
    /// The part of its own space that it and those in it may draw on.
    var extent: CGRect {
        var r = bounds
        if shadowOpacity > 0 { r = r.union((shadowPath?.boundingBoxOfPath ?? bounds).offsetBy(dx: shadowOffset.width, dy: shadowOffset.height).insetBy(dx: -3 * shadowRadius, dy: -3 * shadowRadius)) }
        if !masksToBounds {
            let turns = copies.map { around($0).flat }
            for one in sublayers ?? [] where !one.isHidden { for t in turns { r = r.union(one.extent.applying(one.toSuper).applying(t)) } }
        }
        return r
    }

    /// Writes it and all it holds, in the space of its superlayer. `scale`: how many px a point there has.
    public func write(into list: DisplayList, scale: CGFloat, under: CATransform3D? = nil) {
        Self.lastScale = scale
        for (_, a) in animations where !Self.isStill {
            guard let a = a as? CATransition, let before = a.before, let now = a.moment(clock(Frame.time)) else { continue }
            let p = CGFloat(a.startProgress) + CGFloat(a.timingFunction.map { $0.value(at: now.part) } ?? now.part) * CGFloat(a.endProgress - a.startProgress)
            if clock(Frame.time + 1) != clock(Frame.time) { Frame.moves = true }
            pass(a, before, p, into: list, scale) { show(into: $0, scale: scale, under: under) }
            return
        }
        show(into: list, scale: scale, under: under)
    }
    /// What was there and what is, as a transition has both of them at this part of its way.
    private func pass(_ t: CATransition, _ before: DisplayList, _ p: CGFloat, into list: DisplayList, _ scale: CGFloat, now: (DisplayList) -> Void) {
        let place = toSuper, w = bounds.width, h = bounds.height
        // The way that the new one goes, in the space of the layer above.
        let way: CGVector = switch t.subtype { case .fromRight?: CGVector(dx: -w, dy: 0); case .fromTop?: CGVector(dx: 0, dy: -h); case .fromBottom?: CGVector(dx: 0, dy: h); default: CGVector(dx: w, dy: 0) }
        let far = CGPoint(x: way.dx * place.a + way.dy * place.c, y: way.dx * place.b + way.dy * place.d)
        func lay(_ k: CGFloat, opacity: CGFloat, _ body: () -> Void) {
            list.save()
            list.transform(CGAffineTransform(translationX: far.x * k, y: far.y * k))
            list.layer(opacity: opacity)
            body()
            list.restore()
            list.restore()
        }
        switch t.type {
        // The one that comes is all there half of the way on, and from there the other one goes.
        case .push, .moveIn, .reveal:
            let old = { lay(t.type == .moveIn ? 0 : p, opacity: min(1, 2 - 2 * p)) { list.append(before) } }, new = { lay(t.type == .reveal ? 0 : p - 1, opacity: min(1, 2 * p)) { now(list) } }
            if t.type == .reveal { new(); old() } else { old(); new() }
        case .curl: PageCurl(bounds.applying(place), p).write(before, over: { now(list) }, into: list, scale: scale)
        case .uncurl:
            let new = DisplayList()
            now(new)
            PageCurl(bounds.applying(place), 1 - p).write(new, over: { list.append(before) }, into: list, scale: scale)
        case .flip:
            // One plate with two sides turns around its middle, as far back as its near edge needs to stay as high as it was. It is seen from
            // one and a half times as far as it is wide and high together, and gets darker the less of it is seen.
            let all = (p < 0.5 ? t.drawn : extent).applying(place), m = CGPoint(x: bounds.midX, y: bounds.midY).applying(place), side = way.dx != 0
            let part = p < 0.5 ? p : p - 1, angle = part * .pi * (way.dx + way.dy > 0 ? 1 : -1), dim = 1 - 1.5 * abs(part)
            var deep = CATransform3DIdentity
            deep.m34 = -1 / (1.5 * (w + h))
            let back = CATransform3DMakeTranslation(0, 0, -(side ? w : h) / 2 * abs(sin(angle)))
            list.turned(all, CATransform3DMakeTranslation(-m.x, -m.y, 0).then(CATransform3DMakeRotation(angle, side ? 0 : -1, side ? 1 : 0, 0)).then(back).then(deep).then(CATransform3DMakeTranslation(m.x, m.y, 0)).onPlane)
            list.layer(filters: [.colors([dim, 0, 0, 0, 0, 0, dim, 0, 0, 0, 0, 0, dim, 0, 0, 0, 0, 0, 1, 0])])
            if p < 0.5 { list.append(before) } else { now(list) }
            list.restore()
            list.restore()
        default:
            // Both at once, as much of each as makes one whole.
            list.layer()
            list.layer(opacity: 1 - p, blend: .plusLighter)
            list.append(before)
            list.restore()
            list.layer(opacity: p, blend: .plusLighter)
            now(list)
            list.restore()
            list.restore()
        }
    }
    /// The px of a point in the last picture, for one that is to be made between two.
    nonisolated(unsafe) static var lastScale: CGFloat = 3
    private func show(into list: DisplayList, scale: CGFloat, under: CATransform3D?) {
        // What is drawn is kept: it is drawn for the size that the layer has, and not for one on the way there.
        if !animations.isEmpty { displayIfNeeded() }
        let undo = animations.isEmpty || Self.isStill ? nil : enact(Frame.time)
        defer { undo?() }
        guard !isHidden, !away, opacity > 0, hasTime else { return }
        var place = toSuper3D
        if let under { place = place.then(under) }
        if spreads { return writeLayers(into: list, scale: scale, under: place) }
        let askew = Self.isAskew
        defer { Self.isAskew = askew }
        if place.isFlat {
            if abs(place.m12) > 1e-6 || abs(place.m21) > 1e-6 { Self.isAskew = true }
            list.save()
            list.transform(place.flat)
        } else {
            // A context has no depth: what is turned in it isn't drawn there at all.
            if list.isOfContext { return }
            // Turned away from who looks at it.
            if !isDoubleSided { let m = place.onPlane; if (m[0] * m[4] - m[1] * m[3]) * m[8] < 0 { return } }
            list.turned(extent, place.onPlane, smooth: isSmooth)
        }
        writeOwn(into: list, scale: scale)
        list.restore()
    }
    /// The same in its own space, without its place, for a picture of it alone.
    public func writeOwn(into list: DisplayList, scale: CGFloat) {
        displayIfNeeded()
        var ends = 0
        if let filters, !filters.isEmpty { unready("the filters of a layer") as Void }
        // The end of a spring is less than what can be seen, and needs no group of its own.
        let own = isWrittenAbove && shareAbove > 0 ? opacity / shareAbove : opacity, opacity = own > 0.998 ? 1 : own
        let blend = mixing
        // On the screen its bounds cut its shadow off too; in a context they cut only what it holds, and that has a shadow.
        let shade = shadowOpacity > 0 && (!masksToBounds || list.isOfContext) ? shadowColor : nil
        // In a context each is as clear as the layer, what is drawn and its shadow behind it, and not both as one.
        let apart = list.isOfContext && shade != nil && opacity < 1
        // Where it isn't see-through as one, each thing in it is by itself, and so are those of the layers in it.
        let handed = Self.handed, whole = opacity < 1 && allowsGroupOpacity && !apart || mask != nil || blend != .normal, each = whole || apart ? 1 : handed * CGFloat(opacity)
        Self.handed = each
        defer { Self.handed = handed }
        if whole { list.layer(opacity: apart ? handed : handed * CGFloat(opacity), blend: blend); ends += 1 }
        if let c = shade {
            let c = c.copy(alpha: c.alpha * CGFloat(shadowOpacity))!, c2 = apart || each < 1 ? c.copy(alpha: c.alpha * (apart ? (whole ? 1 : handed) * CGFloat(opacity) : each))! : c
            if let shadowPath { list.shadow(.path(shadowPath), shadowOffset, sigma: shadowRadius, c2) }
            else if let b = backgroundColor, b.alpha == 1, mask == nil { list.shadow(outline, shadowOffset, sigma: shadowRadius, c2) }
            // The shadow of what is really drawn.
            else { list.layer(filters: [.shadow(shadowOffset, shadowRadius, c)]); ends += 1 }
            if apart { list.layer(opacity: (whole ? 1 : handed) * CGFloat(opacity)); ends += 1 }
        }
        let smooth = isSmooth
        // Round corners that lie at a fraction of a px: or are turned: only px whose middle is in the bounds are touched, each as much as the edge covers of it.
        let cut = smooth && liesBetween(scale), holds = (backgroundColor?.alpha ?? 0) > 0 || borderWidth > 0
        if cut, holds { list.save(); list.clip(.rect(bounds), smooth: false) }
        if let b = backgroundColor, b.alpha > 0 { list.fill(outline, .color(b), opacity: each, smooth: smooth) }
        if cut, holds { list.restore() }
        if masksToBounds { list.save(); if cut { list.clip(.rect(bounds), smooth: false) }; list.clip(outline, smooth: smooth) }
        func inside(_ l: DisplayList) {
            if each < 1 { l.layer(opacity: each) }
            l.kept(fine: contentsScale) { paint(into: l, scale: scale) }
            if each < 1 { l.restore() }
        }
        if let around { around(self, list) { inside($0); writeLayers(into: $0, scale: scale, under: nil) } } else {
            inside(list)
            writeLayers(into: list, scale: scale, under: nil)
        }
        if paintsOver { MainActor.assumeIsolated { delegate?.paintOver(self, into: list, scale: scale) } }
        if masksToBounds { list.restore() }
        if borderWidth > 0, let c = borderColor, c.alpha > 0 {
            // A border is smooth also where the edge it lies along shows its steps.
            if !smooth || cut { list.save(); list.clip(.rect(bounds), smooth: false) }
            list.stroke(outline(bounds, inset: borderWidth / 2), .color(c), ListLine(borderWidth), opacity: each)
            if !smooth || cut { list.restore() }
        }
        if let mask { list.layer(blend: .destinationIn); mask.write(into: list, scale: scale); list.restore() }
        for _ in 0..<ends { list.restore() }
    }
    /// A matrix that turns what is in it around its anchor point.
    func around(_ t: CATransform3D) -> CATransform3D {
        if t == CATransform3DIdentity { return t }
        let x = bounds.minX + anchorPoint.x * bounds.width, y = bounds.minY + anchorPoint.y * bounds.height
        return CATransform3DMakeTranslation(-x, -y, 0).then(t).then(CATransform3DMakeTranslation(x, y, 0))
    }
    /// How its picture is taken when it gets smaller, and when it gets larger.
    @_spi(Modules) public final var sampling: (smaller: ListSampling, larger: ListSampling) { (minificationFilter == .nearest ? .nearest : minificationFilter == .trilinear ? .halves(CGFloat(minificationFilterBias)) : .linear, magnificationFilter == .nearest ? .nearest : .linear) }
    /// The picture that a layer has, as its gravity says.
    func paintContents(into list: DisplayList) {
        guard let contents else { return }
        if let f = contents as? Fade {
            // Both at once, each as much as it is there.
            list.layer()
            for (image, k) in [(f.from, 1 - f.at), (f.to, f.at)] { list.layer(opacity: k, blend: .plusLighter); Self.quietly { self.contents = image }; paintContents(into: list); list.restore() }
            Self.quietly { self.contents = f }
            return list.restore()
        }
        guard let image = contents as? CGImage else { unready("a layer's contents of the kind \(type(of: contents))") }
        // Where y goes up, so do a part of the picture and what is stretched of it, though not the picture.
        func own(_ r: CGRect) -> CGRect { contentsAreFlipped() ? r : CGRect(x: r.minX, y: 1 - r.maxY, width: r.width, height: r.height) }
        let w = CGFloat(image.width), h = CGFloat(image.height), part = own(contentsRect), from = CGRect(x: part.minX * w, y: part.minY * h, width: part.width * w, height: part.height * h)
        let size = CGSize(width: from.width / contentsScale, height: from.height / contentsScale), to = placed(size)
        let (way, larger) = sampling
        guard contentsCenter != CGRect(x: 0, y: 0, width: 1, height: 1) else { return list.image(image, from: from, to: to, by: way, larger: larger, smooth: isSmooth, beyond: holds(to)) }
        // Its edges keep their size, and what is between them stretches.
        let c = own(contentsCenter), left = c.minX * size.width, right = (1 - c.maxX) * size.width, top = c.minY * size.height, bottom = (1 - c.maxY) * size.height
        let xs = [to.minX, to.minX + left, to.maxX - right, to.maxX], ys = [to.minY, to.minY + top, to.maxY - bottom, to.maxY]
        let us = [from.minX, from.minX + c.minX * from.width, from.minX + c.maxX * from.width, from.maxX], vs = [from.minY, from.minY + c.minY * from.height, from.minY + c.maxY * from.height, from.maxY]
        for i in 0..<3 { for k in 0..<3 where us[i + 1] > us[i] && vs[k + 1] > vs[k] { let r = CGRect(x: xs[i], y: ys[k], width: xs[i + 1] - xs[i], height: ys[k + 1] - ys[k]); list.image(image, from: DisplayList.stretched(CGRect(x: us[i], y: vs[k], width: us[i + 1] - us[i], height: vs[k + 1] - vs[k]), of: from, to: CGSize(width: r.width * contentsScale, height: r.height * contentsScale)), to: r, by: way, larger: larger) } }
    }
    /// Where a picture of a size goes. Its gravity is meant as if y went up: where that isn't turned over, the top is below.
    func placed(_ s: CGSize) -> CGRect {
        let r = CALayer.place(s, in: bounds, contentsGravity)
        return contentsAreFlipped() ? CGRect(x: r.minX, y: bounds.minY + bounds.maxY - r.maxY, width: r.width, height: r.height) : r
    }
    /// Where something of a size goes in a room, by what one sees.
    public static func place(_ s: CGSize, in r: CGRect, _ g: CALayerContentsGravity) -> CGRect {
        func at(_ x: CGFloat, _ y: CGFloat, _ s: CGSize) -> CGRect { CGRect(x: r.minX + (r.width - s.width) * x, y: r.minY + (r.height - s.height) * y, width: s.width, height: s.height) }
        switch g {
        case .resizeAspect, .resizeAspectFill:
            guard s.width > 0, s.height > 0 else { return r }
            let k = g == .resizeAspect ? min(r.width / s.width, r.height / s.height) : max(r.width / s.width, r.height / s.height)
            return at(0.5, 0.5, CGSize(width: s.width * k, height: s.height * k))
        case .center: return at(0.5, 0.5, s)
        case .top: return at(0.5, 0, s)
        case .bottom: return at(0.5, 1, s)
        case .left: return at(0, 0.5, s)
        case .right: return at(1, 0.5, s)
        case .topLeft: return at(0, 0, s)
        case .topRight: return at(1, 0, s)
        case .bottomLeft: return at(0, 1, s)
        case .bottomRight: return at(1, 1, s)
        default: return r
        }
    }
}

extension CALayer {
    /// How it is mixed with what is below, by the name of the filter that an app gave for it.
    private var mixing: CGBlendMode {
        guard let f = compositingFilter else { return .normal }
        switch f as? String {
        case "normalBlendMode": return .normal
        case "multiplyBlendMode": return .multiply
        case "screenBlendMode": return .screen
        case "overlayBlendMode": return .overlay
        case "darkenBlendMode": return .darken
        case "lightenBlendMode": return .lighten
        case "colorDodgeBlendMode": return .colorDodge
        case "colorBurnBlendMode": return .colorBurn
        case "softLightBlendMode": return .softLight
        case "hardLightBlendMode": return .hardLight
        case "differenceBlendMode": return .difference
        case "exclusionBlendMode": return .exclusion
        case "hueBlendMode": return .hue
        case "saturationBlendMode": return .saturation
        case "colorBlendMode": return .color
        case "luminosityBlendMode": return .luminosity
        case "plusL", "linearDodgeBlendMode": return .plusLighter
        case "plusD": return .plusDarker
        case "clear": return .clear
        case "copy": return .copy
        case "sourceIn": return .sourceIn
        case "sourceOut": return .sourceOut
        case "sourceAtop": return .sourceAtop
        case "destOver": return .destinationOver
        case "destIn": return .destinationIn
        case "destOut": return .destinationOut
        case "destAtop": return .destinationAtop
        case "xor": return .xor
        default: unready("the compositing filter of a layer, \(f)")
        }
    }
}
extension CAShapeLayer {
    func paintShape(into list: DisplayList) {
        guard let path, !path.isEmpty else { return }
        if let c = fillColor, c.alpha > 0 { list.fill(.path(path), .color(c), rule: fillRule == .evenOdd ? .evenOdd : .winding) }
        if let c = strokeColor, c.alpha > 0, lineWidth > 0, strokeEnd > strokeStart {
            let part = strokeStart <= 0 && strokeEnd >= 1 ? path : path.part(from: strokeStart, to: strokeEnd)
            list.stroke(.path(part), .color(c), ListLine(lineWidth, cap: lineCap == .round ? .round : lineCap == .square ? .square : .butt, join: lineJoin == .round ? .round : lineJoin == .bevel ? .bevel : .miter, miter: miterLimit, dash: (lineDashPattern ?? []).map { CGFloat($0.doubleValue) }, phase: lineDashPhase))
        }
    }
}
extension CAGradientLayer {
    /// Where each of so many colours lies
    private func places(_ n: Int) -> [CGFloat] { (0..<n).map { i in locations.map { i < $0.count ? CGFloat($0[i].doubleValue) : 1 } ?? CGFloat(i) / CGFloat(n - 1) } }
    /// A place has what lies between the first colour beyond it and the one that is said before that.
    private func colour(_ all: [CGColor], _ at: [CGFloat], _ t: CGFloat, before next: Int? = nil) -> CGColor {
        guard let i = next ?? at.firstIndex(where: { t < $0 }) else { return all[all.count - 1] }
        guard i > 0, at[i] > at[i - 1] else { return all[i] }
        let a = all[i - 1].rgba, b = all[i].rgba, p = min(1, max(0, (t - at[i - 1]) / (at[i] - at[i - 1])))
        func mix(_ v: CGFloat, _ w: CGFloat) -> CGFloat { v + (w - v) * p }
        return p == 0 ? all[i - 1] : p == 1 ? all[i] : CGColor(red: mix(a.red, b.red), green: mix(a.green, b.green), blue: mix(a.blue, b.blue), alpha: mix(a.alpha, b.alpha))
    }
    /// The colours from 0 to 1: what goes back is left out, and what begins or ends outside is cut there. `soft`: as far as one px reaches, over which a
    /// step from one to another fades.
    private func stops(_ all: [CGColor], _ at: [CGFloat], soft: CGFloat, context: Bool) -> [Ink.Stop] {
        var out: [(color: CGColor, at: CGFloat)] = at[0] < 0 ? [] : [(all[0], min(1, at[0]))], far = at[0], last = at[0] < 0 ? -1 : 0
        for i in all.indices.dropFirst() where at[i] > far {
            let from = max(0, far), to = min(1, at[i])
            if from < to {
                if last != i - 1 { out.append((colour(all, at, from, before: i), from)) }
                out.append((colour(all, at, to, before: i), to))
                last = i
            }
            far = at[i]
        }
        if out.isEmpty || far < 1 && last != all.count - 1 { out.append((all[all.count - 1], max(0, far))) }
        for i in out.indices.dropFirst() where soft > 0 && out[i].at == out[i - 1].at && out[i].at > 0 && out[i].at < 1 {
            let t = out[i].at
            out[i - 1].at = max(i > 1 ? out[i - 2].at : 0, t - soft / 2)
            out[i].at = min(i + 1 < out.count ? out[i + 1].at : 1, t + soft / 2)
        }
        return context ? Self.inContext(out) : CGGradient(layer: out).stops
    }
    /// A context mixes them as any gradient of which no space is said: in that of the screens of long ago, with what it can't hold cut off.
    /// Numbers of no screen in particular are mixed as they are, and each px goes through that space by itself.
    private static func inContext(_ all: [(color: CGColor, at: CGFloat)]) -> [Ink.Stop] {
        var all = all
        if all.allSatisfy({ $0.color.colorSpace?.name as String? == "kCGColorSpaceDeviceRGB" }) {
            let given = all
            for (a, b) in zip(given, given.dropFirst()) where b.at > a.at && a.color != b.color {
                let x = a.color.components ?? [], y = b.color.components ?? []
                for k in 1..<16 { let t = CGFloat(k) / 16; if let c = CGColor(colorSpace: a.color.colorSpace!, components: zip(x, y).map { $0 + ($1 - $0) * t }) { all.append((c, a.at + (b.at - a.at) * t)) } }
            }
            all = all.enumerated().sorted { ($0.element.at, $0.offset) < ($1.element.at, $1.offset) }.map(\.element)
        }
        return CGGradient(colorsSpace: nil, colors: all.map(\.color) as CFArray, locations: all.map(\.at))?.stops ?? []
    }
    func paintGradient(into list: DisplayList, _ scale: CGFloat) {
        let all = (colors ?? []).map { $0 as! CGColor }
        // One colour alone is none.
        guard all.count > 1, !bounds.isEmpty else { return }
        // It is made in a square of 1 by 1 and drawn out with it: from corner to corner, the other two corners have the same colour.
        let a = startPoint, b = endPoint, room = CGAffineTransform(a: bounds.width, b: 0, c: 0, d: bounds.height, tx: bounds.minX, ty: bounds.minY)
        let x = b.x - a.x, y = b.y - a.y, far = x * x + y * y, at = places(all.count)
        let stops = stops(all, at, soft: type == .axial && far > 0 && !list.isOfContext ? 1.06 * (abs(x) / bounds.width + abs(y) / bounds.height) / far / scale : 0, context: list.isOfContext)
        switch type {
        case .radial:
            // An ellipse, whose half width and height the end point says.
            let rx = abs(b.x - a.x), ry = abs(b.y - a.y)
            guard rx > 0, ry > 0 else { return list.fill(outline, .color(all[0]), smooth: isSmooth) }
            list.fill(outline, .radial(stops, .zero, 0, .zero, 1, CGAffineTransform(a: rx, b: 0, c: 0, d: ry, tx: a.x, ty: a.y).concatenating(room)), smooth: isSmooth)
        // Two points that are one lead nowhere: a quarter of the way round, and along a line what lies before it has the last colour.
        case .conic where far == 0: list.fill(outline, .color(colour(all, at, 0.25)), smooth: isSmooth)
        case .conic: list.fill(outline, .angular(stops, a, atan2(b.y - a.y, b.x - a.x), room), smooth: isSmooth)
        default:
            let near: CGFloat = far == 0 ? 1e-4 : 0
            list.fill(outline, .linear(stops, CGPoint(x: a.x + near, y: a.y + near), CGPoint(x: b.x - near, y: b.y - near), room), smooth: isSmooth)
        }
    }
}
