import SpriteKit

class Helicopter: SKNode {

    // MARK: - Sprite textures
    // All textures are LEFT-facing. Right-facing is achieved via xScale = -1.

    private static func loadTexture(_ name: String) -> SKTexture {
        let t = SKTexture(imageNamed: name)
        t.filteringMode = .nearest
        return t
    }

    private lazy var texIdle    = Helicopter.loadTexture("chopper")
    private lazy var texFire    = Helicopter.loadTexture("chopper_fire")
    private lazy var texDamaged = (0..<3).map { Helicopter.loadTexture("chopper_damaged_\($0)") }

    // MARK: - Visual nodes

    private var bodyNode: SKSpriteNode!

    private let spriteSize = CGSize(width: 180, height: 88)

    // MARK: - Properties

    var state: HeliState = .flying
    var facing: FacingDirection = .right
    var health: Int = GameConfig.helicopterHealth
    var passengers: Int = 0
    var isInvulnerable: Bool = false
    private(set) var isFiring: Bool = false

    private var transitionCooldown: TimeInterval = 0
    private var currentTiltAngle: CGFloat = 0

    // MARK: - Computed properties

    var isGrounded: Bool { state == .grounded }
    var isFull: Bool { passengers >= GameConfig.maxPassengers }
    var canBoard: Bool { isGrounded && !isFull && state != .destroyed }
    var maxHealth: Int { GameConfig.helicopterHealth }

    // MARK: - Init

    override init() {
        super.init()
        buildVisual()
        setupPhysics()
        zPosition = 5
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Visual setup

    private func buildVisual() {
        bodyNode = SKSpriteNode(texture: texIdle, size: spriteSize)
        bodyNode.name = "heliBody"
        addChild(bodyNode)
        updateVisual()
    }

    /// Single method that sets both texture and facing direction on the sprite.
    private func updateVisual() {
        guard state != .destroyed else { return }
        bodyNode.texture = isFiring ? texFire : texIdle
        // Textures are drawn RIGHT-facing. Flip for left.
        bodyNode.xScale = facing == .left ? -1 : 1
    }

    private func setupPhysics() {
        let physSize = CGSize(width: spriteSize.width * 0.65, height: spriteSize.height * 0.65)
        let body = SKPhysicsBody(rectangleOf: physSize)
        body.isDynamic = true
        body.allowsRotation = false
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.helicopter
        body.contactTestBitMask = PhysicsCategory.ground | PhysicsCategory.enemyBullet | PhysicsCategory.hostage
        body.collisionBitMask = PhysicsCategory.ground
        physicsBody = body
    }

    // MARK: - Movement

    func applyMovement(dx: CGFloat, dy: CGFloat, deltaTime: TimeInterval) {
        guard state != .destroyed else { return }

        if isGrounded {
            if dy > 0 {
                takeOff()
            } else {
                return
            }
        }

        if transitionCooldown > 0 {
            transitionCooldown -= deltaTime
        }

        if dx < -0.3 {
            setFacing(.left)
        } else if dx > 0.3 {
            setFacing(.right)
        }

        let speed = GameConfig.helicopterSpeed
        var newX = position.x + dx * speed * CGFloat(deltaTime)
        var newY = position.y + dy * speed * CGFloat(deltaTime)

        if dy <= 0 && !isGrounded {
            newY -= 120.0 * CGFloat(deltaTime)
        }

        let minY = GameConfig.groundLevel + 20
        let maxY = GameConfig.sceneSize.height - 50
        newX = max(0, min(newX, GameConfig.worldWidth))
        newY = max(minY, min(newY, maxY))

        position = CGPoint(x: newX, y: newY)
        updateTilt(dx: dx, deltaTime: deltaTime)
    }

    // MARK: - Directional Tilt

    private func updateTilt(dx: CGFloat, deltaTime: TimeInterval) {
        let targetAngle: CGFloat
        if dx > 0.3 {
            targetAngle = -GameConfig.helicopterTiltAngle
        } else if dx < -0.3 {
            targetAngle = GameConfig.helicopterTiltAngle
        } else {
            targetAngle = 0
        }

        let lerpSpeed = GameConfig.helicopterTiltLerpSpeed * CGFloat(deltaTime)
        currentTiltAngle += (targetAngle - currentTiltAngle) * min(lerpSpeed, 1.0)

        if abs(currentTiltAngle) < 0.001 && targetAngle == 0 {
            currentTiltAngle = 0
        }

        bodyNode.zRotation = currentTiltAngle
    }

    // MARK: - Facing

    func setFacing(_ direction: FacingDirection) {
        guard direction != facing, transitionCooldown <= 0 else { return }
        guard direction == .left || direction == .right else { return }

        facing = direction
        updateVisual()
        transitionCooldown = 0.2
    }

    // MARK: - Firing visuals

    func setFiring(_ active: Bool) {
        guard active != isFiring, state != .destroyed else { return }
        isFiring = active
        updateVisual()
    }

    // MARK: - Combat

    func fire() -> Bullet? {
        guard state != .destroyed else { return nil }

        let halfW = bodyNode.size.width / 2
        let bulletOffset: CGPoint
        let bulletDirection: CGVector

        switch facing {
        case .right:
            let angle = currentTiltAngle
            bulletOffset = CGPoint(x: halfW + 5, y: 0)
            bulletDirection = CGVector(dx: cos(angle), dy: sin(angle))
        case .left:
            let angle = CGFloat.pi + currentTiltAngle
            bulletOffset = CGPoint(x: -(halfW + 5), y: 0)
            bulletDirection = CGVector(dx: cos(angle), dy: sin(angle))
        case .forward:
            bulletOffset = CGPoint(x: halfW + 5, y: 0)
            bulletDirection = CGVector(dx: 1, dy: 0)
        }

        let bullet = Bullet(owner: .player, direction: bulletDirection, speed: GameConfig.playerBulletSpeed)
        bullet.position = CGPoint(x: position.x + bulletOffset.x, y: position.y + bulletOffset.y)
        return bullet
    }

    func dropBomb() -> Bullet? {
        guard state != .destroyed, !isGrounded else { return nil }

        let xDrift: CGFloat
        switch facing {
        case .left:  xDrift = -0.25
        case .right: xDrift = 0.25
        case .forward: xDrift = 0
        }

        let bomb = Bullet(
            owner: .player,
            direction: CGVector(dx: xDrift, dy: -1),
            speed: GameConfig.playerBombSpeed,
            kind: .bomb
        )
        bomb.position = CGPoint(x: position.x, y: position.y - bodyNode.size.height / 2 - 10)
        return bomb
    }

    func takeDamage() -> Bool {
        guard !isInvulnerable, state != .destroyed else { return false }

        health -= 1
        isInvulnerable = true

        let flashRed = SKAction.sequence([
            SKAction.colorize(with: .red, colorBlendFactor: 0.8, duration: 0.05),
            SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.05)
        ])
        bodyNode.run(SKAction.repeat(flashRed, count: 5))

        run(SKAction.sequence([
            SKAction.wait(forDuration: 1.5),
            SKAction.run { [weak self] in self?.isInvulnerable = false }
        ]), withKey: "invulnerability")

        if health <= 0 {
            destroy()
            return true
        }
        return false
    }

    func repairToFull() -> Bool {
        guard state != .destroyed, health < maxHealth else { return false }
        health = maxHealth
        bodyNode.colorBlendFactor = 0
        bodyNode.alpha = 1.0
        bodyNode.removeAction(forKey: "repairFlash")
        return true
    }

    private func destroy() {
        state = .destroyed
        isFiring = false
        physicsBody?.categoryBitMask = PhysicsCategory.none
        physicsBody?.contactTestBitMask = PhysicsCategory.none

        let crashSize = CGSize(width: spriteSize.width * 1.3, height: spriteSize.height * 1.6)

        let showDamage0 = SKAction.run { [weak self] in
            guard let self else { return }
            self.bodyNode.texture = self.texDamaged[0]
            self.bodyNode.size = crashSize
            self.bodyNode.xScale = 1
        }
        let showDamage1 = SKAction.run { [weak self] in
            guard let self else { return }
            self.bodyNode.texture = self.texDamaged[1]
        }
        let showDamage2 = SKAction.run { [weak self] in
            guard let self else { return }
            self.bodyNode.texture = self.texDamaged[2]
        }

        let flash = SKSpriteNode(color: .orange, size: CGSize(width: 120, height: 120))
        flash.zPosition = -1
        addChild(flash)

        flash.run(SKAction.sequence([
            SKAction.scale(to: 2.0, duration: 0.3),
            SKAction.fadeOut(withDuration: 0.5),
            SKAction.removeFromParent()
        ]))

        bodyNode.zRotation = 0
        bodyNode.run(SKAction.sequence([
            showDamage0,
            SKAction.wait(forDuration: 0.4),
            showDamage1,
            SKAction.wait(forDuration: 0.5),
            showDamage2,
            SKAction.wait(forDuration: 0.6),
            SKAction.fadeOut(withDuration: 0.8)
        ]))
    }

    // MARK: - Landing / takeoff

    func land() {
        state = .grounded
        currentTiltAngle = 0
        bodyNode.zRotation = 0
    }

    func takeOff() {
        state = .flying
    }

    // MARK: - Passengers

    func loadPassenger() {
        if passengers < GameConfig.maxPassengers {
            passengers += 1
        }
    }

    func unloadAll() -> Int {
        let count = passengers
        passengers = 0
        return count
    }

    // MARK: - Reset

    func reset(at newPosition: CGPoint) {
        position = newPosition
        health = GameConfig.helicopterHealth
        passengers = 0
        state = .flying
        facing = .right
        isInvulnerable = false
        isFiring = false
        transitionCooldown = 0
        alpha = 1.0

        bodyNode.colorBlendFactor = 0
        bodyNode.alpha = 1.0
        bodyNode.zRotation = 0
        bodyNode.size = spriteSize
        bodyNode.removeAllActions()
        currentTiltAngle = 0
        updateVisual()

        removeAction(forKey: "invulnerability")
        setupPhysics()
    }
}
