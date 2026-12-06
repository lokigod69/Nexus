import SwiftUI

/// Full-bleed living backdrop supporting all four Nexus v3.5 visual worlds:
///  - `prism`     — Real 120Hz Metal Liquid Acrylic Pour (daylight pastel gloss)
///  - `velvet`    — Real 120Hz Metal Velvet Pour (midnight `#05050A` glowing pastel oil ribbons)
///  - `x`         — Pure OLED `#000000`
///  - `porcelain` — Gallery alabaster `#F2F4F8` + crisp `18pt` optical micro-dot grid
///
/// Automatically freezes to a single razor-sharp frame under `accessibilityReduceMotion`
/// and pauses when the app enters the background.
public struct LiquidPourBackdrop: View {
    public let skin: NexusSkin
    public var pulseTrigger: Int
    public var pointerNormalized: CGPoint

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State private var startDate: Date = .now
    @State private var pulseStartDate: Date?
    @State private var modeTransitionStart: Date?
    @State private var fromMode: Float
    @State private var toMode: Float

    public init(
        skin: NexusSkin,
        pulseTrigger: Int = 0,
        pointerNormalized: CGPoint = CGPoint(x: 0.5, y: 0.42)
    ) {
        self.skin = skin
        self.pulseTrigger = pulseTrigger
        self.pointerNormalized = pointerNormalized
        let initialMode: Float = skin == .velvet ? 1.0 : 0.0
        _fromMode = State(initialValue: initialMode)
        _toMode = State(initialValue: initialMode)
    }

    public var body: some View {
        ZStack {
            switch skin {
            case .prism, .velvet:
                metalLiquidCanvas
            case .x:
                Color.black
            case .porcelain:
                PorcelainDotGridBackdrop()
            }
        }
        .ignoresSafeArea()
        .onChange(of: pulseTrigger) { _, newValue in
            guard newValue > 0 else { return }
            pulseStartDate = .now
        }
        .onChange(of: skin) { oldSkin, newSkin in
            guard newSkin == .prism || newSkin == .velvet else { return }
            if oldSkin == .prism || oldSkin == .velvet {
                fromMode = oldSkin == .velvet ? 1.0 : 0.0
                toMode = newSkin == .velvet ? 1.0 : 0.0
                modeTransitionStart = .now
            } else {
                let target: Float = newSkin == .velvet ? 1.0 : 0.0
                fromMode = target
                toMode = target
                modeTransitionStart = nil
            }
        }
    }

    @ViewBuilder
    private var metalLiquidCanvas: some View {
        let shouldPause = reduceMotion || scenePhase != .active
        TimelineView(.animation(paused: shouldPause)) { timeline in
            let now = timeline.date
            let elapsed: Float = reduceMotion
                ? 4.6
                : Float(max(0, now.timeIntervalSince(startDate))) + 4.6

            let pulse: Float = {
                guard !reduceMotion, let pStart = pulseStartDate else { return 0 }
                let dt = max(0, now.timeIntervalSince(pStart))
                guard dt < 2.0 else { return 0 }
                return Float(exp(-dt * 2.8))
            }()

            let mode: Float = {
                guard let mStart = modeTransitionStart else {
                    return skin == .velvet ? 1.0 : 0.0
                }
                let raw = min(1.0, max(0.0, now.timeIntervalSince(mStart) / 0.45))
                // Cubic ease-out
                let eased = Float(1.0 - pow(1.0 - raw, 3.0))
                return fromMode + (toMode - fromMode) * eased
            }()

            GeometryReader { proxy in
                let size = proxy.size
                Rectangle()
                    .fill(skin == .velvet ? Color(hex: 0x05050A) : Color(hex: 0xF5F4FB))
                    .colorEffect(
                        ShaderLibrary.liquidPour(
                            .float2(Float(max(size.width, 1)), Float(max(size.height, 1))),
                            .float(elapsed),
                            .float2(Float(pointerNormalized.x), Float(pointerNormalized.y)),
                            .float(mode),
                            .float(pulse)
                        )
                    )
            }
        }
    }
}

/// Crisp gallery alabaster `#F2F4F8` with `18pt` micro-dot matrix matching `[data-skin="porcelain"]`.
public struct PorcelainDotGridBackdrop: View {
    public init() {}

    public var body: some View {
        ZStack {
            Color(hex: 0xF2F4F8)
            Canvas { context, size in
                let spacing: CGFloat = 18
                let dotColor = Color(hex: 0xA4B3CC, alpha: 0.46)
                var path = Path()
                var y: CGFloat = 9
                while y < size.height {
                    var x: CGFloat = 9
                    while x < size.width {
                        path.addEllipse(in: CGRect(x: x - 0.75, y: y - 0.75, width: 1.5, height: 1.5))
                        x += spacing
                    }
                    y += spacing
                }
                context.fill(path, with: .color(dotColor))
            }
            .allowsHitTesting(false)
        }
    }
}
