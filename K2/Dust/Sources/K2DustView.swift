#if canImport(UIKit)
import Foundation
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// Watches where the finger is without ever taking a touch from the app.
private final class K2FingerRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {
    private(set) var finger: CGPoint?

    init() {
        super.init(target: nil, action: nil)
        self.cancelsTouchesInView = false
        self.delaysTouchesBegan = false
        self.delaysTouchesEnded = false
        self.delegate = self
    }

    static func on(_ window: UIWindow) -> K2FingerRecognizer {
        for recognizer in window.gestureRecognizers ?? [] {
            if let recognizer = recognizer as? K2FingerRecognizer {
                return recognizer
            }
        }
        let recognizer = K2FingerRecognizer()
        window.addGestureRecognizer(recognizer)
        return recognizer
    }

    private func follow(_ touches: Set<UITouch>) {
        self.finger = touches.first?.location(in: nil)
    }

    private func finish(_ event: UIEvent) {
        let isHeld = event.allTouches?.contains { $0.phase != .ended && $0.phase != .cancelled } ?? false
        if !isHeld {
            self.finger = nil
            self.state = .failed
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        self.follow(touches)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        self.follow(touches)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        self.finish(event)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        self.finish(event)
    }

    override func reset() {
        self.finger = nil
    }

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool {
        return false
    }

    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool {
        return false
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        return true
    }
}

/// A display link holds its target, so it gets this instead of the view.
@MainActor
private final class K2DustTicker: NSObject {
    weak var view: K2DustView?

    @objc func tick(_ link: CADisplayLink) {
        if let view = self.view {
            view.tick(link)
        } else {
            link.invalidate()
        }
    }
}

/// The moving K2 background. It takes no touches and stands still whenever moving would cost too much.
public final class K2DustView: UIView {
    private let overContent: Bool
    private let dust = K2Dust()
    private var lines: [K2DustLine] = []
    private var lineLayers: [CALayer] = []
    private var moteLayers: [CALayer] = []
    private let linesLayer = CALayer()
    private let motesLayer = CALayer()
    private var link: CADisplayLink?
    private var lastTick: CFTimeInterval?
    private weak var fingerRecognizer: K2FingerRecognizer?

    private static let moteColor = UIColor(red: 0.913, green: 0.351, blue: 0.382, alpha: 1.0)
    private static let lineColor = UIColor(red: 0.898, green: 0.035, blue: 0.078, alpha: 1.0)
    private static let lineWidth: CGFloat = 0.7

    /// - overContent: it lies over solid rows instead of behind the content, so it is drawn fainter.
    public init(overContent: Bool) {
        self.overContent = overContent
        super.init(frame: .zero)

        self.isUserInteractionEnabled = false
        self.isAccessibilityElement = false
        self.accessibilityElementsHidden = true
        self.clipsToBounds = true
        self.layer.addSublayer(self.linesLayer)
        self.layer.addSublayer(self.motesLayer)

        let names: [Notification.Name] = [
            K2DustSettings.changed, UIApplication.didBecomeActiveNotification, UIApplication.willResignActiveNotification,
            UIAccessibility.reduceMotionStatusDidChangeNotification, .NSProcessInfoPowerStateDidChange, ProcessInfo.thermalStateDidChangeNotification
        ]
        for name in names {
            NotificationCenter.default.addObserver(self, selector: #selector(self.stateChanged), name: name, object: nil)
        }
    }

    required init?(coder: NSCoder) {
        preconditionFailure()
    }

    deinit {
        self.link?.invalidate()
    }

    override public func didMoveToWindow() {
        super.didMoveToWindow()

        if let window = self.window {
            self.fingerRecognizer = K2FingerRecognizer.on(window)
        }
        self.updateState()
    }

    override public func layoutSubviews() {
        super.layoutSubviews()

        self.dust.resize(width: Float(self.bounds.width), height: Float(self.bounds.height))
        self.draw(finger: nil)
    }

    /// The power and heat ones come on other threads.
    @objc private func stateChanged() {
        DispatchQueue.main.async { [weak self] in
            self?.updateState()
        }
    }

    private func updateState() {
        let settings = K2DustSettings.shared
        self.isHidden = !settings.isOn
        self.alpha = CGFloat(min(1.0, settings.opacity(overContent: self.overContent)))

        let framesPerSecond = self.framesPerSecond(isStirred: false)
        if framesPerSecond == 0 {
            self.link?.invalidate()
            self.link = nil
            self.lastTick = nil
        } else if self.link == nil {
            let ticker = K2DustTicker()
            ticker.view = self
            let link = CADisplayLink(target: ticker, selector: #selector(K2DustTicker.tick(_:)))
            link.preferredFramesPerSecond = framesPerSecond
            link.add(to: .main, forMode: .common)
            self.link = link
        }
    }

    private func framesPerSecond(isStirred: Bool) -> Int {
        let process = ProcessInfo.processInfo
        return K2DustState(
            isOn: K2DustSettings.shared.isOn && K2DustSettings.shared.strength > 0,
            isVisible: self.window != nil,
            isActive: UIApplication.shared.applicationState == .active,
            lowPower: process.isLowPowerModeEnabled,
            reduceMotion: UIAccessibility.isReduceMotionEnabled,
            isHot: process.thermalState == .serious || process.thermalState == .critical,
            isStirred: isStirred
        ).framesPerSecond
    }

    private var isCovered: Bool {
        guard let window = self.window else {
            return true
        }
        var view: UIView? = self
        while let current = view {
            if current.isHidden || current.alpha < 0.01 {
                return true
            }
            view = current.superview
        }
        return !window.bounds.intersects(self.convert(self.bounds, to: nil))
    }

    fileprivate func tick(_ link: CADisplayLink) {
        let passed = link.timestamp - (self.lastTick ?? link.timestamp)
        self.lastTick = link.timestamp
        if self.isCovered {
            return
        }
        let finger = self.fingerRecognizer?.finger.flatMap { point -> K2DustPoint? in
            let point = self.convert(point, from: nil)
            return self.bounds.contains(point) ? K2DustPoint(x: Float(point.x), y: Float(point.y)) : nil
        }
        self.dust.step(Float(passed), finger: finger)
        self.draw(finger: finger)

        let framesPerSecond = max(1, self.framesPerSecond(isStirred: finger != nil || self.dust.isStirred))
        if link.preferredFramesPerSecond != framesPerSecond {
            link.preferredFramesPerSecond = framesPerSecond
        }
    }

    private func draw(finger: K2DustPoint?) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let motes = self.dust.motes
        while self.moteLayers.count < motes.count {
            let layer = CALayer()
            layer.backgroundColor = K2DustView.moteColor.cgColor
            self.motesLayer.addSublayer(layer)
            self.moteLayers.append(layer)
        }
        for (i, layer) in self.moteLayers.enumerated() {
            layer.isHidden = i >= motes.count
            if i < motes.count {
                let mote = motes[i]
                let radius = CGFloat(mote.radius)
                if layer.cornerRadius != radius {
                    layer.bounds = CGRect(x: 0.0, y: 0.0, width: radius * 2.0, height: radius * 2.0)
                    layer.cornerRadius = radius
                }
                layer.position = CGPoint(x: CGFloat(mote.x), y: CGFloat(mote.y))
                layer.opacity = self.dust.twinkle(mote)
            }
        }

        self.dust.lines(to: &self.lines, finger: finger)
        while self.lineLayers.count < self.lines.count {
            let layer = CALayer()
            layer.backgroundColor = K2DustView.lineColor.cgColor
            layer.allowsEdgeAntialiasing = true
            self.linesLayer.addSublayer(layer)
            self.lineLayers.append(layer)
        }
        for (i, layer) in self.lineLayers.enumerated() {
            layer.isHidden = i >= self.lines.count
            if i < self.lines.count {
                let line = self.lines[i]
                let dx = CGFloat(line.x2 - line.x1)
                let dy = CGFloat(line.y2 - line.y1)
                layer.bounds = CGRect(x: 0.0, y: 0.0, width: sqrt(dx * dx + dy * dy), height: K2DustView.lineWidth)
                layer.position = CGPoint(x: CGFloat(line.x1) + dx / 2.0, y: CGFloat(line.y1) + dy / 2.0)
                layer.transform = CATransform3DMakeRotation(atan2(dy, dx), 0.0, 0.0, 1.0)
                layer.opacity = line.alpha
            }
        }

        CATransaction.commit()
    }
}
#endif
