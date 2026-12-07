//
//  UIView + Custom.swift
//  Leila
//
//  Created by Soumya Jain on 07/06/18.
//  Copyright © 2018 Soumya Jain. All rights reserved.
//

import UIKit
//import Kingfisher


@objc public enum KDCircularProgressGlowMode: Int {
    case forward, reverse, constant, noGlow
}

@IBDesignable
@objcMembers
public class KDCircularProgress: UIView, @preconcurrency CAAnimationDelegate {
    private var progressLayer: KDCircularProgressViewLayer {
        get {
            return layer as! KDCircularProgressViewLayer
        }
    }
    
    private var radius: CGFloat = 0.0 {
        didSet {
            progressLayer.radius = radius
        }
    }
    
    public var progress: Double {
        get { return angle.mod(between: 0.0, and: 360.0, byIncrementing: 360.0) / 360.0 }
        set { angle = newValue.clamp(lowerBound: 0.0, upperBound: 1.0) * 360.0 }
    }
    
    @IBInspectable public var angle: Double = 0.0 {
        didSet {
            pauseIfAnimating()
            progressLayer.angle = angle
        }
    }
    
    @IBInspectable public var startAngle: Double = 0.0 {
        didSet {
            startAngle = startAngle.mod(between: 0.0, and: 360.0, byIncrementing: 360.0)
            progressLayer.startAngle = startAngle
            progressLayer.setNeedsDisplay()
        }
    }
    
    @IBInspectable public var clockwise: Bool = true {
        didSet {
            progressLayer.clockwise = clockwise
            progressLayer.setNeedsDisplay()
        }
    }
    
    @IBInspectable public var roundedCorners: Bool = true {
        didSet {
            progressLayer.roundedCorners = roundedCorners
        }
    }
    
    @IBInspectable public var lerpColorMode: Bool = false {
        didSet {
            progressLayer.lerpColorMode = lerpColorMode
        }
    }
    
    @IBInspectable public var gradientRotateSpeed: CGFloat = 0.0 {
        didSet {
            progressLayer.gradientRotateSpeed = gradientRotateSpeed
        }
    }
    
    @IBInspectable public var glowAmount: CGFloat = 1.0 {
        didSet {
            glowAmount = glowAmount.clamp(lowerBound: 0.0, upperBound: 1.0)
            progressLayer.glowAmount = glowAmount
        }
    }
    
    public var glowMode: KDCircularProgressGlowMode = .forward {
        didSet {
            progressLayer.glowMode = glowMode
        }
    }
    
    @IBInspectable public var progressThickness: CGFloat = 0.4 {
        didSet {
            progressThickness = progressThickness.clamp(lowerBound: 0.0, upperBound: 1.0)
            progressLayer.progressThickness = progressThickness / 2.0
        }
    }
    
    @IBInspectable public var trackThickness: CGFloat = 0.5 {//Between 0 and 1
        didSet {
            trackThickness = trackThickness.clamp(lowerBound: 0.0, upperBound: 1.0)
            progressLayer.trackThickness = trackThickness / 2.0
        }
    }
    
    @IBInspectable public var trackColor: UIColor = .black {
        didSet {
            progressLayer.trackColor = trackColor
            progressLayer.setNeedsDisplay()
        }
    }
    
    @IBInspectable public var progressInsideFillColor: UIColor? = nil {
        didSet {
            progressLayer.progressInsideFillColor = progressInsideFillColor ?? .clear
        }
    }
    
    public var progressColors: [UIColor] {
        get { return progressLayer.colorsArray }
        set { set(colors: newValue) }
    }
    
    //These are used only from the Interface-Builder. Changing these from code will have no effect.
    //Also IB colors are limited to 3, whereas programatically we can have an arbitrary number of them.
    @objc @IBInspectable private var IBColor1: UIColor?
    @objc @IBInspectable private var IBColor2: UIColor?
    @objc @IBInspectable private var IBColor3: UIColor?
    
    private var animationCompletionBlock: ((Bool) -> Void)?
    
    override public init(frame: CGRect) {
        super.init(frame: frame)
        setInitialValues()
        refreshValues()
    }
    
    convenience public init(frame:CGRect, colors: UIColor...) {
        self.init(frame: frame)
        set(colors: colors)
    }
    
    required public init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        translatesAutoresizingMaskIntoConstraints = false
        setInitialValues()
        refreshValues()
    }
    
    public override func awakeFromNib() {
//        checkAndSetIBColors()
        super.awakeFromNib()
        Task { @MainActor in
            checkAndSetIBColors()
        }
    }
    
    override public class var layerClass: AnyClass {
        return KDCircularProgressViewLayer.self
    }
    
    public override func layoutSubviews() {
        super.layoutSubviews()
        radius = (frame.size.width / 2.0) * 0.8
    }
    
    private func setInitialValues() {
        radius = (frame.size.width / 2.0) * 0.8 //We always apply a 20% padding, stopping glows from being clipped
        backgroundColor = .clear
        set(colors: .white, .cyan)
    }
    
    private func refreshValues() {
        progressLayer.angle = angle
        progressLayer.startAngle = startAngle
        progressLayer.clockwise = clockwise
        progressLayer.roundedCorners = roundedCorners
        progressLayer.lerpColorMode = lerpColorMode
        progressLayer.gradientRotateSpeed = gradientRotateSpeed
        progressLayer.glowAmount = glowAmount
        progressLayer.glowMode = glowMode
        progressLayer.progressThickness = progressThickness / 2.0
        progressLayer.trackColor = trackColor
        progressLayer.trackThickness = trackThickness / 2.0
    }
    
    @MainActor
    private func checkAndSetIBColors() {
        let IBColors = [IBColor1, IBColor2, IBColor3].compactMap { $0 }
        if IBColors.isEmpty == false {
            set(colors: IBColors)
        }
    }
    
    public func set(colors: UIColor...) {
        set(colors: colors)
    }
    
    private func set(colors: [UIColor]) {
        progressLayer.colorsArray = colors
        progressLayer.setNeedsDisplay()
    }
    
    public func animate(fromAngle: Double, toAngle: Double, duration: TimeInterval, relativeDuration: Bool = true, completion: ((Bool) -> Void)?) {
        pauseIfAnimating()
        let animationDuration: TimeInterval
        if relativeDuration {
            animationDuration = duration
        } else {
            let traveledAngle = (toAngle - fromAngle).mod(between: 0.0, and: 360.0, byIncrementing: 360.0)
            let scaledDuration = TimeInterval(traveledAngle) * duration / 360.0
            animationDuration = scaledDuration
        }
        
        let animation = CABasicAnimation(keyPath: #keyPath(KDCircularProgressViewLayer.angle))
        animation.fromValue = fromAngle
        animation.toValue = toAngle
        animation.duration = animationDuration
        animation.delegate = self
        animation.isRemovedOnCompletion = false
        angle = toAngle
        animationCompletionBlock = completion
        
        progressLayer.add(animation, forKey: "angle")
    }
    
    public func animate(toAngle: Double, duration: TimeInterval, relativeDuration: Bool = true, completion: ((Bool) -> Void)?) {
        pauseIfAnimating()
        animate(fromAngle: angle, toAngle: toAngle, duration: duration, relativeDuration: relativeDuration, completion: completion)
    }
    
    public func pauseAnimation() {
        guard let presentationLayer = progressLayer.presentation() else { return }
        
        let currentValue = presentationLayer.angle
        progressLayer.removeAllAnimations()
        angle = currentValue
    }
    
    private func pauseIfAnimating() {
        if isAnimating() {
            pauseAnimation()
        }
    }
    
    public func stopAnimation() {
        progressLayer.removeAllAnimations()
        angle = 0
    }
    
    public func isAnimating() -> Bool {
        return progressLayer.animation(forKey: "angle") != nil
    }
    
    public func animationDidStop(_ anim: CAAnimation, finished flag: Bool) {
        animationCompletionBlock?(flag)
        animationCompletionBlock = nil
    }
    
    public override func didMoveToWindow() {
        window.map { progressLayer.contentsScale = $0.screen.scale }
    }
    
    public override func willMove(toSuperview newSuperview: UIView?) {
        if newSuperview == nil {
            pauseIfAnimating()
        }
    }
    
//    public override func prepareForInterfaceBuilder() {
//        setInitialValues()
//        refreshValues()
//        checkAndSetIBColors()
//        progressLayer.setNeedsDisplay()
//    }
    public override func prepareForInterfaceBuilder() {
        super.prepareForInterfaceBuilder()
        
        // Run UI updates on the main actor
        Task { @MainActor in
            setInitialValues()
            refreshValues()
            checkAndSetIBColors()
            progressLayer.setNeedsDisplay()
        }
    }

    
    private class KDCircularProgressViewLayer: CALayer {
        @NSManaged var angle: Double
        var radius: CGFloat = 0.0 {
            didSet { invalidateGradientCache() }
        }
        var startAngle: Double = 0.0
        var clockwise: Bool = true {
            didSet {
                if clockwise != oldValue {
                    invalidateGradientCache()
                }
            }
        }
        var roundedCorners: Bool = true
        var lerpColorMode: Bool = false
        var gradientRotateSpeed: CGFloat = 0.0 {
            didSet { invalidateGradientCache() }
        }
        var glowAmount: CGFloat = 0.0
        var glowMode: KDCircularProgressGlowMode = .forward
        var progressThickness: CGFloat = 0.5
        var trackThickness: CGFloat = 0.5
        var trackColor: UIColor = .black
        var progressInsideFillColor: UIColor = .clear
        var colorsArray: [UIColor] = [] {
            didSet { invalidateGradientCache() }
        }
        private var gradientCache: CGGradient?
        private var locationsCache: [CGFloat]?
        
        private enum GlowConstants {
            private static let sizeToGlowRatio: CGFloat = 0.00015
            static func glowAmount(forAngle angle: Double, glowAmount: CGFloat, glowMode: KDCircularProgressGlowMode, size: CGFloat) -> CGFloat {
                switch glowMode {
                case .forward:
                    return CGFloat(angle) * size * sizeToGlowRatio * glowAmount
                case .reverse:
                    return CGFloat(360.0 - angle) * size * sizeToGlowRatio * glowAmount
                case .constant:
                    return 360.0 * size * sizeToGlowRatio * glowAmount
                default:
                    return 0
                }
            }
        }
        
        override class func needsDisplay(forKey key: String) -> Bool {
            if key == #keyPath(angle) {
                return true
            }
            return super.needsDisplay(forKey: key)
        }
        
        override init(layer: Any) {
            super.init(layer: layer)
            let progressLayer = layer as! KDCircularProgressViewLayer
            radius = progressLayer.radius
            angle = progressLayer.angle
            startAngle = progressLayer.startAngle
            clockwise = progressLayer.clockwise
            roundedCorners = progressLayer.roundedCorners
            lerpColorMode = progressLayer.lerpColorMode
            gradientRotateSpeed = progressLayer.gradientRotateSpeed
            glowAmount = progressLayer.glowAmount
            glowMode = progressLayer.glowMode
            progressThickness = progressLayer.progressThickness
            trackThickness = progressLayer.trackThickness
            trackColor = progressLayer.trackColor
            colorsArray = progressLayer.colorsArray
            progressInsideFillColor = progressLayer.progressInsideFillColor
        }
        
        override init() {
            super.init()
        }
        
        required init?(coder aDecoder: NSCoder) {
            super.init(coder: aDecoder)
        }
        
        override func draw(in ctx: CGContext) {
            UIGraphicsPushContext(ctx)
            
            let size = bounds.size
            let width = size.width
            let height = size.height
            
            let trackLineWidth = radius * trackThickness
            let progressLineWidth = radius * progressThickness
            let arcRadius = max(radius - trackLineWidth / 2.0, radius - progressLineWidth / 2.0)
            ctx.addArc(center: CGPoint(x: width / 2.0, y: height / 2.0),
                       radius: arcRadius,
                       startAngle: 0,
                       endAngle: CGFloat.pi * 2,
                       clockwise: false)
            ctx.setStrokeColor(trackColor.cgColor)
            ctx.setFillColor(progressInsideFillColor.cgColor)
            ctx.setLineWidth(trackLineWidth)
            ctx.setLineCap(CGLineCap.butt)
            ctx.drawPath(using: .fillStroke)
            
            UIGraphicsBeginImageContextWithOptions(size, false, 0.0)
            
            let imageCtx = UIGraphicsGetCurrentContext()
            let canonicalAngle = angle.mod(between: 0.0, and: 360.0, byIncrementing: 360.0)
            let fromAngle = -startAngle.radians
            let toAngle: Double
            if clockwise {
                toAngle = (-canonicalAngle - startAngle).radians
            } else {
                toAngle = (canonicalAngle - startAngle).radians
            }
            
            imageCtx?.addArc(center: CGPoint(x: width / 2.0, y: height / 2.0),
                             radius: arcRadius,
                             startAngle: CGFloat(fromAngle),
                             endAngle: CGFloat(toAngle),
                             clockwise: clockwise)
            
            let glowValue = GlowConstants.glowAmount(forAngle: canonicalAngle, glowAmount: glowAmount, glowMode: glowMode, size: width)
            if glowValue > 0 {
                imageCtx?.setShadow(offset: .zero, blur: glowValue, color: UIColor.black.cgColor)
            }
            
            let linecap: CGLineCap = roundedCorners ? .round : .butt
            imageCtx?.setLineCap(linecap)
            imageCtx?.setLineWidth(progressLineWidth)
            imageCtx?.drawPath(using: .stroke)
            
            guard let drawMask = UIGraphicsGetCurrentContext()?.makeImage() else {
                UIGraphicsEndImageContext()
                return
            }
            UIGraphicsEndImageContext()

            ctx.saveGState()
            ctx.clip(to: bounds, mask: drawMask)
            
            if colorsArray.isEmpty {
                fillRect(withContext: ctx, color: .white)
            } else if colorsArray.count == 1 {
                fillRect(withContext: ctx, color: colorsArray[0])
            } else if lerpColorMode {
                lerp(withContext: ctx, colorsArray: colorsArray)
            } else {
                drawGradient(withContext: ctx, colorsArray: colorsArray)
            }

            ctx.restoreGState()
            UIGraphicsPopContext()
        }
        
        private func lerp(withContext context: CGContext, colorsArray: [UIColor]) {
            let canonicalAngle = angle.mod(between: 0.0, and: 360.0, byIncrementing: 360.0)
            let percentage = canonicalAngle / 360.0
            let steps = colorsArray.count - 1
            let step = 1.0 / Double(steps)
            
            for i in 1...steps {
                let di = Double(i)
                if percentage <= di * step || i == steps {
                    let colorT = percentage.inverseLerp(min: (di - 1) * step, max: di * step)
                    let color = colorT.colorLerp(minColor: colorsArray[i - 1], maxColor: colorsArray[i])
                    fillRect(withContext: context, color: color)
                    break
                }
            }
        }
        
        private func fillRect(withContext context: CGContext, color: UIColor) {
            context.setFillColor(color.cgColor)
            context.fill(bounds)
        }
        
        private func drawGradient(withContext context: CGContext, colorsArray: [UIColor]) {
            let baseSpace = CGColorSpaceCreateDeviceRGB()
            let locations = locationsCache ?? gradientLocationsFor(colorCount: colorsArray.count, gradientWidth: bounds.size.width)
            let gradient: CGGradient
            
            if let cachedGradient = gradientCache {
                gradient = cachedGradient
            } else {
                guard let newGradient = CGGradient(colorSpace: baseSpace, colorComponents: colorsArray.rgbNormalized.componentsJoined,
                                                   locations: locations, count: colorsArray.count) else { return }
                
                gradientCache = newGradient
                gradient = newGradient
            }
            
            let halfX = bounds.size.width / 2.0
            let floatPi = CGFloat.pi
            let rotateSpeed = clockwise == true ? gradientRotateSpeed : gradientRotateSpeed * -1.0
            let angleInRadians = (rotateSpeed * CGFloat(angle) - 90.0).radians
            let oppositeAngle = angleInRadians > floatPi ? angleInRadians - floatPi : angleInRadians + floatPi
            
            let startPoint = CGPoint(x: (cos(angleInRadians) * halfX) + halfX, y: (sin(angleInRadians) * halfX) + halfX)
            let endPoint = CGPoint(x: (cos(oppositeAngle) * halfX) + halfX, y: (sin(oppositeAngle) * halfX) + halfX)
            
            context.drawLinearGradient(gradient, start: startPoint, end: endPoint, options: .drawsBeforeStartLocation)
        }
        
        private func gradientLocationsFor(colorCount: Int, gradientWidth: CGFloat) -> [CGFloat] {
            guard colorCount > 0, gradientWidth > 0 else { return [] }

            let progressLineWidth = radius * progressThickness
            let firstPoint = gradientWidth / 2.0 - (radius - progressLineWidth / 2.0)
            let increment = (gradientWidth - (2.0 * firstPoint)) / CGFloat(colorCount - 1)
            
            let locationsArray = (0..<colorCount).map { firstPoint + (CGFloat($0) * increment) }
            let result = locationsArray.map { $0 / gradientWidth }
            locationsCache = result
            return result
        }
        
        private func invalidateGradientCache() {
            gradientCache = nil
            locationsCache = nil
        }
    }
}

//Some helper extensions below

private extension Array where Element == UIColor {
    // Make sure every color in colors array is in RGB color space
    var rgbNormalized: [UIColor] {
        return map { color in
            guard color.cgColor.numberOfComponents == 2 else {
                return color
            }
            
            let white: CGFloat = color.cgColor.components![0]
            return UIColor(red: white, green: white, blue: white, alpha: 1.0)
        }
    }
    
    var componentsJoined: [CGFloat] {
        return flatMap { $0.cgColor.components ?? [] }
    }
}

private extension Comparable {
    func clamp(lowerBound: Self, upperBound: Self) -> Self {
        return min(max(self, lowerBound), upperBound)
    }
}

private extension FloatingPoint {
    var radians: Self {
        return self * .pi / Self(180)
    }
    
    func mod(between left: Self, and right: Self, byIncrementing interval: Self) -> Self {
        assert(interval > 0)
        assert(interval <= right - left)
        assert(right > left)
        
        if self >= left, self <= right {
            return self
        } else if self < left {
            return (self + interval).mod(between: left, and: right, byIncrementing: interval)
        } else {
            return (self - interval).mod(between: left, and: right, byIncrementing: interval)
        }
    }
}

private extension BinaryFloatingPoint {
    func inverseLerp(min: Self, max: Self) -> Self {
        return (self - min) / (max - min)
    }
    
    func lerp(min: Self, max: Self) -> Self {
        return (max - min) * self + min
    }
    
    func colorLerp(minColor: UIColor, maxColor: UIColor) -> UIColor {
        let clampedValue = CGFloat(self.clamp(lowerBound: 0.0, upperBound: 1.0))
        let zero = CGFloat(0.0)
        
        
        var (r0, g0, b0, a0) = (zero, zero, zero, zero)
        minColor.getRed(&r0, green: &g0, blue: &b0, alpha: &a0)
        
        var (r1, g1, b1, a1) = (zero, zero, zero, zero)
        maxColor.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        
        return UIColor(red: clampedValue.lerp(min: r0, max: r1),
                       green: clampedValue.lerp(min: g0, max: g1),
                       blue: clampedValue.lerp(min: b0, max: b1),
                       alpha: clampedValue.lerp(min: a0, max: a1))
    }
}
@IBDesignable
extension UIView {
    // for corner radius
    @IBInspectable var isRounded: Bool {
        set  {
            if newValue {
                self.layer.cornerRadius = (self.frame.height/2)
                self.clipsToBounds = true
            }
        } get {
            return self.layer.cornerRadius == 0
        }
    }


    func setHeight(_ h:CGFloat, animateTime:TimeInterval?=nil) {

        if let c = self.constraints.first(where: { $0.firstAttribute == .height && $0.relation == .equal }) {
            c.constant = CGFloat(h)

            if let animateTime = animateTime {
                UIView.animate(withDuration: animateTime, animations:{
                    self.superview?.layoutIfNeeded()
                })
            }  else {
                self.superview?.layoutIfNeeded()
            }
        }
    }


    func addTarget(target: Any?, action: Selector?) {
        let gesture = UITapGestureRecognizer(target: target, action: action)
        self.isUserInteractionEnabled = true
        self.addGestureRecognizer(gesture)
    }

    func makeSlide() {
        let frame = self.bounds
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 0, y: 20))
        path.addLine(to: CGPoint(x: frame.width, y: 0))

        path.close()
        path.fill()
        let mask = CAShapeLayer()
        mask.path = path.cgPath
        self.layer.mask = mask

    }

    func addDashedBorder(_ color:UIColor, size:CGSize) {
        let color = color.cgColor
        let shapeLayer:CAShapeLayer = CAShapeLayer()
        let frameSize = CGRect(x: 0, y: 0, width: size.width, height: size.height)
        shapeLayer.bounds = frameSize
        shapeLayer.position = CGPoint(x: frameSize.width/2, y: frameSize.height/2)
        shapeLayer.fillColor = UIColor.clear.cgColor
        shapeLayer.strokeColor = color
        shapeLayer.lineWidth = 2
        shapeLayer.lineJoin = CAShapeLayerLineJoin.round
        shapeLayer.lineDashPattern = [5,5]
        shapeLayer.path = UIBezierPath(roundedRect: frameSize, cornerRadius: 5).cgPath
        self.layer.addSublayer(shapeLayer)
        self.setNeedsLayout()
    }


    var safeAreaInsetsForAllOS: UIEdgeInsets {
        var insets: UIEdgeInsets
        if #available(iOS 11.0, *) {
            insets = safeAreaInsets
        } else {
            insets = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
        }
        return insets
    }

    func setShadow(upside:Bool = true) {
        setShadowBounds(upside: upside)
        self.layer.shadowColor = UIColor(red: 0, green: 0, blue: 0, alpha: 0.5).cgColor
    }

    func setViewBorder(borderWidth:CGFloat, background: UIColor, borderColor: UIColor) {
        self.borderColor = borderColor
        self.borderWidth = borderWidth
        self.backgroundColor = background
    }


    func setView(borderWidth:CGFloat, background:UIColor, outerColor:UIColor = UIColor.white) {
        self.borderColor = outerColor
        self.borderWidth = borderWidth
        self.backgroundColor = background
        self.addShadow()
    }

    func addShadow(color:UIColor = UIColor.black.withAlphaComponent(0.5), opticity:Float = 1.0) {
        self.layer.masksToBounds = false
        self.layer.shadowRadius = 5
        self.layer.shadowColor = color.cgColor
        self.layer.shadowOffset = CGSize(width: 5.0, height: 5.0)
        self.layer.shadowOpacity = opticity
    }

    func tabbarShadow() {
        self.layer.masksToBounds = false
        self.layer.shadowColor = UIColor.black.cgColor
        self.layer.shadowOpacity = 0.3
        self.layer.shadowOffset = CGSize(width: 0, height: -3)
        self.layer.shadowRadius = 5
    }

    func setShadowBounds(upside:Bool) {
        if upside == true {
            self.layer.shadowOffset = CGSize(width: -6, height: -8)
        } else {
            self.layer.shadowOffset = CGSize(width: 6, height: 8)
        }
        self.layer.shadowOpacity = 0.3
        self.layer.shadowRadius = 6
        self.clipsToBounds = false
    }

    func roundCorners(corners: UIRectCorner, radius: CGFloat, width: CGFloat, height: CGFloat) {
        let path = UIBezierPath(roundedRect: CGRect(x: self.bounds.origin.x, y: self.bounds.origin.y, width: width, height: height), byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        let mask = CAShapeLayer()
        mask.path = path.cgPath
        self.layer.mask = mask
    }

    func applyGradient(colours: [UIColor], locations: [NSNumber]?) -> Void {
        DispatchQueue.main.async {
            let gradient:CAGradientLayer = CAGradientLayer()
            gradient.frame = self.bounds
            gradient.colors = colours.map { $0.cgColor }
            gradient.locations = locations
            gradient.name = "gradientLayer"
            
            self.layer.insertSublayer(gradient, at: 0)
            self.clipsToBounds = true
        }
    }

    func dropShadow(color: UIColor, opacity: Float = 0.5, offSet: CGSize, radius: CGFloat = 1) {
      layer.masksToBounds = false
      layer.shadowColor = color.cgColor
      layer.shadowOpacity = opacity
      layer.shadowOffset = offSet
      layer.shadowRadius = radius
    }


    func removeGradient() {
        guard let layers = self.layer.sublayers else {
            return
        }
        for subLayer in layers {
            if subLayer.name == "gradientLayer" {
                subLayer.removeFromSuperlayer()
            }
        }
    }

    func setBorder(_ color:UIColor, corner radius:CGFloat, _ width:CGFloat) {
        self.borderColor = color
        self.cornerRadius = radius
        self.borderWidth = width
        self.clipsToBounds = true
    }

    func applyGradientOnBorder(colours: [CGColor], locations: [NSNumber]?) {
        self.borderColor = UIColor.clear
        let gradient = CAGradientLayer()
        gradient.frame =  CGRect(origin: CGPoint.zero, size: self.frame.size)
        gradient.colors = colours
        self.layer.cornerRadius = self.frame.height / 2
        gradient.startPoint = CGPoint(x: 0.0, y: 0.0)// CGPointMake(0.0, 0.5)
        gradient.endPoint = CGPoint(x: 0.0, y: 0.5)//CGPointMake(1.0, 0.5)
        gradient.name = "gradientLayer"
        let shape = CAShapeLayer()
        shape.lineWidth = 2
        // shape.path = UIBezierPath(rect: self.bounds).cgPath
        shape.path = UIBezierPath(roundedRect: self.bounds, cornerRadius: (self.frame.height/2)).cgPath
        shape.strokeColor = UIColor.white.cgColor
        shape.fillColor = UIColor.clear.cgColor
        gradient.mask = shape
        self.layer.addSublayer(gradient)
    }

    func applyGradientOnBorderView(colours: [CGColor], locations: [NSNumber]?) {
        self.borderColor = UIColor.clear
        let gradient = CAGradientLayer()
        gradient.frame =  CGRect(origin: CGPoint.zero, size: self.frame.size)
        gradient.colors = colours
        self.layer.cornerRadius = self.frame.height / 2
        gradient.startPoint = CGPoint(x: 0.0, y: 0.0)// CGPointMake(0.0, 0.5)
        gradient.endPoint = CGPoint(x: 0.0, y: 0.5)//CGPointMake(1.0, 0.5)
        gradient.name = "gradientLayer"
        let shape = CAShapeLayer()
        shape.lineWidth = 2
        // shape.path = UIBezierPath(rect: self.bounds).cgPath
        shape.path = UIBezierPath(roundedRect: self.bounds, cornerRadius: (self.frame.height/2)).cgPath
        shape.strokeColor = UIColor.white.cgColor
        shape.fillColor = UIColor.clear.cgColor
        gradient.mask = shape
        self.layer.addSublayer(gradient)
    }

    func applyGradientLeftToRight(colours: [UIColor], locations: [NSNumber]?) -> Void {
        DispatchQueue.main.async {
            let gradient:CAGradientLayer = CAGradientLayer()
            gradient.frame = self.bounds
            gradient.colors = colours.map { $0.cgColor }
            gradient.locations = locations
            gradient.name = "gradientLayer"
            gradient.startPoint = CGPoint(x: 0.0, y: 0.5)// CGPointMake(0.0, 0.5)
            gradient.endPoint = CGPoint(x: 1.5, y: 0.5)//CGPointMake(1.0, 0.5)
            self.layer.insertSublayer(gradient, at: 0)
        }
    }

    func animateSping() {
        self.transform = CGAffineTransform.init(scaleX: 0.01, y: 0.01)
        UIView.animate(withDuration: 0.8, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 1, options: .curveEaseInOut, animations: {
            self.transform = CGAffineTransform.identity
        })
    }

    func dissmissPopup(complitionHandler: @escaping(_ complitionHandler:Bool) -> (Void)) {
        UIView.animate(withDuration: 0.35) {
            self.transform = CGAffineTransform(scaleX: 0.02, y: 0.02)
            complitionHandler(true)
        }
    }

    func setCornerRadius(topLeft:CGFloat, topRight:CGFloat, bottomLeft:CGFloat, bottomRight:CGFloat) {
        self.roundCorners(corners: [.topLeft], radius: topLeft, width: self.frame.width, height: self.frame.height)
        self.roundCorners(corners: [.topRight], radius: topRight, width: self.frame.width, height: self.frame.height)
        self.roundCorners(corners: [.bottomLeft], radius: bottomLeft, width: self.frame.width, height: self.frame.height)
        self.roundCorners(corners: [.bottomRight], radius: bottomRight, width: self.frame.width, height: self.frame.height)
    }

    // for corner radius
    @IBInspectable var cornerRadius: CGFloat
        {
        set (radius) {
            self.layer.cornerRadius = radius
            self.clipsToBounds = radius > 0
        }
        get {
            return self.layer.cornerRadius
        }
    }

    //-----------round bottom corners---
    @IBInspectable var topCornerRadius:CGFloat{
        set(radius){
            self.clipsToBounds = true
            self.layer.cornerRadius = radius
            self.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        }
        get{
            return self.layer.cornerRadius
        }
    }

    //-----------round bottom corners---
    @IBInspectable var bottomCornerRadius:CGFloat{
        set(radius){
            self.clipsToBounds = true
            self.layer.cornerRadius = radius
            self.layer.maskedCorners = [.layerMaxXMaxYCorner, .layerMinXMaxYCorner]
        }
        get{
            return self.layer.cornerRadius
        }
    }
    //-----------round left corners---
    @IBInspectable var leftCornerRadius:CGFloat{
        set(radius){
            self.clipsToBounds = radius > 0
            self.layer.cornerRadius = radius
            self.layer.maskedCorners = [.layerMinXMinYCorner, .layerMinXMaxYCorner]
        }
        get{
            return self.layer.cornerRadius
        }
    }
    //-----------round right corners---
    @IBInspectable var rightCornerRadius:CGFloat{
        set(radius){
            self.clipsToBounds = radius > 0
            self.layer.cornerRadius = radius
            self.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
        }

        get{
            return self.layer.cornerRadius
        }
    }

    // for border width
    @IBInspectable var borderWidth: CGFloat {
        set (borderWidth) {
            self.layer.borderWidth = borderWidth
        } get {
            return self.layer.borderWidth
        }
    }

    // for border Color
    @IBInspectable var borderColor:UIColor? {
        set (color) {
            self.layer.borderColor = color?.cgColor
        } get {
            if let color = self.layer.borderColor  {
                return UIColor(cgColor: color)
            } else {
                return nil
            }
        }
    }




    // shadow Radius
    @IBInspectable var shadowRadius: CGFloat
        {
        set (radius) {
            self.layer.shadowRadius = radius
            guard self.layer.cornerRadius > 0 else {
                return}
            self.layer.masksToBounds = false
        }
        get {
            return self.layer.shadowRadius
        }
    }

    // shadow optacity
    @IBInspectable var shadowOptacity: Float
        {
        set (opticity) {
            self.layer.shadowOpacity = opticity
        }
        get {
            return self.layer.shadowOpacity
        }
    }

    //  for shadow color
    @IBInspectable var shadowColor:UIColor?
        {
        set (color) {
            self.layer.shadowColor = color?.cgColor
        }
        get {
            if let color = self.layer.shadowColor
            {
                return UIColor(cgColor: color)
            } else {
                return nil
            }
        }
    }

    @IBInspectable var shadowOffset: CGSize {
        set (offSet) {
            self.layer.shadowOffset = offSet
        }
        get {
            return self.layer.shadowOffset
        }
    }

    @IBInspectable var rightRadius: CGFloat {
        set (radius) {
            self.roundCorners(corners: [.bottomRight,.topRight], radius: radius, width: self.frame.width, height: self.frame.height)
            self.clipsToBounds = true
        }
        get {
            return self.cornerRadius
        }
    }


    @IBInspectable var topRadius: CGFloat {
        set (radius) {
            self.roundCorners(corners: [.topRight,.topLeft], radius: radius, width: self.frame.width, height: self.frame.height)
            self.clipsToBounds = true
        }
        get {
            return self.cornerRadius
        }
    }

    @IBInspectable var bottomRadius: CGFloat {
        set (radius) {
            self.roundCorners(corners: [.bottomRight,.bottomLeft], radius: radius, width: self.frame.width, height: self.frame.height)
            self.clipsToBounds = true
        }
        get {
            return self.cornerRadius
        }
    }

    @IBInspectable var leftRadius: CGFloat {
        set (radius) {
            self.roundCorners(corners: [.topLeft,.bottomLeft], radius: radius, width: self.frame.width, height: self.frame.height)
            self.clipsToBounds = true
        }
        get {
            return self.cornerRadius
        }
    }

 
    var takeScreenshot: UIImage? {
        // Begin context
        UIGraphicsBeginImageContextWithOptions(self.bounds.size, false, UIScreen.main.scale)

        // Draw view in that context
        drawHierarchy(in: self.bounds, afterScreenUpdates: true)

        // And finally, get image
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return image

//        if let img = image {
//            return img
//        }

    }

    func removeSubviews() {
        self.subviews.forEach { subview in
            subview.removeFromSuperview()
        }
    }

    func getImageView(frame:CGRect) -> UIImageView {
        let imageView = UIImageView(frame: frame)
        imageView.image = self.takeScreenshot
        return imageView
    }


}
extension UITextField{
   @IBInspectable var placeHolderColor: UIColor? {
        get {
            return self.placeHolderColor
        }
        set {
            self.attributedPlaceholder = NSAttributedString(string:self.placeholder != nil ? self.placeholder! : "", attributes:[NSAttributedString.Key.foregroundColor: newValue!])
        }
    }
}

extension UIView {
    


//    class func header(size:CGSize, title:String?, textColor:UIColor = .placeholderColor) -> UIView {
//        let view = UIView(frame: CGRect(x: 0, y: 0, width: size.width, height: size.height))
//        let label = UILabel(frame: CGRect(x: 15, y: 0, width: size.width-30, height: size.height))
//        label.setLabel(title, textColor, .Cinzel_Regular, 16)
//        label.backgroundColor = .white
//        view.backgroundColor = .white
//        view.addSubview(label)
//        return view
//    }

    func addLine(position : LINE_POSITION, color: UIColor, width: Double) {
        let lineView = UIView()
        lineView.backgroundColor = color
        lineView.translatesAutoresizingMaskIntoConstraints = false // This is important!
        self.addSubview(lineView)

        let metrics = ["width" : NSNumber(value: width)]
        let views = ["lineView" : lineView]
        self.addConstraints(NSLayoutConstraint.constraints(withVisualFormat: "H:|[lineView]|", options:NSLayoutConstraint.FormatOptions(rawValue: 0), metrics:metrics, views:views))

        switch position {
        case .top:
            self.addConstraints(NSLayoutConstraint.constraints(withVisualFormat: "V:|[lineView(width)]", options: NSLayoutConstraint.FormatOptions(rawValue: 0), metrics:metrics, views:views))
            break
        case .bottom:
            self.addConstraints(NSLayoutConstraint.constraints(withVisualFormat: "V:[lineView(width)]|", options:NSLayoutConstraint.FormatOptions(rawValue: 0), metrics:metrics, views:views))
            break
//        case .center:
//            self.addConstraints(NSLayoutConstraint.constraints(withVisualFormat: "V:[lineView(width)]|", options:NSLayoutConstraint.FormatOptions(rawValue: 0), metrics:metrics, views:views))
//            break
        }
//        return lineView

    }

    func addCenterLine(color:UIColor) {
        let y = self.frame.height/2
        let view = UIView(frame: CGRect(x: 0, y: y, width: self.frame.width, height: 1))
        view.backgroundColor = color
        self.addSubview(view)
    }



    func addActivityIndigator(isRounded:Bool = false, color: UIColor? = nil, indigatorColor:UIColor? = nil) {
        removeActivityIndigator()

        let indigator = UIActivityIndicatorView(style: .gray)
        if let color = color {
            indigator.backgroundColor = color
        } else {
            indigator.backgroundColor = .white
        }
        if let indigatorColor = indigatorColor {
            indigator.color = indigatorColor
        }
        indigator.restorationIdentifier = "activity"
        indigator.tag = 90909090
        indigator.startAnimating()
        indigator.frame = self.bounds
        if isRounded {
            indigator.cornerRadius = indigator.frame.size.height/2
        }
        self.addSubview(indigator)
    }

    func removeActivityIndigator() {
        self.subviews.forEach { v in
            if let v = v as? UIActivityIndicatorView {
                v.stopAnimating()
                v.removeFromSuperview()
            }
        }
    }

}


enum LINE_POSITION {
    case top
    case bottom
//    case center
}


extension UINib {
    var instantiate: [Any] {
        return self.instantiate(withOwner: nil, options: nil)
    }

    var instantiateView: UIView? {
        return self.instantiate(withOwner: nil, options: nil).first as? UIView
    }

//    class func instantiateView(with name:String) -> UIView? {
//        return UINib(nibName: name).instantiateView
//    }
//



}
//
//extension UIView {
//
//    class func instantiateView<T>( type: T.Type) -> T  {
//        let string = String(describing: type.self)
//        let view = UINib(nibName: string).instantiateView as! T
//        return view
//    }
//
//
//}





extension UIView {

  // OUTPUT 1
  func dropShadow() {

    layer.cornerRadius = 20
    clipsToBounds = true
    borderColor = .blue
    borderWidth = 0.7

    layer.masksToBounds = false
    layer.shadowColor = UIColor.black.cgColor
    layer.shadowOpacity = 0.2
    layer.shadowOffset = CGSize(width: 0, height: 0)
    layer.shadowRadius = 20

//    layer.shadowPath = UIBezierPath(rect: bounds).cgPath
//    layer.shouldRasterize = true
//    layer.rasterizationScale = scale ? UIScreen.main.scale : 1
  }

  // OUTPUT 2
  func dropShadow(color: UIColor, opacity: Float = 0.5, offSet: CGSize, radius: CGFloat = 1, scale: Bool = true) {
    layer.masksToBounds = false
    layer.shadowColor = color.cgColor
    layer.shadowOpacity = opacity
    layer.shadowOffset = offSet
    layer.shadowRadius = radius

    layer.shadowPath = UIBezierPath(rect: self.bounds).cgPath
    layer.shouldRasterize = true
    layer.rasterizationScale = scale ? UIScreen.main.scale : 1
  }
}



class BorderShadowView: UIView {

    private var shadowLayer: CAShapeLayer!

    override func layoutSubviews() {
        super.layoutSubviews()

        if shadowLayer == nil {
            shadowLayer = CAShapeLayer()
            shadowLayer.path = UIBezierPath(roundedRect: bounds, cornerRadius: 20).cgPath
            shadowLayer.fillColor = UIColor.white.cgColor

            shadowLayer.shadowColor = UIColor.darkGray.cgColor
            shadowLayer.shadowPath = shadowLayer.path
            shadowLayer.shadowOffset = CGSize(width: 0.0, height: 0.0)
            shadowLayer.shadowOpacity = 0.4
            shadowLayer.shadowRadius = 20

            layer.insertSublayer(shadowLayer, at: 0)
            //layer.insertSublayer(shadowLayer, below: nil) // also works
        }
    }

}




extension UIResponder {

    func getParentViewController() -> UIViewController? {
        if let vc = self.next as? UIViewController {
            return vc
        } else {
            if self.next != nil {
                return self.next?.getParentViewController()
            } else {
                return nil
            }
        }
    }
}


class ToastView: UIView {
    private let messageLabel: UILabel = {
        let label = UILabel()
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    init(message: String) {
        super.init(frame: CGRect.zero)

        backgroundColor = UIColor.black.withAlphaComponent(0.7)
        layer.cornerRadius = 10

        addSubview(messageLabel)
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            messageLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            messageLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            messageLabel.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            messageLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8)
        ])

        messageLabel.text = message
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
class SingleDigitField: UITextField {
    // create a boolean property to hold the deleteBackward info
    var pressedDelete = false
    // customize the text field as you wish
    override func willMove(toSuperview newSuperview: UIView?) {
        keyboardType = .numberPad
        textAlignment = .center
        backgroundColor = .white
        isSecureTextEntry = false
        isUserInteractionEnabled = false
    }
    // hide cursor
    override func caretRect(for position: UITextPosition) -> CGRect { .zero }
    // hide selection
    override func selectionRects(for range: UITextRange) -> [UITextSelectionRect] { [] }
    // disable copy paste
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool { false }
    // override deleteBackward method, set the property value to true and send an action for editingChanged
    override func deleteBackward() {
        pressedDelete = true
        sendActions(for: .editingChanged)
    }
}

extension UIColor {
    convenience init(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if hexSanitized.hasPrefix("#") { hexSanitized.remove(at: hexSanitized.startIndex) }
        var rgb: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&rgb)
        let r = CGFloat((rgb & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((rgb & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(rgb & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
    
}

//extension UIImageView{
//    func imageLoad(imageUrl:String)   {
//        let url = URL(string: imageUrl)
//        self.kf.indicatorType = .activity
//        self.kf.setImage(
//            with: url,
//            placeholder: UIImage(named: "ic_placeHolder"),
//            options: [
//                .transition(.fade(1)),
//                .cacheOriginalImage
//            ])
//    }
//    func LoadSocial(imageUrl:String)   {
//        let url = URL(string:imageUrl)
//        self.kf.indicatorType = .activity
//        self.kf.setImage(
//            with: url,
//            placeholder: UIImage(named: "ic_placeHolder"),
//            options: [
//                .transition(.fade(1)),
//                .cacheOriginalImage
//            ])
//    }
//    func imageLoadProfile(imageUrl:String)   {
//        let url = URL(string:imageUrl)
//        self.kf.indicatorType = .activity
//        self.kf.setImage(
//            with: url,
//            placeholder: UIImage(named: "userIcon"),
//            options: [
//                .transition(.fade(1)),
//                .cacheOriginalImage
//            ])
//    }
//}
//
