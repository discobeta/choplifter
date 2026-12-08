import SpriteKit

class Jet: SKNode {

    // MARK: - Visual nodes
    var bodyNode: SKSpriteNode!

    // MARK: - Properties
    var flyingRight: Bool
    var hasDroppedBomb: Bool = false
    var fireCooldown: TimeInterval = 0
    /// Player hits needed to bring it down. Base missiles always destroy it outright.
    var health = 1
    /// Where the helicopter is, when it is flying; set by the scene before each update.
    var targetPosition: CGPoint?
    var flySpeed: CGFloat = GameConfig.jetSpeed
    var isCrashing = false
    var isDestroyed = false

    // MARK: - Init

    init(flyingRight: Bool, atY: CGFloat) {
        self.flyingRight = flyingRight
        super.init()

        let startX: CGFloat = flyingRight ? -100 : GameConfig.worldWidth + 100
        position = CGPoint(x: startX, y: atY)

        buildVisual()
        setupPhysics()
        zPosition = 4
    }

    required init?(coder aDecoder: NSCoder) {
        self.flyingRight = true
        super.init(coder: aDecoder)
    }

    // MARK: - Visual setup

    func buildVisual() {
        bodyNode = SKSpriteNode(imageNamed: "campaign_jet")
        bodyNode.size = CGSize(width: 145, height: 72.5)
        bodyNode.xScale = flyingRight ? -1 : 1
        addChild(bodyNode)
    }

    func setupPhysics() {
        let body = SKPhysicsBody(rectangleOf: GameConfig.jetSize)
        body.isDynamic = true
        body.allowsRotation = false
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.jet
        body.contactTestBitMask = PhysicsCategory.playerBullet
        body.collisionBitMask = PhysicsCategory.none
        physicsBody = body
    }

    // MARK: - Update

    func update(deltaTime: TimeInterval) {
        guard !isCrashing, !isDestroyed else { return }

        // Keep one frame of overshoot so coarse frame rates do not stretch every interval.
        fireCooldown = max(-deltaTime, fireCooldown - deltaTime)
        let direction: CGFloat = flyingRight ? 1.0 : -1.0
        position.x += direction * flySpeed * CGFloat(deltaTime)

        // Remove if past world bounds (with margin)
        if flyingRight && position.x > GameConfig.worldWidth + 200 {
            removeFromParent()
        } else if !flyingRight && position.x < -200 {
            removeFromParent()
        }
    }

    // MARK: - Combat

    func fire(toward target: CGPoint) -> Bullet? {
        guard !isCrashing, !isDestroyed, fireCooldown <= 0 else { return nil }
        let dx = target.x - position.x
        let dy = target.y - position.y
        let length = sqrt(dx * dx + dy * dy)
        guard length > 0 else { return nil }

        fireCooldown += GameConfig.jetFireInterval
        let direction = CGVector(dx: dx / length, dy: dy / length)
        let bullet = Bullet(owner: .enemy, direction: direction, speed: GameConfig.jetBulletSpeed)
        bullet.position = position
        return bullet
    }

    func dropBomb(atX targetX: CGFloat) -> Bullet? {
        guard !hasDroppedBomb, !isCrashing, !isDestroyed else { return nil }
        hasDroppedBomb = true

        let direction = CGVector(dx: 0, dy: -1)
        let bullet = Bullet(owner: .enemy, direction: direction, speed: GameConfig.jetBulletSpeed * 0.5)
        bullet.position = CGPoint(x: position.x, y: position.y - GameConfig.jetSize.height / 2 - 5)
        return bullet
    }

    /// Everything this aircraft launches this frame. Jets strafe in range and bomb once overhead.
    func attack(target: CGPoint) -> [Bullet] {
        var shots: [Bullet] = []
        let horizontal = abs(position.x - target.x)
        if horizontal < 600 && abs(position.y - target.y) < 400, let bullet = fire(toward: target) {
            shots.append(bullet)
        }
        if horizontal < 100 && position.y > target.y, let bomb = dropBomb(atX: target.x) {
            shots.append(bomb)
        }
        return shots
    }

    func takeDamage() -> Bool {
        guard !isCrashing, !isDestroyed else { return false }
        health -= 1
        if health > 0 {
            bodyNode.run(.sequence([.colorize(with: .white, colorBlendFactor: 0.8, duration: 0.04),
                                    .colorize(withColorBlendFactor: 0, duration: 0.1)]), withKey: "damage")
            return false
        }
        isDestroyed = true
        explode()
        return true
    }

    func shootDown() -> Bool {
        guard !isCrashing, !isDestroyed else { return false }
        isCrashing = true
        physicsBody?.categoryBitMask = PhysicsCategory.none
        physicsBody?.contactTestBitMask = PhysicsCategory.none
        flySpeed = 0

        let flash = Effects.fireball(radius: 40, duration: 0.3)
        flash.zPosition = 10
        addChild(flash)

        let crashTargetY = GameConfig.groundLevel + GameConfig.jetSize.height / 2
        let fallDistance = max(position.y - crashTargetY, 0)
        let horizontalDrift: CGFloat = flyingRight ? 180 : -180
        let crashDuration = max(0.8, min(1.8, Double(fallDistance / 280)))

        let smoke = SKAction.repeatForever(SKAction.sequence([
            SKAction.run { [weak self] in self?.spawnCrashSmoke() },
            SKAction.wait(forDuration: 0.06)
        ]))
        run(smoke, withKey: "crashSmoke")

        run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: horizontalDrift, y: -fallDistance, duration: crashDuration),
                SKAction.rotate(byAngle: flyingRight ? -.pi * 1.6 : .pi * 1.6, duration: crashDuration)
            ]),
            SKAction.run { [weak self] in
                guard let self = self else { return }
                self.removeAction(forKey: "crashSmoke")
                self.crashImpact()
            }
        ]))
        return true
    }

    private func explode() {
        physicsBody?.categoryBitMask = PhysicsCategory.none
        physicsBody?.contactTestBitMask = PhysicsCategory.none
        flySpeed = 0

        // Explosion effect
        let explosion = Effects.fireball(radius: 55, duration: 0.4)
        explosion.zPosition = 10
        addChild(explosion)

        // Body fades and falls
        let fall = SKAction.moveBy(x: 0, y: -200, duration: 0.8)
        let fade = SKAction.fadeOut(withDuration: 0.8)
        let remove = SKAction.removeFromParent()
        run(SKAction.sequence([SKAction.group([fall, fade]), remove]))
    }

    private func spawnCrashSmoke() {
        guard parent != nil else { return }
        let puff = SKShapeNode(circleOfRadius: CGFloat.random(in: 4...7))
        puff.fillColor = UIColor(white: 0.25, alpha: 0.7)
        puff.strokeColor = .clear
        puff.position = position
        puff.zPosition = zPosition - 0.1
        parent?.addChild(puff)

        puff.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: CGFloat.random(in: -20...20), y: CGFloat.random(in: 20...40), duration: 0.5),
                SKAction.fadeOut(withDuration: 0.5),
                SKAction.scale(to: 2.2, duration: 0.5)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    private func crashImpact() {
        isDestroyed = true

        let explosion = Effects.fireball(radius: 85, duration: 0.5)
        explosion.zPosition = 10
        addChild(explosion)

        bodyNode.run(SKAction.colorize(with: .black, colorBlendFactor: 0.7, duration: 0.1))
        run(SKAction.fadeOut(withDuration: 0.35))

        run(SKAction.sequence([
            SKAction.wait(forDuration: 0.4),
            SKAction.removeFromParent()
        ]))
    }
}
