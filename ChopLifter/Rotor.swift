import SpriteKit

/// Animated main and tail rotors for the Huey sprite. Attach as a child of the body sprite so the
/// rotors tilt with the fuselage; positions are in the 180x88 display frame, scaled by `scale`.
///
/// The main rotor turns anticlockwise seen from above, as on real American helicopters. The sprite
/// shows the port side when facing right, so the near blade sweeps nose-to-tail; when the sprite is
/// mirrored to face left we are looking at the starboard side, where the near blade sweeps
/// tail-to-nose. `facingLeft` switches between the two.
class RotorNode: SKNode {

    /// Revolutions per second of the main rotor. The tail rotor spins proportionally faster.
    var revolutionsPerSecond: CGFloat = 4.0

    /// Set from the helicopter's facing so the sweep direction stays physically right after mirroring.
    var facingLeft: Bool = false

    private let scale: CGFloat
    private let halfSpan: CGFloat
    private let discDrop: CGFloat
    private let tailRadius: CGFloat

    private let mainBlade: SKSpriteNode
    private let mainBlur: SKShapeNode
    private let glint: SKSpriteNode
    private let tailBlade: SKSpriteNode

    private var phase: CGFloat = 0
    private var lastElapsed: TimeInterval = 0

    init(scale: CGFloat = 1.0) {
        self.scale = scale
        halfSpan = 82 * scale
        discDrop = 4 * scale
        tailRadius = 15 * scale

        let hub = CGPoint(x: 9 * scale, y: 38 * scale)
        let tailHub = CGPoint(x: -80 * scale, y: 11 * scale)

        mainBlur = SKShapeNode(ellipseOf: CGSize(width: halfSpan * 2, height: 9 * scale))
        mainBlur.fillColor = UIColor(white: 0.85, alpha: 0.18)
        mainBlur.strokeColor = .clear
        mainBlur.position = hub

        mainBlade = SKSpriteNode(color: UIColor(red: 0.16, green: 0.16, blue: 0.14, alpha: 0.9),
                                 size: CGSize(width: halfSpan * 2, height: 2.4 * scale))
        mainBlade.position = hub

        glint = SKSpriteNode(color: UIColor(white: 1.0, alpha: 0.9), size: CGSize(width: 16 * scale, height: 3 * scale))
        glint.position = hub

        tailBlade = SKSpriteNode(color: UIColor(red: 0.14, green: 0.14, blue: 0.12, alpha: 0.95),
                                 size: CGSize(width: tailRadius * 2, height: 2.5 * scale))
        tailBlade.position = tailHub

        super.init()

        let tailBlur = SKShapeNode(circleOfRadius: tailRadius)
        tailBlur.fillColor = UIColor(white: 0.8, alpha: 0.14)
        tailBlur.strokeColor = .clear
        tailBlur.position = tailHub
        addChild(tailBlur)
        addChild(tailBlade)

        let hubCap = SKShapeNode(circleOfRadius: 3.5 * scale)
        hubCap.fillColor = UIColor(white: 0.2, alpha: 1)
        hubCap.strokeColor = .clear
        hubCap.position = hub
        hubCap.zPosition = 2

        addChild(mainBlur)
        addChild(mainBlade)
        addChild(glint)
        addChild(hubCap)

        zPosition = 1
        render()

        // Self-driving: advances the phase every frame without the owner needing an update hook.
        let drive = SKAction.customAction(withDuration: 3600) { [weak self] _, elapsed in
            guard let self else { return }
            let elapsedTime = TimeInterval(elapsed)
            let delta = elapsedTime >= self.lastElapsed ? elapsedTime - self.lastElapsed : elapsedTime
            self.lastElapsed = elapsedTime
            self.advance(by: delta)
        }
        run(SKAction.repeatForever(drive), withKey: "spin")
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func advance(by delta: TimeInterval) {
        guard revolutionsPerSecond > 0 else { return }
        phase += CGFloat(delta) * revolutionsPerSecond * 2 * .pi
        if phase > 2 * .pi * 1000 { phase -= 2 * .pi * 1000 }
        render()
    }

    /// Projects the spinning blade into the side view: a two-blade rotor seen edge-on shortens with
    /// cos(theta), and because the disc is viewed slightly from above the near tip sits a little lower.
    private func render() {
        let theta = facingLeft ? -phase : phase
        let c = cos(theta)
        let s = sin(theta)

        // Blade endpoints: (+halfSpan*c, -discDrop*s) and its mirror through the hub.
        let dx = halfSpan * c
        let dy = -discDrop * s
        let length = max(sqrt(dx * dx + dy * dy), halfSpan * 0.04)
        mainBlade.xScale = length / halfSpan
        mainBlade.zRotation = atan2(dy, dx)

        // Bright tip visible on the near half of the sweep (s > 0), where it moves toward the tail.
        glint.position = CGPoint(x: mainBlade.position.x + dx, y: mainBlade.position.y + dy)
        glint.alpha = max(0, s) * 0.85
        glint.zRotation = mainBlade.zRotation

        // Tail rotor spins in the view plane, about five times faster than the main rotor.
        tailBlade.zRotation = -phase * 5.2
    }
}
