import SpriteKit

/// Ground enemy that patrols between two x positions and lobs shells at the chopper.
/// `Boat` subclasses it for sea levels; the hooks marked "override point" are what it changes.
class Tank: SKNode {

    // MARK: - Sprite textures

    private let texLeftUp: SKTexture = {
        let t = SKTexture(imageNamed: "tank_left_up"); t.filteringMode = .nearest; return t
    }()
    private let texRightUp: SKTexture = {
        let t = SKTexture(imageNamed: "tank_right_up"); t.filteringMode = .nearest; return t
    }()
    private let texLeftLevel: SKTexture = {
        let t = SKTexture(imageNamed: "tank_left_level"); t.filteringMode = .nearest; return t
    }()
    private let texRightLevel: SKTexture = {
        let t = SKTexture(imageNamed: "tank_right_level"); t.filteringMode = .nearest; return t
    }()

    // MARK: - Visual nodes

    private var bodyNode: SKSpriteNode!

    /// Display size on screen
    let spriteSize = CGSize(width: 100, height: 45)

    // MARK: - Properties

    var health: Int = GameConfig.tankHealth
    var lastFireTime: TimeInterval = 0
    var movingRight: Bool = Bool.random()
    var patrolMinX: CGFloat = 0
    var patrolMaxX: CGFloat = GameConfig.worldWidth

    /// Track which texture is currently shown to avoid redundant swaps.
    private var currentTextureName: String = ""
    private var isTurretElevated = false

    // MARK: - Override points

    /// Patrol speed in points per second.
    var moveSpeed: CGFloat { GameConfig.tankSpeed }

    /// Y the unit sits at every frame.
    var restingY: CGFloat { GameConfig.groundLevel + spriteSize.height / 2 }

    /// Seconds between shots.
    var fireInterval: TimeInterval { GameConfig.tankFireInterval }

    /// Local position of the barrel tip for the current facing and aim.
    func muzzlePoint(toward helicopterPosition: CGPoint) -> CGPoint {
        CGPoint(
            x: movingRight ? spriteSize.width * 0.55 : -spriteSize.width * 0.55,
            y: spriteSize.height * 0.2
        )
    }

    // MARK: - Init

    init(at positionX: CGFloat) {
        super.init()
        position = CGPoint(x: positionX, y: restingY)
        buildVisual()
        setupPhysics()
        zPosition = 2
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Visual setup

    func buildVisual() {
        let startTex = movingRight ? texRightLevel : texLeftLevel
        bodyNode = SKSpriteNode(texture: startTex, size: spriteSize)
        bodyNode.name = "tankBody"
        addChild(bodyNode)
        currentTextureName = movingRight ? "rl" : "ll"
    }

    func setupPhysics() {
        let physSize = CGSize(width: spriteSize.width * 0.8, height: spriteSize.height * 0.7)
        let body = SKPhysicsBody(rectangleOf: physSize)
        body.isDynamic = true
        body.allowsRotation = false
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.tank
        body.contactTestBitMask = PhysicsCategory.playerBullet
        body.collisionBitMask = PhysicsCategory.ground
        physicsBody = body
    }

    // MARK: - Update

    func update(deltaTime: TimeInterval, helicopterPosition: CGPoint) {
        // Patrol movement
        let moveDir: CGFloat = movingRight ? 1.0 : -1.0
        position.x += moveDir * moveSpeed * CGFloat(deltaTime)

        // Reverse at patrol bounds
        if position.x >= patrolMaxX {
            position.x = patrolMaxX
            setMovingRight(false)
        } else if position.x <= patrolMinX {
            position.x = patrolMinX
            setMovingRight(true)
        }

        position.y = restingY

        aim(at: helicopterPosition)
    }

    /// Points the weapon at the chopper. Tanks pick a level or elevated barrel sprite.
    func aim(at helicopterPosition: CGPoint) {
        let dy = helicopterPosition.y - position.y
        let dx = abs(helicopterPosition.x - position.x)
        // Barrel elevated when helicopter is significantly above and not too far away
        let aimAngle = atan2(dy, max(dx, 1))
        let elevated = aimAngle > 0.35  // roughly 20 degrees
        isTurretElevated = elevated

        applyFacing(movingRight: movingRight, elevated: elevated)
    }

    private func setMovingRight(_ movingRight: Bool) {
        guard self.movingRight != movingRight else { return }
        self.movingRight = movingRight
        applyFacing(movingRight: movingRight, elevated: isTurretElevated)
    }

    /// Shows the unit facing `movingRight`, with the weapon raised when `elevated`.
    func applyFacing(movingRight: Bool, elevated: Bool) {
        let key: String
        let tex: SKTexture
        if movingRight {
            if elevated {
                key = "ru"; tex = texRightUp
            } else {
                key = "rl"; tex = texRightLevel
            }
        } else {
            if elevated {
                key = "lu"; tex = texLeftUp
            } else {
                key = "ll"; tex = texLeftLevel
            }
        }

        if key != currentTextureName {
            currentTextureName = key
            bodyNode.texture = tex
        }
    }

    // MARK: - Combat

    func fire(at currentTime: TimeInterval, toward helicopterPosition: CGPoint) -> Bullet? {
        guard currentTime - lastFireTime >= fireInterval else { return nil }

        lastFireTime = currentTime

        let barrelTip = muzzlePoint(toward: helicopterPosition)
        let muzzle = CGPoint(x: position.x + barrelTip.x, y: position.y + barrelTip.y)

        let dx = helicopterPosition.x - muzzle.x
        let dy = helicopterPosition.y - muzzle.y
        let length = sqrt(dx * dx + dy * dy)
        guard length > 0 else { return nil }

        // The shell arcs under its own gravity, so aim above the target by the drop it will
        // suffer over the straight-line flight time. A stationary target is still hit.
        let speed = GameConfig.tankBulletSpeed
        let flightTime = length / speed
        let drop = 0.5 * GameConfig.tankShellGravity * flightTime * flightTime
        let aimDy = dy + drop
        let aimLength = sqrt(dx * dx + aimDy * aimDy)
        let direction = CGVector(dx: dx / aimLength, dy: aimDy / aimLength)

        let shell = Bullet(owner: .enemy, direction: direction, speed: speed, kind: .shell)
        shell.position = muzzle

        // Muzzle flash at the barrel tip.
        let flash = Effects.fireball(radius: 16, duration: 0.22)
        flash.position = barrelTip
        flash.zPosition = 1
        addChild(flash)

        return shell
    }

    func takeDamage() -> Bool {
        health -= 1
        flashDamage()

        if health <= 0 {
            physicsBody?.categoryBitMask = PhysicsCategory.none
            physicsBody?.contactTestBitMask = PhysicsCategory.none
            explode()
            return true
        }
        return false
    }

    /// Brief white flash on a hit.
    func flashDamage() {
        let flash = SKAction.sequence([
            SKAction.colorize(with: .white, colorBlendFactor: 0.8, duration: 0.05),
            SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.05)
        ])
        bodyNode.run(SKAction.repeat(flash, count: 3))
    }

    /// Death: fireball, then the wreck fades. Physics is already disabled by the caller.
    func explode() {
        let explosion = Effects.fireball(radius: 95, duration: 0.55)
        explosion.zPosition = 10
        addChild(explosion)

        run(SKAction.sequence([
            SKAction.fadeOut(withDuration: 0.5),
            SKAction.removeFromParent()
        ]))
    }
}
