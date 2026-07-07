//
//  ZDButton.swift
//  Pods
//
//  Created by Zero_D_Saber on 2026/7/7.
//

public class ZDButton: UIButton {
    // MARK: Overridden Properties

    open override class var layerClass: AnyClass {
        CAGradientLayer.self
    }

    // MARK: Properties

    /// The minimum time interval between two successful touches (in seconds). Default is 0.0.
    @IBInspectable public var frequencyTime: TimeInterval = 0.0

    /// The inset to expand (or shrink) the touch area relative to the button's bounds.
    ///
    /// Use negative values to enlarge the tappable region, and positive values to shrink it.
    ///
    /// - Note: When the touch lands inside the expanded area but outside the original bounds,
    ///         subviews positioned beyond `bounds` (with `clipsToBounds = false`) will not be hit-tested.
    ///
    /// - Usage example:
    /// ```swift
    /// let button = ZDButton()
    /// // Enlarge the hit area by 15 points on each side
    /// button.extendTouchInset = UIEdgeInsets(top: -15, left: -15, bottom: -15, right: -15)
    /// ```
    @objc public var extendTouchInset: UIEdgeInsets = .zero

    @objc public
    var colors: [UIColor]? {
        didSet {
            guard let layer = layer as? CAGradientLayer else { return }
            layer.colors = colors?.map(\.cgColor)
        }
    }

    @objc public
    var startPoint: CGPoint = CGPoint(x: 0.5, y: 0.0) {
        didSet {
            guard let layer = layer as? CAGradientLayer else { return }
            layer.startPoint = startPoint
        }
    }

    @objc public
    var endPoint: CGPoint = CGPoint(x: 0.5, y: 1.0) {
        didSet {
            guard let layer = layer as? CAGradientLayer else { return }
            layer.endPoint = endPoint
        }
    }

    @objc public
    var locations: [NSNumber]? {
        didSet {
            guard let layer = layer as? CAGradientLayer else { return }
            layer.locations = locations
        }
    }

    /// The timestamp of the last successful touch event.
    private var touchLastTime: CFAbsoluteTime = 0.0

    // MARK: Overridden Functions

    /// Intercepts touch tracking to prevent rapid consecutive taps.
    override open func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        guard frequencyTime > 0 else {
            return super.beginTracking(touch, with: event)
        }

        let currentTime = CFAbsoluteTimeGetCurrent()

        // 1. Check the time difference from the last successful tap
        guard currentTime - touchLastTime >= frequencyTime else {
            // Too soon — treat as a rapid tap and interrupt the tracking chain
            return false
        }

        // 2. Check whether the superclass allows tracking (e.g., the button is hidden or disabled)
        let shouldTrack = super.beginTracking(touch, with: event)

        // 3. If the system allows tracking, this is a legitimate tap; update the timestamp immediately
        if shouldTrack {
            touchLastTime = currentTime
        }

        return shouldTrack
    }

    /// Expands the hit test area beyond the button's bounds.
    override open func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if extendTouchInset != .zero, !isHidden, alpha > 0.01 {
            let extendedBounds = bounds.inset(by: extendTouchInset)
            if extendedBounds.contains(point) {
                // Check whether a subview should receive the touch first
                if let subview = super.hitTest(point, with: event), subview != self {
                    return subview
                }
                return self
            }
        }
        return super.hitTest(point, with: event)
    }
}
