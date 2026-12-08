import SpriteKit

/// Every surface enemy, for spawn caps and kill tallies.
enum EnemyUnit {
    case jeep, boat, flakGun, missileTruck
}

/// Jeep with a mounted machine gun. Keeps the shared ground-enemy type used by sea units.
/// `Boat` subclasses it for sea levels; the hooks marked "override point" are what it changes.
class Tank: SKNode {

    // MARK: - Visual nodes

    private var jeepVisual: JeepVisual?
    private var aimDeltaTime: TimeInterval = 1.0 / 60.0

    /// Display size on screen
    let spriteSize = CGSize(width: GameConfig.jeepVisualWidth, height: GameConfig.jeepVisualWidth * 1024 / 1536)

    // MARK: - Properties

    var health: Int = GameConfig.tankHealth
    var lastFireTime: TimeInterval = 0
    var movingRight: Bool = Bool.random()
    var patrolMinX: CGFloat = 0
    var patrolMaxX: CGFloat = GameConfig.worldWidth

    // MARK: - Override points

    var unit: EnemyUnit { .jeep }

    /// Patrol speed in points per second.
    var moveSpeed: CGFloat { GameConfig.tankSpeed }

    /// Y the unit sits at every frame.
    var restingY: CGFloat { GameConfig.groundLevel + spriteSize.height * (886.0 / 1024 - 0.5) }

    /// Seconds between shots.
    var fireInterval: TimeInterval { 0.8 }

    var projectileKind: ProjectileKind { .bullet }

    /// Local position of the barrel tip for the current facing and aim.
    func muzzlePoint(toward helicopterPosition: CGPoint) -> CGPoint {
        jeepVisual?.muzzlePoint(in: self) ?? .zero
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
        let visual = JeepVisual(size: spriteSize)
        jeepVisual = visual
        addChild(visual)
        applyFacing(movingRight: movingRight, elevated: false)
    }

    func setupPhysics() {
        let physSize = CGSize(width: spriteSize.width * 0.91, height: spriteSize.height * 0.61)
        let body = SKPhysicsBody(rectangleOf: physSize,
                                 center: CGPoint(x: 0, y: -spriteSize.height * 0.06))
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
        aimDeltaTime = deltaTime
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

    /// Sea units override aiming for their rotating deck guns.
    func aim(at helicopterPosition: CGPoint) {
        applyFacing(movingRight: movingRight, elevated: false)
        guard let jeepVisual else { return }
        let target = CGPoint(x: helicopterPosition.x - position.x,
                             y: helicopterPosition.y - position.y)
        jeepVisual.update(deltaTime: aimDeltaTime, target: target, speed: moveSpeed)
    }

    private func setMovingRight(_ movingRight: Bool) {
        guard self.movingRight != movingRight else { return }
        self.movingRight = movingRight
        applyFacing(movingRight: movingRight, elevated: false)
    }

    /// The jeep and its gunner are drawn facing left.
    func applyFacing(movingRight: Bool, elevated: Bool) {
        jeepVisual?.xScale = movingRight ? -1 : 1
    }

    // MARK: - Combat

    func fire(at currentTime: TimeInterval, toward helicopterPosition: CGPoint) -> Bullet? {
        guard currentTime - lastFireTime >= fireInterval else { return nil }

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
        let drop = projectileKind == .shell ? 0.5 * GameConfig.tankShellGravity * flightTime * flightTime : 0
        let aimDy = dy + drop
        let aimLength = sqrt(dx * dx + aimDy * aimDy)
        var direction = CGVector(dx: dx / aimLength, dy: aimDy / aimLength)
        if let jeepVisual {
            // Wait until the visible barrel has tracked the target. Bullets leave along it.
            let barrelDirection = jeepVisual.firingDirection(in: self)
            guard barrelDirection.dx * direction.dx + barrelDirection.dy * direction.dy > 0.99 else { return nil }
            direction = barrelDirection
        }
        lastFireTime = currentTime

        let shell = Bullet(owner: .enemy, direction: direction, speed: speed, kind: projectileKind)
        shell.position = muzzle

        // Muzzle flash at the barrel tip.
        if let jeepVisual {
            jeepVisual.fire()
        } else {
            let flash = Effects.fireball(radius: projectileKind == .bullet ? 7 : 16, duration: 0.12)
            flash.position = barrelTip
            flash.zPosition = 1
            addChild(flash)
        }

        return shell
    }

    func takeDamage() -> Bool {
        guard health > 0 else { return false }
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
        jeepVisual?.flashDamage()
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

/// Layered jeep artwork with a separate aiming mount, articulated arms and suspension.
/// Coordinates are authored facing left; the gunner can face independently of the driver.
private final class JeepVisual: SKNode {
    private static let chassisTexture = SKTexture(imageNamed: "campaign_jeep")
    private static let crewSheet = SKTexture(imageNamed: "campaign_jeep_crew")
    private static func crewTexture(_ rect: CGRect) -> SKTexture {
        let texture = SKTexture(rect: CGRect(x: rect.minX / 1536, y: 1 - rect.maxY / 1024,
                                             width: rect.width / 1536, height: rect.height / 1024),
                                in: crewSheet)
        texture.filteringMode = .linear
        return texture
    }
    private static let torsoTexture = crewTexture(CGRect(x: 80, y: 88, width: 420, height: 840))
    private static let weaponTexture = crewTexture(CGRect(x: 600, y: 450, width: 920, height: 240))

    private let suspension = SKNode()
    private let mount = SKNode()
    private let gun = SKNode()
    private let gunSlide = SKNode()
    private let torso: SKSpriteNode
    private let artScale: CGFloat
    private let muzzleFlash = SKShapeNode()
    private var materials: [SKSpriteNode] = []
    private var wheelHubs: [SKNode] = []
    private var travel: CGFloat = 0
    private var elevation: CGFloat = 0.12
    private var recoil: CGFloat = 0
    private let muzzle = CGPoint(x: (613.0 - 1370) * 32 / 920, y: 0)
    private let hip = CGPoint(x: 10, y: -12)

    private struct Arm {
        let outline: SKShapeNode
        let sleeve: SKShapeNode
        let highlight: SKShapeNode
        let hand: SKShapeNode
        let shoulder: CGPoint
        let grip: CGPoint
    }
    private var arms: [Arm] = []

    init(size: CGSize) {
        artScale = size.width / GameConfig.jeepArtworkWidth
        torso = SKSpriteNode(texture: Self.torsoTexture, size: CGSize(width: 12, height: 24))
        super.init()
        name = "jeepVisual"
        addChild(suspension)
        // Scale the entire authored rig together, including gunner, hands, gun and hubs.
        suspension.setScale(artScale)
        let artworkSize = CGSize(width: GameConfig.jeepArtworkWidth, height: GameConfig.jeepArtworkWidth * 1024 / 1536)
        let chassis = SKSpriteNode(texture: Self.chassisTexture, size: artworkSize)
        chassis.texture?.filteringMode = .linear
        chassis.name = "jeepBody"
        suspension.addChild(chassis)
        materials.append(chassis)

        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: (x / 1536 - 0.5) * artworkSize.width, y: (0.5 - y / 1024) * artworkSize.height)
        }
        // Animate the small hub details over the textured wheels, keeping their rugged tires.
        for x: CGFloat in [279, 1125] {
            let hub = SKNode()
            hub.position = point(x, 725)
            for index in 0..<6 {
                let angle = CGFloat(index) * .pi / 3
                let bolt = SKShapeNode(circleOfRadius: 0.38)
                bolt.fillColor = UIColor(red: 0.48, green: 0.47, blue: 0.32, alpha: 0.85)
                bolt.strokeColor = .clear
                bolt.position = CGPoint(x: cos(angle) * 4.7, y: sin(angle) * 4.7)
                hub.addChild(bolt)
            }
            suspension.addChild(hub)
            wheelHubs.append(hub)
        }

        mount.name = "jeepGunner"
        mount.position = point(1156, 341)
        suspension.addChild(mount)
        torso.name = "gunnerTorso"
        torso.anchorPoint = CGPoint(x: 0.5, y: 0)
        torso.position = hip
        torso.zPosition = 1
        mount.addChild(torso)
        materials.append(torso)

        gun.name = "jeepGun"
        gun.zPosition = 2
        mount.addChild(gun)
        gun.addChild(gunSlide)
        let weapon = SKSpriteNode(texture: Self.weaponTexture, size: CGSize(width: 32, height: 240 * 32 / 920))
        weapon.anchorPoint = CGPoint(x: (1370.0 - 600) / 920, y: 1 - (535.0 - 450) / 240)
        gunSlide.addChild(weapon)
        materials.append(weapon)

        addArm(shoulder: CGPoint(x: 10.5, y: 1), grip: CGPoint(x: 2, y: -1), behind: true)
        addArm(shoulder: CGPoint(x: 12.5, y: 0.5), grip: CGPoint(x: 4, y: -1.6), behind: false)

        let flash = CGMutablePath()
        flash.move(to: CGPoint(x: -8, y: 0))
        flash.addLine(to: CGPoint(x: -2, y: 1.1))
        flash.addLine(to: CGPoint(x: -3, y: 2.3))
        flash.addLine(to: CGPoint(x: 1, y: 0))
        flash.addLine(to: CGPoint(x: -3, y: -2.3))
        flash.addLine(to: CGPoint(x: -2, y: -1.1))
        flash.closeSubpath()
        muzzleFlash.path = flash
        muzzleFlash.fillColor = UIColor(red: 1, green: 0.86, blue: 0.48, alpha: 1)
        muzzleFlash.strokeColor = .orange
        muzzleFlash.lineWidth = 0.4
        muzzleFlash.glowWidth = 0.8
        muzzleFlash.position = muzzle
        muzzleFlash.alpha = 0
        gunSlide.addChild(muzzleFlash)
        gun.zRotation = -elevation
        poseCrew()
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func addArm(shoulder: CGPoint, grip: CGPoint, behind: Bool) {
        func line(width: CGFloat, color: UIColor, z: CGFloat) -> SKShapeNode {
            let node = SKShapeNode()
            node.strokeColor = color; node.lineWidth = width
            node.lineCap = .round; node.lineJoin = .round
            node.zPosition = z
            mount.addChild(node)
            return node
        }
        let z: CGFloat = behind ? 0 : 3
        let outline = line(width: 3.5, color: UIColor(red: 0.15, green: 0.16, blue: 0.11, alpha: 1), z: z)
        let sleeve = line(width: 2.7, color: UIColor(red: 0.31, green: 0.33, blue: 0.23, alpha: 1), z: z + 0.1)
        let highlight = line(width: 0.6, color: UIColor(red: 0.49, green: 0.49, blue: 0.34, alpha: 0.75), z: z + 0.2)
        let hand = SKShapeNode(ellipseOf: CGSize(width: 2, height: 2.3))
        hand.fillColor = UIColor(red: 0.49, green: 0.40, blue: 0.27, alpha: 1)
        hand.strokeColor = UIColor(red: 0.22, green: 0.20, blue: 0.15, alpha: 1)
        hand.lineWidth = 0.4; hand.zPosition = z + 0.3
        mount.addChild(hand)
        arms.append(Arm(outline: outline, sleeve: sleeve, highlight: highlight, hand: hand,
                        shoulder: shoulder, grip: grip))
    }

    func update(deltaTime: TimeInterval, target: CGPoint, speed: CGFloat) {
        guard let parent else { return }
        let dt = CGFloat(max(0, deltaTime))
        travel += speed * dt / artScale
        suspension.position.y = sin(travel / 9) * 0.28 * artScale
        suspension.zRotation = sin(travel / 17) * 0.003
        wheelHubs.forEach { $0.zRotation = travel / 16 }

        let local = suspension.convert(target, from: parent)
        let dx = local.x - mount.position.x
        let dy = local.y - mount.position.y
        // Hysteresis avoids left/right chatter when the helicopter passes overhead.
        if abs(dx) > 12 { mount.xScale = dx < 0 ? 1 : -1 }
        let desired = max(-0.08, min(.pi / 2 - 0.03, atan2(dy, max(abs(dx), 1))))
        elevation += (desired - elevation) * (1 - exp(-8 * dt))
        gun.zRotation = -elevation
        recoil *= exp(-22 * dt)
        gunSlide.position.x = recoil
        torso.position.x = hip.x + recoil * 0.25
        torso.zRotation = -recoil * 0.025
        poseCrew()
    }

    private func poseCrew() {
        for arm in arms {
            let hand = gunSlide.convert(arm.grip, to: mount)
            let shoulder = torso.convert(CGPoint(x: arm.shoulder.x - hip.x,
                                                y: arm.shoulder.y - hip.y), to: mount)
            let dx = hand.x - shoulder.x
            let dy = hand.y - shoulder.y
            let distance = max(hypot(dx, dy), 0.001)
            let bend = sqrt(max(0, 8 * 8 - distance * distance / 4))
            let elbow = CGPoint(x: (shoulder.x + hand.x) / 2 - dy / distance * bend,
                                y: (shoulder.y + hand.y) / 2 + dx / distance * bend)
            let path = CGMutablePath()
            path.move(to: shoulder); path.addLine(to: elbow); path.addLine(to: hand)
            arm.outline.path = path; arm.sleeve.path = path; arm.highlight.path = path
            arm.hand.position = hand
        }
    }

    func muzzlePoint(in node: SKNode) -> CGPoint { gunSlide.convert(muzzle, to: node) }

    func firingDirection(in node: SKNode) -> CGVector {
        let tip = muzzlePoint(in: node)
        let origin = gunSlide.convert(CGPoint.zero, to: node)
        let distance = max(hypot(tip.x - origin.x, tip.y - origin.y), 0.001)
        return CGVector(dx: (tip.x - origin.x) / distance, dy: (tip.y - origin.y) / distance)
    }

    func fire() {
        recoil = 1.1
        gunSlide.position.x = recoil
        poseCrew()
        muzzleFlash.removeAction(forKey: "flash")
        muzzleFlash.alpha = 1
        muzzleFlash.run(.fadeOut(withDuration: 0.065), withKey: "flash")
    }

    func flashDamage() {
        for sprite in materials {
            sprite.run(.repeat(.sequence([
                .colorize(with: .white, colorBlendFactor: 0.65, duration: 0.045),
                .colorize(withColorBlendFactor: 0, duration: 0.08)
            ]), count: 2), withKey: "damage")
        }
    }
}
