import Foundation

var failures = 0

func check(_ passed: Bool, _ name: String) {
    print((passed ? "ok      " : "FAILED  ") + name)
    if !passed {
        failures += 1
    }
}

func makeDust(_ width: Float, _ height: Float, seed: UInt64 = 7) -> K2Dust {
    var state = seed
    let dust = K2Dust(random: {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Float(state >> 40) / Float(1 << 24)
    })
    dust.resize(width: width, height: height)
    return dust
}

func inside(_ dust: K2Dust, _ width: Float, _ height: Float) -> Bool {
    return dust.motes.allSatisfy { $0.x >= 0.0 && $0.x <= width && $0.y >= 0.0 && $0.y <= height }
}

// How many there are
check(makeDust(390.0, 844.0).motes.count == 43, "a phone gets as many dots as its size asks for")
check(makeDust(100.0, 100.0).motes.count == 24, "a small view still gets some")
check(makeDust(4000.0, 4000.0).motes.count == 170, "a huge view does not get too many")
check(makeDust(0.0, 0.0).motes.isEmpty, "a view without a size gets none")

// Turning the phone
let turned = makeDust(390.0, 844.0)
turned.resize(width: 844.0, height: 390.0)
check(inside(turned, 844.0, 390.0) && turned.motes.count == 43, "turning the phone keeps every dot on the screen")

// Moving
let moving = makeDust(390.0, 844.0)
let before = moving.motes
for _ in 0 ..< 3000 {
    moving.step(0.05, finger: nil)
}
check(inside(moving, 390.0, 844.0), "the dots never leave the screen")
check(zip(before, moving.motes).contains { abs($0.x - $1.x) > 5.0 || abs($0.y - $1.y) > 5.0 }, "the dots move by themselves")
check(!moving.isStirred, "left alone they are slow")

let late = makeDust(390.0, 844.0)
let early = late.motes
late.step(60.0, finger: nil)
check(zip(early, late.motes).allSatisfy { abs($0.x - $1.x) < 2.0 && abs($0.y - $1.y) < 2.0 }, "after a long pause they do not jump")

// The finger
let pushed = makeDust(390.0, 844.0)
let finger = K2DustPoint(x: pushed.motes[0].x + 20.0, y: pushed.motes[0].y)
func distance(_ mote: K2Mote) -> Float {
    return hypotf(mote.x - finger.x, mote.y - finger.y)
}
let close = distance(pushed.motes[0])
for _ in 0 ..< 10 {
    pushed.step(0.033, finger: finger)
}
check(distance(pushed.motes[0]) > close + 5.0, "a finger pushes the dots near it away")
check(pushed.isStirred, "and they are quick for a moment")

// Lines
var lines: [K2DustLine] = []
let joined = makeDust(390.0, 844.0)
joined.lines(to: &lines, finger: nil)
check(!lines.isEmpty, "close dots are joined")
check(lines.allSatisfy { hypotf($0.x1 - $0.x2, $0.y1 - $0.y2) < 95.0 && $0.alpha > 0.0 && $0.alpha <= 0.22 }, "only close ones, and faintly")
let withoutFinger = lines.count
joined.lines(to: &lines, finger: K2DustPoint(x: joined.motes[0].x + 10.0, y: joined.motes[0].y))
check(lines.count > withoutFinger, "the finger is joined to the dots around it")
check(joined.motes.allSatisfy { joined.twinkle($0) >= 0.35 && joined.twinkle($0) <= 0.75 }, "the dots glimmer softly")

// When it rests
var state = K2DustState(isOn: true, isVisible: true, isActive: true, lowPower: false, reduceMotion: false, isHot: false, isStirred: false)
check(state.framesPerSecond == 20, "left alone it draws slowly")
state.isStirred = true
check(state.framesPerSecond == 30, "under a finger it draws smoothly")
let rests: [(String, WritableKeyPath<K2DustState, Bool>, Bool)] = [
    ("switched off", \.isOn, false), ("out of sight", \.isVisible, false), ("in the background", \.isActive, false),
    ("in Low Power Mode", \.lowPower, true), ("with Reduce Motion", \.reduceMotion, true), ("on a hot phone", \.isHot, true)
]
for (name, key, value) in rests {
    var resting = state
    resting[keyPath: key] = value
    check(resting.framesPerSecond == 0, "it stops " + name)
}

// Settings
let suite = "k2.dust.tests." + UUID().uuidString
let defaults = UserDefaults(suiteName: suite)!
let settings = K2DustSettings(defaults: defaults)
check(settings.isOn && settings.strength == 50, "it is on and subtle at first")
settings.isOn = false
settings.strength = 80
let again = K2DustSettings(defaults: defaults)
check(!again.isOn && again.strength == 80, "the choice is kept")
settings.strength = 500
check(settings.strength == 100, "the strength has a limit")
settings.strength = 50
check(settings.opacity(overContent: true) < settings.opacity(overContent: false), "over text it is fainter than behind it")
settings.strength = 0
check(settings.opacity(overContent: false) == 0.0, "no strength is nothing to see")
defaults.removePersistentDomain(forName: suite)

exit(failures == 0 ? 0 : 1)
