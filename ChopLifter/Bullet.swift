import SpriteKit

class Bullet: SKNode {

    // MARK: - Visual nodes
    /// Whatever is drawn for this projectile; rotated to face its direction of travel.
    private var visualNode: SKNode!

    // MARK: - Properties
    let owner: BulletOwner
    let kind: ProjectileKind
    var damage: Int = 1

    // MARK: - Init

    init(owner: BulletOwner, direction: CGVector, speed: CGFloat, kind: ProjectileKind = .bullet) {
        self.owner = owner
        self.kind = kind
        super.init()

        buildVisual()
        setupPhysics(direction: direction, speed: speed)

        // Auto-cleanup after 3 seconds
        run(SKAction.sequence([
            SKAction.wait(forDuration: 3.0),
            SKAction.removeFromParent()
        ]))

        zPosition = 3
    }

    required init?(coder aDecoder: NSCoder) {
        self.owner = .player
        self.kind = .bullet
        super.init(coder: aDecoder)
    }

    // MARK: - Visual setup

    private func buildVisual() {
        let color: UIColor
        let size: CGSize

        switch (owner, kind) {
        case (_, .shell):
            visualNode = buildShell()
            addChild(visualNode)
            return
        case (.player, .bomb):
            visualNode = buildBomb()
            visualNode.name = "bombVisual"
            addChild(visualNode)
            return
        case (.player, .bullet):
            color = GameConfig.playerBulletColor
            size = GameConfig.bulletSize
        case (.enemy, _):
            color = GameConfig.enemyBulletColor
            size = GameConfig.bulletSize
        }

        visualNode = SKSpriteNode(color: color, size: size)
        addChild(visualNode)
    }

    /// A fin-stabilized free-fall bomb, drawn nose-right like the other projectiles.
    /// Broad fins and a yellow identification band remain legible at gameplay scale.
    private func buildBomb() -> SKNode {
        let container = SKNode()
        let size = GameConfig.playerBombVisualSize
        let length = size.width
        let radius = size.height / 2
        let outline = UIColor(red: 0.12, green: 0.15, blue: 0.12, alpha: 1)

        func shape(_ path: CGPath, fill: UIColor, stroke: UIColor = .clear,
                   lineWidth: CGFloat = 0.8) -> SKShapeNode {
            let node = SKShapeNode(path: path)
            node.fillColor = fill
            node.strokeColor = stroke
            node.lineWidth = lineWidth
            container.addChild(node)
            return node
        }

        // Swept tail fins provide the recognizable bomb silhouette.
        for side: CGFloat in [-1, 1] {
            let fin = CGMutablePath()
            fin.move(to: CGPoint(x: -length * 0.48, y: side * radius * 0.30))
            fin.addLine(to: CGPoint(x: -length * 0.48, y: side * radius * 1.30))
            fin.addLine(to: CGPoint(x: -length * 0.29, y: side * radius * 1.17))
            fin.addLine(to: CGPoint(x: -length * 0.17, y: side * radius * 0.43))
            fin.closeSubpath()
            shape(fin, fill: UIColor(red: 0.42, green: 0.48, blue: 0.32, alpha: 1),
                  stroke: UIColor(red: 0.66, green: 0.69, blue: 0.49, alpha: 1))
        }

        // Rounded steel casing: tapered at the tail, full-bodied through the shoulder.
        let casing = CGMutablePath()
        casing.move(to: CGPoint(x: -length * 0.37, y: radius * 0.37))
        casing.addCurve(to: CGPoint(x: length * 0.16, y: radius),
                        control1: CGPoint(x: -length * 0.17, y: radius * 0.75),
                        control2: CGPoint(x: -length * 0.07, y: radius))
        casing.addCurve(to: CGPoint(x: length * 0.49, y: 0),
                        control1: CGPoint(x: length * 0.39, y: radius),
                        control2: CGPoint(x: length * 0.49, y: radius * 0.50))
        casing.addCurve(to: CGPoint(x: length * 0.16, y: -radius),
                        control1: CGPoint(x: length * 0.49, y: -radius * 0.50),
                        control2: CGPoint(x: length * 0.39, y: -radius))
        casing.addCurve(to: CGPoint(x: -length * 0.37, y: -radius * 0.37),
                        control1: CGPoint(x: -length * 0.07, y: -radius),
                        control2: CGPoint(x: -length * 0.17, y: -radius * 0.75))
        casing.closeSubpath()
        shape(casing, fill: UIColor(red: 0.36, green: 0.43, blue: 0.25, alpha: 1),
              stroke: outline, lineWidth: 1.1)

        let highlight = CGMutablePath()
        highlight.move(to: CGPoint(x: -length * 0.24, y: radius * 0.36))
        highlight.addQuadCurve(to: CGPoint(x: length * 0.33, y: radius * 0.43),
                               control: CGPoint(x: length * 0.07, y: radius * 0.98))
        shape(highlight, fill: .clear,
              stroke: UIColor(red: 0.77, green: 0.80, blue: 0.56, alpha: 0.85), lineWidth: 1.4)

        let shade = CGMutablePath()
        shade.move(to: CGPoint(x: -length * 0.20, y: -radius * 0.37))
        shade.addQuadCurve(to: CGPoint(x: length * 0.35, y: -radius * 0.35),
                           control: CGPoint(x: length * 0.13, y: -radius * 0.90))
        shape(shade, fill: .clear, stroke: outline.withAlphaComponent(0.65), lineWidth: 1.5)

        let band = SKShapeNode(rectOf: CGSize(width: 3, height: size.height - 1.5), cornerRadius: 0.7)
        band.position.x = length * 0.15
        band.fillColor = UIColor(red: 0.98, green: 0.77, blue: 0.22, alpha: 1)
        band.strokeColor = UIColor(red: 0.65, green: 0.48, blue: 0.11, alpha: 1)
        band.lineWidth = 0.5
        container.addChild(band)

        // A central fin and small metal nose cap give the casing depth.
        let spine = CGMutablePath()
        spine.move(to: CGPoint(x: -length * 0.48, y: 0))
        spine.addLine(to: CGPoint(x: -length * 0.20, y: 0))
        shape(spine, fill: .clear,
              stroke: UIColor(red: 0.82, green: 0.84, blue: 0.67, alpha: 1), lineWidth: 1.3)

        let cap = SKShapeNode(ellipseOf: CGSize(width: 3, height: 4))
        cap.position.x = length * 0.46
        cap.fillColor = UIColor(red: 0.67, green: 0.70, blue: 0.65, alpha: 1)
        cap.strokeColor = outline
        cap.lineWidth = 0.6
        container.addChild(cap)
        return container
    }

    /// Tank round: steel casing with a brass driving band, a hot glowing nose and a flickering
    /// exhaust streak trailing behind it. Drawn pointing along +x; rotated to match travel.
    private func buildShell() -> SKNode {
        let container = SKNode()
        let size = GameConfig.tankShellSize
        let halfH = size.height / 2
        let tailX = -size.width / 2
        let noseStartX = size.width * 0.18
        let noseTipX = size.width / 2

        // Exhaust streak: tapered wedge fading back from the tail.
        let trailPath = CGMutablePath()
        trailPath.move(to: CGPoint(x: tailX + 2, y: halfH * 0.7))
        trailPath.addLine(to: CGPoint(x: tailX - 26, y: 0))
        trailPath.addLine(to: CGPoint(x: tailX + 2, y: -halfH * 0.7))
        trailPath.closeSubpath()
        let trail = SKShapeNode(path: trailPath)
        trail.fillColor = UIColor(red: 1.0, green: 0.55, blue: 0.18, alpha: 0.6)
        trail.strokeColor = .clear
        trail.blendMode = .add
        trail.zPosition = -1
        container.addChild(trail)
        trail.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.group([SKAction.fadeAlpha(to: 0.45, duration: 0.06), SKAction.scaleX(to: 0.8, duration: 0.06)]),
            SKAction.group([SKAction.fadeAlpha(to: 1.0, duration: 0.06), SKAction.scaleX(to: 1.0, duration: 0.06)])
        ])))

        // Hot core of the streak, right at the tail.
        let tailGlow = SKShapeNode(circleOfRadius: halfH * 0.9)
        tailGlow.position = CGPoint(x: tailX + 1, y: 0)
        tailGlow.fillColor = UIColor(red: 1.0, green: 0.85, blue: 0.4, alpha: 0.9)
        tailGlow.strokeColor = .clear
        tailGlow.blendMode = .add
        tailGlow.zPosition = -0.5
        container.addChild(tailGlow)

        // Casing: rounded steel body.
        let casingWidth = noseStartX - tailX
        let casing = SKShapeNode(rectOf: CGSize(width: casingWidth, height: size.height), cornerRadius: halfH * 0.6)
        casing.position = CGPoint(x: tailX + casingWidth / 2, y: 0)
        casing.fillColor = UIColor(red: 0.36, green: 0.38, blue: 0.4, alpha: 1.0)
        casing.strokeColor = UIColor(red: 0.12, green: 0.13, blue: 0.14, alpha: 1.0)
        casing.lineWidth = 1
        container.addChild(casing)

        // Highlight along the top edge of the casing.
        let highlight = SKShapeNode(rectOf: CGSize(width: casingWidth * 0.7, height: 1.2))
        highlight.position = CGPoint(x: casing.position.x, y: halfH * 0.45)
        highlight.fillColor = UIColor(white: 1.0, alpha: 0.35)
        highlight.strokeColor = .clear
        container.addChild(highlight)

        // Brass driving band near the tail.
        let band = SKShapeNode(rectOf: CGSize(width: 3, height: size.height))
        band.position = CGPoint(x: tailX + 4.5, y: 0)
        band.fillColor = UIColor(red: 0.85, green: 0.65, blue: 0.25, alpha: 1.0)
        band.strokeColor = UIColor(red: 0.45, green: 0.32, blue: 0.1, alpha: 1.0)
        band.lineWidth = 0.6
        container.addChild(band)

        // Nose cone: glowing hot tip.
        let nosePath = CGMutablePath()
        nosePath.move(to: CGPoint(x: noseStartX, y: halfH))
        nosePath.addLine(to: CGPoint(x: noseTipX, y: 0))
        nosePath.addLine(to: CGPoint(x: noseStartX, y: -halfH))
        nosePath.closeSubpath()
        let nose = SKShapeNode(path: nosePath)
        nose.fillColor = UIColor(red: 1.0, green: 0.45, blue: 0.15, alpha: 1.0)
        nose.strokeColor = UIColor(red: 1.0, green: 0.8, blue: 0.4, alpha: 0.9)
        nose.lineWidth = 0.8
        nose.glowWidth = 2.5
        container.addChild(nose)

        return container
    }

    private func setupPhysics(direction: CGVector, speed: CGFloat) {
        let bodySize: CGSize
        switch kind {
        case .bomb:   bodySize = GameConfig.playerBombSize
        case .shell:  bodySize = GameConfig.tankShellSize
        case .bullet: bodySize = GameConfig.bulletSize
        }
        let body = SKPhysicsBody(rectangleOf: bodySize)
        body.isDynamic = true
        body.affectedByGravity = kind == .bomb
        body.allowsRotation = false
        body.usesPreciseCollisionDetection = true

        switch owner {
        case .player:
            if kind == .bomb {
                body.categoryBitMask = PhysicsCategory.playerBomb
                body.contactTestBitMask = PhysicsCategory.ground | PhysicsCategory.tank | PhysicsCategory.barracks | PhysicsCategory.hostage | PhysicsCategory.boss
            } else {
                body.categoryBitMask = PhysicsCategory.playerBullet
                body.contactTestBitMask = PhysicsCategory.tank | PhysicsCategory.jet | PhysicsCategory.barracks | PhysicsCategory.hostage | PhysicsCategory.boss
            }
            body.collisionBitMask = PhysicsCategory.none
        case .enemy:
            body.categoryBitMask = PhysicsCategory.enemyBullet
            body.contactTestBitMask = PhysicsCategory.helicopter | PhysicsCategory.hostage
            body.collisionBitMask = PhysicsCategory.none
        }

        // Normalize direction and apply speed
        let length = sqrt(direction.dx * direction.dx + direction.dy * direction.dy)
        guard length > 0 else {
            physicsBody = body
            return
        }

        let normalized = CGVector(dx: direction.dx / length, dy: direction.dy / length)
        body.velocity = CGVector(dx: normalized.dx * speed, dy: normalized.dy * speed)

        // Rotate sprite to match direction
        let angle = atan2(normalized.dy, normalized.dx)
        visualNode.zRotation = angle

        physicsBody = body

        if kind == .shell {
            runShellArc()
        } else if kind == .bomb && owner == .player {
            runBombAttitude()
        }
    }

    /// Fins settle a small release wobble, then the nose follows the falling trajectory.
    private func runBombAttitude() {
        var lastElapsed: CGFloat = 0
        let settle = SKAction.customAction(withDuration: 3.0) { [weak self] node, elapsed in
            guard let self, let body = node.physicsBody else { return }
            let dt = max(0, elapsed - lastElapsed)
            lastElapsed = elapsed
            guard hypot(body.velocity.dx, body.velocity.dy) > 1 else { return }
            let wobble = sin(elapsed * 18) * 0.12 * exp(-elapsed * 5)
            let target = atan2(body.velocity.dy, body.velocity.dx) + wobble
            let difference = atan2(sin(target - self.visualNode.zRotation),
                                   cos(target - self.visualNode.zRotation))
            self.visualNode.zRotation += difference * (1 - exp(-dt * 14))
        }
        run(settle, withKey: "bombAttitude")
    }

    /// Lobs the shell: applies its own gentle gravity each frame (lighter than the world's, which
    /// is tuned for bombs) and keeps the nose pointed along the curve.
    private func runShellArc() {
        var lastElapsed: CGFloat = 0
        let arc = SKAction.customAction(withDuration: 3.0) { [weak self] node, elapsed in
            guard let self = self, let body = node.physicsBody else { return }
            let dt = elapsed - lastElapsed
            lastElapsed = elapsed
            body.velocity.dy -= GameConfig.tankShellGravity * dt
            self.visualNode.zRotation = atan2(body.velocity.dy, body.velocity.dx)
        }
        run(arc)
    }
}
