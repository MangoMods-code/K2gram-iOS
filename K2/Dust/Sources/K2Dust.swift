import Foundation

public struct K2DustPoint: Equatable {
    public var x: Float
    public var y: Float

    public init(x: Float, y: Float) {
        self.x = x
        self.y = y
    }
}

public struct K2Mote: Equatable {
    public var x: Float
    public var y: Float
    public var vx: Float
    public var vy: Float
    public var radius: Float
    public var phase: Float
}

public struct K2DustLine {
    public var x1: Float
    public var y1: Float
    public var x2: Float
    public var y2: Float
    public var alpha: Float
}

private let areaPerMote: Float = 7500.0 // Same density as the K2 menu.
private let pushRadius: Float = 120.0
private let pushPower: Float = 1100.0
private let linkRadius: Float = 95.0
private let linkAlpha: Float = 0.22
private let fingerAlpha: Float = 0.5
private let fastSpeed: Float = 20.0 // Slow drift stays under 11.

/// The drifting dots of the K2 menu and the lines between them, as on Windows. It only counts; `K2DustView` draws.
public final class K2Dust {
    public private(set) var motes: [K2Mote] = []
    private let random: () -> Float
    private var width: Float = 0.0
    private var height: Float = 0.0
    private var time: Float = 0.0

    public init(random: @escaping () -> Float = { Float.random(in: 0.0 ..< 1.0) }) {
        self.random = random
    }

    public var isStirred: Bool {
        return self.motes.contains { $0.vx * $0.vx + $0.vy * $0.vy > fastSpeed * fastSpeed }
    }

    public func resize(width: Float, height: Float) {
        guard width > 0.0 && height > 0.0 else {
            return
        }
        if self.width > 0.0 && self.height > 0.0 {
            for i in self.motes.indices {
                self.motes[i].x *= width / self.width
                self.motes[i].y *= height / self.height
            }
        }
        self.width = width
        self.height = height
        let count = min(170, max(24, Int(width * height / areaPerMote)))
        if self.motes.count > count {
            self.motes.removeLast(self.motes.count - count)
        }
        while self.motes.count < count {
            let angle = self.random() * 2.0 * Float.pi
            self.motes.append(K2Mote(x: self.random() * width, y: self.random() * height, vx: cosf(angle) * 8.0, vy: sinf(angle) * 8.0, radius: 0.7 + 1.5 * self.random(), phase: self.random() * 2.0 * Float.pi))
        }
    }

    public func step(_ dt: Float, finger: K2DustPoint?) {
        let dt = min(0.05, max(0.0, dt))
        self.time += dt
        let drag = expf(-0.9 * dt)
        for i in self.motes.indices {
            var mote = self.motes[i]
            mote.vx += sinf(mote.y * 0.011 + self.time * 0.37 + mote.phase) * 9.0 * dt
            mote.vy += cosf(mote.x * 0.013 + self.time * 0.29 + mote.phase) * 9.0 * dt
            if let finger {
                let dx = mote.x - finger.x
                let dy = mote.y - finger.y
                let distance = sqrtf(dx * dx + dy * dy)
                if distance < pushRadius && distance > 0.5 {
                    let near = 1.0 - distance / pushRadius
                    let power = near * near * pushPower * dt / distance
                    mote.vx += dx * power
                    mote.vy += dy * power
                }
            }
            mote.vx *= drag
            mote.vy *= drag
            K2Dust.move(&mote.x, &mote.vx, dt, self.width)
            K2Dust.move(&mote.y, &mote.vy, dt, self.height)
            self.motes[i] = mote
        }
    }

    private static func move(_ position: inout Float, _ speed: inout Float, _ dt: Float, _ limit: Float) {
        position += speed * dt
        if position < 0.0 {
            position = 0.0
            speed = abs(speed) * 0.6
        } else if position > limit {
            position = limit
            speed = -abs(speed) * 0.6
        }
    }

    public func twinkle(_ mote: K2Mote) -> Float {
        return 0.35 + 0.4 * (0.55 + 0.45 * sinf(self.time * 2.1 + mote.phase * 3.0))
    }

    public func lines(to lines: inout [K2DustLine], finger: K2DustPoint?) {
        lines.removeAll(keepingCapacity: true)
        for i in self.motes.indices {
            let a = self.motes[i]
            for j in (i + 1) ..< max(i + 1, self.motes.count) {
                let b = self.motes[j]
                K2Dust.join(a.x, a.y, b.x, b.y, linkRadius, linkAlpha, &lines)
            }
            if let finger {
                K2Dust.join(a.x, a.y, finger.x, finger.y, linkRadius * 1.6, fingerAlpha, &lines)
            }
        }
    }

    private static func join(_ x1: Float, _ y1: Float, _ x2: Float, _ y2: Float, _ reach: Float, _ alpha: Float, _ lines: inout [K2DustLine]) {
        let dx = x1 - x2
        let dy = y1 - y2
        let squared = dx * dx + dy * dy
        if squared < reach * reach {
            lines.append(K2DustLine(x1: x1, y1: y1, x2: x2, y2: y2, alpha: (1.0 - sqrtf(squared) / reach) * alpha))
        }
    }
}

public struct K2DustState {
    public var isOn: Bool
    public var isVisible: Bool
    public var isActive: Bool
    public var lowPower: Bool
    public var reduceMotion: Bool
    public var isHot: Bool
    public var isStirred: Bool

    public init(isOn: Bool, isVisible: Bool, isActive: Bool, lowPower: Bool, reduceMotion: Bool, isHot: Bool, isStirred: Bool) {
        self.isOn = isOn
        self.isVisible = isVisible
        self.isActive = isActive
        self.lowPower = lowPower
        self.reduceMotion = reduceMotion
        self.isHot = isHot
        self.isStirred = isStirred
    }

    /// 0 is a still picture: it costs no battery.
    public var framesPerSecond: Int {
        if !self.isOn || !self.isVisible || !self.isActive || self.lowPower || self.reduceMotion || self.isHot {
            return 0
        }
        return self.isStirred ? 30 : 20
    }
}

public final class K2DustSettings {
    public static let shared = K2DustSettings(defaults: .standard)
    public static let changed = Notification.Name("K2DustSettingsChanged")

    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public var isOn: Bool {
        get {
            return self.defaults.object(forKey: "k2.dust.on") as? Bool ?? true
        } set {
            self.defaults.set(newValue, forKey: "k2.dust.on")
            NotificationCenter.default.post(name: K2DustSettings.changed, object: nil)
        }
    }

    /// 0 to 100.
    public var strength: Int32 {
        get {
            let value = self.defaults.object(forKey: "k2.dust.strength") as? Int ?? 50
            return Int32(min(100, max(0, value)))
        } set {
            self.defaults.set(Int(newValue), forKey: "k2.dust.strength")
            NotificationCenter.default.post(name: K2DustSettings.changed, object: nil)
        }
    }

    /// Where the rows are solid it lies over them, and then it must not be in the way of the text.
    public func opacity(overContent: Bool) -> Float {
        return Float(self.strength) / 100.0 * (overContent ? 0.7 : 1.4)
    }
}
