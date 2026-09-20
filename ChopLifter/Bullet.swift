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
            color = UIColor(red: 0.18, green: 0.18, blue: 0.18, alpha: 1.0)
            size = GameConfig.playerBombSize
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
                body.contactTestBitMask = PhysicsCategory.ground | PhysicsCategory.tank | PhysicsCategory.barracks | PhysicsCategory.hostage
            } else {
                body.categoryBitMask = PhysicsCategory.playerBullet
                body.contactTestBitMask = PhysicsCategory.tank | PhysicsCategory.jet | PhysicsCategory.barracks | PhysicsCategory.hostage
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
        }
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
