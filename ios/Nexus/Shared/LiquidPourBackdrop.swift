import SwiftUI
import MetalKit
import simd

/// Thermal-optimized, zero-jank living backdrop for all four Nexus v3.5 visual worlds:
///  - `prism`     — Low-power quarter-res `MTKView` Metal Liquid Acrylic Pour (daylight pastel gloss)
///  - `velvet`    — Low-power quarter-res `MTKView` Velvet Pour (midnight `#05050A` glowing oil ribbons)
///  - `x`         — Pure OLED `#000000`
///  - `porcelain` — Gallery alabaster `#F2F4F8` + crisp `18pt` optical micro-dot grid
///
/// Key thermal engineering:
///  - Renders at ~0.45× logical resolution (~180×394 drawable = 45× fewer pixels than 3× Retina)
///    upscaled smoothly by CoreAnimation bilinear filtering.
///  - Runs at 24fps during slow organic drift (temporarily boosting to 60fps for 1.5s during capture
///    ripples / skin transitions) while SwiftUI scrolling & springs remain native 120Hz ProMotion.
///  - Zero SwiftUI `TimelineView` view-body re-evaluations per frame.
///  - Automatically pauses to 0fps under `accessibilityReduceMotion`, background state, or when covered by a sheet.
public struct LiquidPourBackdrop: View {
    public let skin: NexusSkin
    public var pulseTrigger: Int
    public var pointerNormalized: CGPoint
    public var isPaused: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    public init(
        skin: NexusSkin,
        pulseTrigger: Int = 0,
        pointerNormalized: CGPoint = CGPoint(x: 0.5, y: 0.42),
        isPaused: Bool = false
    ) {
        self.skin = skin
        self.pulseTrigger = pulseTrigger
        self.pointerNormalized = pointerNormalized
        self.isPaused = isPaused
    }

    public var body: some View {
        ZStack {
            switch skin {
            case .prism, .velvet:
                MetalLiquidPourView(
                    targetMode: skin == .velvet ? 1.0 : 0.0,
                    pulseTrigger: pulseTrigger,
                    pointer: pointerNormalized,
                    reduceMotion: reduceMotion,
                    paused: isPaused || scenePhase != .active
                )
            case .x:
                Color.black
            case .porcelain:
                PorcelainDotGridBackdrop()
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Quarter-Resolution Low-Power Metal MTKView

private struct LiquidUniforms {
    var resolution: SIMD2<Float>
    var time: Float
    var mode: Float
    var pulse: Float
    var pointer: SIMD2<Float>
    var pad: Float = 0
}

private struct MetalLiquidPourView: UIViewRepresentable {
    let targetMode: Float
    let pulseTrigger: Int
    let pointer: CGPoint
    let reduceMotion: Bool
    let paused: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(initialMode: targetMode)
    }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView()
        view.device = MTLCreateSystemDefaultDevice()
        view.colorPixelFormat = .bgra8Unorm
        view.framebufferOnly = true
        view.autoResizeDrawable = false
        view.isOpaque = true
        view.enableSetNeedsDisplay = false
        view.preferredFramesPerSecond = 24
        view.layer.magnificationFilter = .linear
        view.layer.minificationFilter = .linear
        view.backgroundColor = targetMode > 0.5
            ? UIColor(red: 0.02, green: 0.02, blue: 0.04, alpha: 1)
            : UIColor(red: 0.96, green: 0.96, blue: 0.99, alpha: 1)

        context.coordinator.setup(view: view)
        view.delegate = context.coordinator
        updatePauseState(view: view, coordinator: context.coordinator)
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        let c = context.coordinator
        let modeChanged = abs(c.targetMode - targetMode) > 0.001
        if modeChanged {
            c.startModeTransition(to: targetMode)
        }
        if c.lastPulseTrigger != pulseTrigger {
            c.lastPulseTrigger = pulseTrigger
            if pulseTrigger > 0 {
                c.triggerPulse()
            }
        }
        c.pointer = SIMD2<Float>(Float(pointer.x), Float(pointer.y))
        c.reduceMotion = reduceMotion
        c.updateDrawableSizeIfNeeded(for: view)
        updatePauseState(view: view, coordinator: c)
    }

    private func updatePauseState(view: MTKView, coordinator: Coordinator) {
        if reduceMotion || paused {
            view.isPaused = true
            view.enableSetNeedsDisplay = true
            if !paused || !coordinator.hasDrawnOnce {
                view.setNeedsDisplay()
            }
        } else {
            view.enableSetNeedsDisplay = false
            view.isPaused = false
        }
    }

    final class Coordinator: NSObject, MTKViewDelegate {
        private var commandQueue: MTLCommandQueue?
        private var pipeline: MTLRenderPipelineState?

        private let startTime = CACurrentMediaTime()
        private var modeStartTime: CFTimeInterval?
        private var fromMode: Float
        var targetMode: Float
        private var pulseStartTime: CFTimeInterval?
        var lastPulseTrigger: Int = 0
        var pointer: SIMD2<Float> = SIMD2<Float>(0.5, 0.42)
        var reduceMotion: Bool = false
        var hasDrawnOnce: Bool = false
        private var lastBoundsSize: CGSize = .zero

        init(initialMode: Float) {
            self.fromMode = initialMode
            self.targetMode = initialMode
        }

        func setup(view: MTKView) {
            guard let device = view.device,
                  let queue = device.makeCommandQueue(),
                  let library = device.makeDefaultLibrary(),
                  let vert = library.makeFunction(name: "liquidPourVertex"),
                  let frag = library.makeFunction(name: "liquidPourFragment") else {
                return
            }

            let desc = MTLRenderPipelineDescriptor()
            desc.vertexFunction = vert
            desc.fragmentFunction = frag
            desc.colorAttachments[0].pixelFormat = view.colorPixelFormat

            self.commandQueue = queue
            self.pipeline = try? device.makeRenderPipelineState(descriptor: desc)
            updateDrawableSizeIfNeeded(for: view)
        }

        func startModeTransition(to next: Float) {
            fromMode = currentMode(at: CACurrentMediaTime())
            targetMode = next
            modeStartTime = CACurrentMediaTime()
        }

        func triggerPulse() {
            pulseStartTime = CACurrentMediaTime()
        }

        func updateDrawableSizeIfNeeded(for view: MTKView) {
            let bounds = view.bounds.size
            guard bounds.width > 1, bounds.height > 1 else { return }
            if abs(bounds.width - lastBoundsSize.width) < 1 && abs(bounds.height - lastBoundsSize.height) < 1 {
                return
            }
            lastBoundsSize = bounds
            // Quarter-ish logical resolution (~180x394 on iPhone 16 Pro): 45× fewer pixels than 3× Retina!
            let scale: CGFloat = 0.45
            let w = max(96, min(320, round(bounds.width * scale)))
            let h = max(96, min(520, round(bounds.height * scale)))
            view.drawableSize = CGSize(width: w, height: h)
        }

        private func currentMode(at now: CFTimeInterval) -> Float {
            guard let start = modeStartTime else { return targetMode }
            let raw = min(1.0, max(0.0, (now - start) / 0.45))
            if raw >= 1.0 {
                modeStartTime = nil
                fromMode = targetMode
                return targetMode
            }
            let eased = Float(1.0 - pow(1.0 - raw, 3.0))
            return fromMode + (targetMode - fromMode) * eased
        }

        private func currentPulse(at now: CFTimeInterval) -> Float {
            guard !reduceMotion, let start = pulseStartTime else { return 0 }
            let dt = max(0, now - start)
            if dt >= 1.75 {
                pulseStartTime = nil
                return 0
            }
            return Float(exp(-dt * 2.8))
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            updateDrawableSizeIfNeeded(for: view)
            guard let pipeline,
                  let commandQueue,
                  let passDesc = view.currentRenderPassDescriptor,
                  let drawable = view.currentDrawable,
                  let cmd = commandQueue.makeCommandBuffer(),
                  let enc = cmd.makeRenderCommandEncoder(descriptor: passDesc) else {
                return
            }

            let now = CACurrentMediaTime()
            let elapsed: Float = reduceMotion ? 4.6 : Float(now - startTime) + 4.6
            let mode = currentMode(at: now)
            let pulse = currentPulse(at: now)

            // Adaptive thermal FPS: 60fps ONLY during short active ripples/transitions, 24fps serene drift at rest
            let wantsHighFPS = (pulse > 0.01) || (modeStartTime != nil)
            let targetFPS = wantsHighFPS ? 60 : 24
            if view.preferredFramesPerSecond != targetFPS {
                view.preferredFramesPerSecond = targetFPS
            }

            var uniforms = LiquidUniforms(
                resolution: SIMD2<Float>(Float(view.drawableSize.width), Float(view.drawableSize.height)),
                time: elapsed,
                mode: mode,
                pulse: pulse,
                pointer: pointer
            )

            enc.setRenderPipelineState(pipeline)
            enc.setFragmentBytes(&uniforms, length: MemoryLayout<LiquidUniforms>.stride, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            enc.endEncoding()
            cmd.present(drawable)
            cmd.commit()
            hasDrawnOnce = true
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
