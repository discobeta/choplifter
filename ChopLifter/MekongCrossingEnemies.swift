import SpriteKit

// Enemies introduced in the Mekong Crossing chapter (missions 11-20).
// Air units build on `Jet`, ground units on `Tank`, so spawning, base defence, contacts and
// cleanup treat them like the originals.

// MARK: - Artwork

/// Vector artwork drawn once into textures. Everything faces left, like the jet and jeep art.
enum EnemyArt {
    private static let steel = UIColor(red: 0.27, green: 0.30, blue: 0.31, alpha: 1)
    private static let steelDark = UIColor(red: 0.13, green: 0.15, blue: 0.16, alpha: 1)
    private static let steelLight = UIColor(red: 0.47, green: 0.51, blue: 0.50, alpha: 1)
    private static let olive = UIColor(red: 0.29, green: 0.33, blue: 0.22, alpha: 1)
    private static let oliveDark = UIColor(red: 0.16, green: 0.19, blue: 0.13, alpha: 1)
    private static let oliveLight = UIColor(red: 0.45, green: 0.49, blue: 0.33, alpha: 1)

    private static func texture(_ size: CGSize, _ draw: @escaping (CGContext) -> Void) -> SKTexture {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: size, format: format).image { draw($0.cgContext) }
        return SKTexture(image: image)
    }

    private static func polygon(_ context: CGContext, _ points: [(CGFloat, CGFloat)], _ color: UIColor) {
        guard let first = points.first else { return }
        context.beginPath()
        context.move(to: CGPoint(x: first.0, y: first.1))
        for point in points.dropFirst() { context.addLine(to: CGPoint(x: point.0, y: point.1)) }
        context.closePath()
        context.setFillColor(color.cgColor)
        context.fillPath()
    }

    private static func ellipse(_ context: CGContext, _ rect: CGRect, _ color: UIColor) {
        context.setFillColor(color.cgColor)
        context.fillEllipse(in: rect)
    }

    private static func box(_ context: CGContext, _ rect: CGRect, _ color: UIColor, radius: CGFloat = 0) {
        context.setFillColor(color.cgColor)
        context.addPath(UIBezierPath(roundedRect: rect, cornerRadius: radius).cgPath)
        context.fillPath()
    }

    static let droneSize = CGSize(width: 76, height: 36)
    /// Twin-rotor attack drone: rotor discs, sensor eye and a slung gun.
    static let drone = texture(droneSize) { c in
        for x: CGFloat in [14, 62] {
            ellipse(c, CGRect(x: x - 14, y: 3, width: 28, height: 6), UIColor(white: 0.85, alpha: 0.35))
            box(c, CGRect(x: x - 1.5, y: 6, width: 3, height: 9), steelDark)
        }
        box(c, CGRect(x: 10, y: 13, width: 56, height: 5), steelDark, radius: 2)
        polygon(c, [(22, 14), (52, 12), (58, 20), (50, 28), (26, 28), (18, 21)], steel)
        polygon(c, [(24, 15), (50, 13.5), (53, 17), (22, 18)], steelLight)
        ellipse(c, CGRect(x: 21, y: 18, width: 9, height: 9), steelDark)
        ellipse(c, CGRect(x: 23, y: 20, width: 5, height: 5), UIColor(red: 1, green: 0.25, blue: 0.15, alpha: 1))
        box(c, CGRect(x: 12, y: 28, width: 24, height: 3), steelDark, radius: 1)
        box(c, CGRect(x: 34, y: 27, width: 10, height: 6), steelDark, radius: 2)
        box(c, CGRect(x: 44, y: 21, width: 8, height: 2), CampaignStyle.amber)
    }

    static let bomberSize = CGSize(width: 250, height: 84)
    /// Heavy four-engine bomber in profile, nose to the left.
    static let bomber = texture(bomberSize) { c in
        polygon(c, [(214, 40), (244, 4), (232, 4), (192, 36)], oliveDark)                 // tail fin
        polygon(c, [(6, 44), (24, 34), (70, 30), (200, 34), (246, 40), (236, 48), (120, 58), (40, 56), (14, 50)], olive)
        polygon(c, [(24, 34), (70, 30), (200, 34), (246, 40), (200, 39), (60, 37), (20, 40)], oliveLight)
        polygon(c, [(40, 56), (120, 58), (236, 48), (190, 52), (120, 62), (56, 60)], oliveDark)
        polygon(c, [(20, 36), (42, 31), (54, 36), (26, 41)], UIColor(red: 0.62, green: 0.78, blue: 0.82, alpha: 1))   // cockpit
        polygon(c, [(92, 46), (150, 44), (188, 62), (128, 60)], oliveDark)                // wing
        for x: CGFloat in [108, 150] {
            box(c, CGRect(x: x, y: 52, width: 30, height: 11), steelDark, radius: 5)
            ellipse(c, CGRect(x: x - 4, y: 47, width: 5, height: 21), UIColor(white: 0.9, alpha: 0.4))
        }
        polygon(c, [(206, 42), (246, 40), (248, 44), (214, 47)], oliveDark)               // tailplane
        box(c, CGRect(x: 74, y: 43, width: 12, height: 3), CampaignStyle.amber)
        box(c, CGRect(x: 84, y: 56, width: 40, height: 4), steelDark, radius: 2)          // bomb bay
    }

    static let flakBaseSize = CGSize(width: 96, height: 44)
    /// Sandbagged emplacement with a gun shield; the barrels are a separate node.
    static let flakBase = texture(flakBaseSize) { c in
        box(c, CGRect(x: 30, y: 12, width: 36, height: 22), steel, radius: 4)
        box(c, CGRect(x: 34, y: 15, width: 28, height: 5), steelLight, radius: 2)
        let bag = UIColor(red: 0.56, green: 0.50, blue: 0.37, alpha: 1)
        let bagDark = UIColor(red: 0.38, green: 0.33, blue: 0.23, alpha: 1)
        for (row, count) in [(0, 6), (1, 5)] {
            for index in 0..<count {
                let x = 6 + CGFloat(index) * 14.5 + CGFloat(row) * 7
                let y = 32 - CGFloat(row) * 8
                box(c, CGRect(x: x, y: y, width: 15, height: 9), bagDark, radius: 4)
                box(c, CGRect(x: x + 1, y: y + 1, width: 13, height: 6), bag, radius: 3)
            }
        }
    }

    static let flakBarrelSize = CGSize(width: 54, height: 12)
    /// Twin barrels pointing along +x from a breech at the left edge.
    static let flakBarrel = texture(flakBarrelSize) { c in
        box(c, CGRect(x: 0, y: 1, width: 16, height: 10), steelDark, radius: 2)
        for y: CGFloat in [2, 7.5] {
            box(c, CGRect(x: 12, y: y, width: 40, height: 2.6), steelDark, radius: 1)
            box(c, CGRect(x: 47, y: y - 0.7, width: 6, height: 4), steel, radius: 1)
        }
    }

    static let truckSize = CGSize(width: 140, height: 56)
    /// Six-wheel launcher truck, cab to the left. The missile rack is a separate node.
    static let truck = texture(truckSize) { c in
        box(c, CGRect(x: 44, y: 26, width: 92, height: 12), oliveDark, radius: 2)          // bed
        polygon(c, [(6, 38), (10, 20), (22, 10), (42, 10), (42, 38)], olive)              // cab
        polygon(c, [(13, 21), (23, 13), (38, 13), (38, 23)], UIColor(red: 0.58, green: 0.72, blue: 0.74, alpha: 1))
        box(c, CGRect(x: 4, y: 34, width: 40, height: 6), oliveDark, radius: 2)
        box(c, CGRect(x: 48, y: 18, width: 30, height: 9), olive, radius: 2)
        box(c, CGRect(x: 50, y: 20, width: 26, height: 2.5), oliveLight, radius: 1)
        for x: CGFloat in [20, 84, 114] {
            ellipse(c, CGRect(x: x - 11, y: 33, width: 22, height: 22), UIColor(white: 0.08, alpha: 1))
            ellipse(c, CGRect(x: x - 5, y: 39, width: 10, height: 10), steel)
        }
        box(c, CGRect(x: 96, y: 22, width: 10, height: 6), steelDark, radius: 1)           // rack pivot
    }

    static let rackSize = CGSize(width: 70, height: 18)
    /// Two launch rails pointing along +x from a pivot at the left edge.
    static let rack = texture(rackSize) { c in
        box(c, CGRect(x: 0, y: 6, width: 64, height: 6), steelDark, radius: 2)
        for y: CGFloat in [1, 12] {
            box(c, CGRect(x: 8, y: y, width: 50, height: 5), UIColor(white: 0.88, alpha: 1), radius: 2)
            polygon(c, [(58, y), (68, y + 2.5), (58, y + 5)], UIColor(red: 0.85, green: 0.2, blue: 0.15, alpha: 1))
            polygon(c, [(8, y - 1), (14, y + 2.5), (8, y + 6)], steel)
        }
    }

    static let missileSize = CGSize(width: 34, height: 10)
    /// Guided rocket pointing along +x with a flame at the tail.
    static let missile = texture(missileSize) { c in
        polygon(c, [(0, 5), (9, 2.5), (9, 7.5)], UIColor(red: 1, green: 0.62, blue: 0.2, alpha: 0.95))
        polygon(c, [(8, 0), (15, 3), (15, 7), (8, 10)], steel)
        box(c, CGRect(x: 9, y: 2.5, width: 18, height: 5), UIColor(white: 0.9, alpha: 1), radius: 1.5)
        polygon(c, [(26, 2.5), (34, 5), (26, 7.5)], UIColor(red: 0.85, green: 0.2, blue: 0.15, alpha: 1))
    }

    static let smoke = BackgroundNode.radialGlowTexture(color: UIColor(white: 0.22, alpha: 1), diameter: 48)
}

// MARK: - Drone

/// Small rotor drone that closes on the helicopter, holds station beside it and snipes.
/// One hit kills it, and it sits level with the chopper, so turning to face it is the answer.
/// It holds fire while the chopper is on or near the ground.
final class Drone: Jet {
    private var side: CGFloat
    private var clock = TimeInterval.random(in: 0...6)

    init(at start: CGPoint) {
        side = Bool.random() ? 1 : -1
        super.init(flyingRight: false, atY: start.y)
        position = start
        flySpeed = GameConfig.droneSpeed
        fireCooldown = 1.5
        name = "drone"
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func buildVisual() {
        bodyNode = SKSpriteNode(texture: EnemyArt.drone, size: CGSize(width: EnemyArt.droneSize.width * 1.25, height: EnemyArt.droneSize.height * 1.25))
        addChild(bodyNode)
    }

    override func setupPhysics() {
        let body = SKPhysicsBody(rectangleOf: CGSize(width: 72, height: 32))
        body.isDynamic = true
        body.allowsRotation = false
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.jet
        body.contactTestBitMask = PhysicsCategory.playerBullet
        body.collisionBitMask = PhysicsCategory.none
        physicsBody = body
    }

    override func update(deltaTime: TimeInterval) {
        guard !isCrashing, !isDestroyed else { return }
        fireCooldown = max(-deltaTime, fireCooldown - deltaTime)
        clock += deltaTime
        let dt = CGFloat(deltaTime)
        guard let target = targetPosition else {
            // Nothing to hunt: idle in place.
            position.y += CGFloat(sin(clock * 2)) * 12 * dt
            return
        }
        // Stay on whichever side it is already on unless the chopper flies well past it.
        if abs(position.x - target.x) > 140 { side = position.x > target.x ? 1 : -1 }
        let floor = GameConfig.groundLevel + 170
        let hover = CGPoint(
            x: target.x + side * GameConfig.droneStandoff,
            y: max(floor, min(GameConfig.sceneSize.height - 150, target.y + 20 + CGFloat(sin(clock * 1.4)) * 55))
        )
        let dx = hover.x - position.x, dy = hover.y - position.y
        let distance = hypot(dx, dy)
        if distance > 1 {
            let step = min(distance, flySpeed * dt)
            position.x += dx / distance * step
            position.y += dy / distance * step
        }
        bodyNode.xScale = target.x > position.x ? -1 : 1
        bodyNode.zRotation = max(-0.25, min(0.25, -dx / 900))
    }

    override func attack(target: CGPoint) -> [Bullet] {
        // Like the ground guns, a drone cannot be answered from the ground, so it holds fire
        // on a chopper that is landing or loading.
        guard target.y > GameConfig.groundLevel + GameConfig.groundGunMinimumTargetHeight,
              hypot(target.x - position.x, target.y - position.y) < 650,
              let shot = fire(toward: target) else { return [] }
        fireCooldown += GameConfig.droneFireInterval - GameConfig.jetFireInterval
        return [shot]
    }
}

// MARK: - Bomber

/// Slow, armoured aircraft that crosses the map high up and lays a string of bombs on whatever
/// is beneath it. It carries no guns: stay out from under it, or climb and shoot it down.
final class Bomber: Jet {

    override init(flyingRight: Bool, atY: CGFloat) {
        super.init(flyingRight: flyingRight, atY: atY)
        health = GameConfig.bomberHealth
        flySpeed = GameConfig.bomberSpeed
        name = "bomber"
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func buildVisual() {
        bodyNode = SKSpriteNode(texture: EnemyArt.bomber, size: EnemyArt.bomberSize)
        bodyNode.xScale = flyingRight ? -1 : 1
        addChild(bodyNode)
    }

    override func setupPhysics() {
        let body = SKPhysicsBody(rectangleOf: CGSize(width: 210, height: 34))
        body.isDynamic = true
        body.allowsRotation = false
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.jet
        body.contactTestBitMask = PhysicsCategory.playerBullet
        body.collisionBitMask = PhysicsCategory.none
        physicsBody = body
    }

    override func attack(target: CGPoint) -> [Bullet] {
        guard !isCrashing, !isDestroyed, fireCooldown <= 0,
              abs(position.x - target.x) < 420, position.y > target.y + 80 else { return [] }
        fireCooldown += GameConfig.bomberDropInterval
        let drift: CGFloat = flyingRight ? 0.3 : -0.3
        let bomb = Bullet(owner: .enemy, direction: CGVector(dx: drift, dy: -1), speed: 230)
        bomb.setScale(1.9)
        bomb.position = CGPoint(x: position.x, y: position.y - 26)
        // Burns out before it reaches people on the ground.
        bomb.run(.sequence([.wait(forDuration: 2.3), .removeFromParent()]))
        return [bomb]
    }
}

// MARK: - Flak gun

/// Fixed anti-aircraft emplacement. Its shells burst into fragments at the helicopter's
/// altitude, punishing a hover. It cannot depress its barrels at a chopper near the ground.
final class FlakGun: Tank {
    private let barrel = SKSpriteNode(texture: EnemyArt.flakBarrel, size: EnemyArt.flakBarrelSize)
    private var base: SKSpriteNode!
    private var elevation: CGFloat = .pi / 2
    private let pivot = CGPoint(x: 0, y: 6)

    override var unit: EnemyUnit { .flakGun }
    override var moveSpeed: CGFloat { 0 }
    override var restingY: CGFloat { GameConfig.groundLevel + EnemyArt.flakBaseSize.height / 2 - 4 }
    override var fireInterval: TimeInterval { GameConfig.flakFireInterval }

    override init(at positionX: CGFloat) {
        super.init(at: positionX)
        health = GameConfig.flakHealth
        patrolMinX = positionX
        patrolMaxX = positionX
        name = "flakGun"
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func buildVisual() {
        barrel.anchorPoint = CGPoint(x: 0.12, y: 0.5)
        barrel.position = pivot
        barrel.zRotation = elevation
        addChild(barrel)
        base = SKSpriteNode(texture: EnemyArt.flakBase, size: EnemyArt.flakBaseSize)
        base.zPosition = 1
        addChild(base)
    }

    override func setupPhysics() {
        let body = SKPhysicsBody(rectangleOf: CGSize(width: 78, height: 30), center: CGPoint(x: 0, y: -4))
        body.isDynamic = true
        body.allowsRotation = false
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.tank
        body.contactTestBitMask = PhysicsCategory.playerBullet
        body.collisionBitMask = PhysicsCategory.none
        physicsBody = body
    }

    override func applyFacing(movingRight: Bool, elevated: Bool) {}

    override func aim(at helicopterPosition: CGPoint) {
        let desired = atan2(helicopterPosition.y - position.y - pivot.y, helicopterPosition.x - position.x)
        let clamped = max(0.3, min(.pi - 0.3, desired < -.pi / 2 ? .pi : max(0, desired)))
        elevation += (clamped - elevation) * 0.1
        barrel.zRotation = elevation
    }

    private var muzzle: CGPoint {
        let reach = EnemyArt.flakBarrelSize.width * 0.88
        return CGPoint(x: pivot.x + cos(elevation) * reach, y: pivot.y + sin(elevation) * reach)
    }

    override func muzzlePoint(toward helicopterPosition: CGPoint) -> CGPoint { muzzle }

    override func fire(at currentTime: TimeInterval, toward helicopterPosition: CGPoint) -> Bullet? {
        guard currentTime - lastFireTime >= fireInterval,
              helicopterPosition.y > GameConfig.groundLevel + GameConfig.groundGunMinimumTargetHeight else { return nil }
        let origin = CGPoint(x: position.x + muzzle.x, y: position.y + muzzle.y)
        guard hypot(helicopterPosition.x - origin.x, helicopterPosition.y - origin.y) < GameConfig.flakRange else { return nil }
        lastFireTime = currentTime
        let flash = Effects.fireball(radius: 14, duration: 0.14)
        flash.position = muzzle
        flash.zPosition = 2
        addChild(flash)
        barrel.run(.sequence([.scaleX(to: 0.8, duration: 0.04), .scaleX(to: 1, duration: 0.18)]))
        return FlakShell(from: origin, toward: helicopterPosition)
    }

    override func flashDamage() {
        for sprite in [base!, barrel] {
            sprite.run(.sequence([.colorize(with: .white, colorBlendFactor: 0.75, duration: 0.045),
                                  .colorize(withColorBlendFactor: 0, duration: 0.1)]), withKey: "damage")
        }
    }
}

/// Fused shell: flies to where the helicopter was, then bursts into a ring of fragments.
final class FlakShell: Bullet {
    private(set) var fuse: TimeInterval = 0

    init(from origin: CGPoint, toward target: CGPoint) {
        let dx = target.x - origin.x, dy = target.y - origin.y
        let distance = max(1, hypot(dx, dy))
        super.init(owner: .enemy, direction: CGVector(dx: dx, dy: dy), speed: GameConfig.flakShellSpeed)
        position = origin
        setScale(1.5)
        fuse = min(2.4, max(0.35, TimeInterval(distance / GameConfig.flakShellSpeed)))
        run(.sequence([.wait(forDuration: fuse), .run { [weak self] in self?.burst() }]), withKey: "fuse")
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Replaces the shell with a smoke puff and fragments. Returns the fragments it released.
    @discardableResult
    func burst() -> [Bullet] {
        guard let parent else { return [] }
        let puff = SKSpriteNode(texture: EnemyArt.smoke, size: CGSize(width: 46, height: 46))
        puff.position = position
        puff.zPosition = zPosition - 0.1
        puff.alpha = 0.9
        parent.addChild(puff)
        puff.run(.sequence([.group([.scale(to: 2.6, duration: 0.9), .fadeOut(withDuration: 0.9)]), .removeFromParent()]))
        let flash = Effects.fireball(radius: 22, duration: 0.2)
        flash.position = position
        flash.zPosition = zPosition
        parent.addChild(flash)

        var fragments: [Bullet] = []
        let offset = CGFloat.random(in: 0...(.pi / 4))
        for index in 0..<GameConfig.flakFragments {
            let angle = offset + CGFloat(index) * 2 * .pi / CGFloat(GameConfig.flakFragments)
            let fragment = Bullet(owner: .enemy, direction: CGVector(dx: cos(angle), dy: sin(angle)), speed: 240)
            fragment.position = position
            fragment.run(.sequence([.wait(forDuration: 0.45), .removeFromParent()]))
            parent.addChild(fragment)
            fragments.append(fragment)
        }
        removeFromParent()
        return fragments
    }
}

// MARK: - Missile truck

/// Slow launcher truck. Its rockets steer toward the helicopter but turn wide and fly slower
/// than the chopper, so breaking away or boosting leaves them to burn out.
final class MissileTruck: Tank {
    private var body: SKSpriteNode!
    private let rack = SKSpriteNode(texture: EnemyArt.rack, size: EnemyArt.rackSize)
    private var elevation: CGFloat = 0.6
    private var aimingRight = false
    private let pivot = CGPoint(x: 31, y: 3)

    override var unit: EnemyUnit { .missileTruck }
    override var moveSpeed: CGFloat { GameConfig.missileTruckSpeed }
    override var restingY: CGFloat { GameConfig.groundLevel + EnemyArt.truckSize.height / 2 - 2 }
    override var fireInterval: TimeInterval { GameConfig.missileFireInterval }

    override init(at positionX: CGFloat) {
        super.init(at: positionX)
        health = GameConfig.missileTruckHealth
        name = "missileTruck"
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func buildVisual() {
        body = SKSpriteNode(texture: EnemyArt.truck, size: EnemyArt.truckSize)
        addChild(body)
        rack.anchorPoint = CGPoint(x: 0.06, y: 0.5)
        rack.zPosition = 1
        addChild(rack)
        applyFacing(movingRight: movingRight, elevated: false)
    }

    override func setupPhysics() {
        let physics = SKPhysicsBody(rectangleOf: CGSize(width: 126, height: 36), center: CGPoint(x: 0, y: -6))
        physics.isDynamic = true
        physics.allowsRotation = false
        physics.affectedByGravity = false
        physics.categoryBitMask = PhysicsCategory.tank
        physics.contactTestBitMask = PhysicsCategory.playerBullet
        physics.collisionBitMask = PhysicsCategory.none
        physicsBody = physics
    }

    /// The truck art faces left; the rack rides on the bed behind the cab.
    override func applyFacing(movingRight: Bool, elevated: Bool) {
        guard body != nil else { return }
        body.xScale = movingRight ? -1 : 1
        rack.position = CGPoint(x: movingRight ? -pivot.x : pivot.x, y: pivot.y)
        poseRack()
    }

    private func poseRack() {
        rack.zRotation = aimingRight ? elevation : .pi - elevation
        rack.yScale = aimingRight ? 1 : -1
    }

    override func aim(at helicopterPosition: CGPoint) {
        let dx = helicopterPosition.x - position.x - rack.position.x
        if abs(dx) > 30 { aimingRight = dx > 0 }
        let desired = max(0.35, min(1.2, atan2(helicopterPosition.y - position.y, abs(dx))))
        elevation += (desired - elevation) * 0.08
        applyFacing(movingRight: movingRight, elevated: false)
    }

    private var launchDirection: CGVector {
        CGVector(dx: (aimingRight ? 1 : -1) * cos(elevation), dy: sin(elevation))
    }

    override func muzzlePoint(toward helicopterPosition: CGPoint) -> CGPoint {
        let reach = EnemyArt.rackSize.width * 0.9
        return CGPoint(x: rack.position.x + launchDirection.dx * reach, y: rack.position.y + launchDirection.dy * reach)
    }

    override func fire(at currentTime: TimeInterval, toward helicopterPosition: CGPoint) -> Bullet? {
        guard currentTime - lastFireTime >= fireInterval,
              helicopterPosition.y > GameConfig.groundLevel + GameConfig.groundGunMinimumTargetHeight else { return nil }
        let tip = muzzlePoint(toward: helicopterPosition)
        let origin = CGPoint(x: position.x + tip.x, y: position.y + tip.y)
        let distance = hypot(helicopterPosition.x - origin.x, helicopterPosition.y - origin.y)
        guard distance < GameConfig.missileRange, distance > 220 else { return nil }
        lastFireTime = currentTime
        let flash = Effects.fireball(radius: 16, duration: 0.2)
        flash.position = tip
        flash.zPosition = 2
        addChild(flash)
        let missile = HomingMissile(heading: launchDirection)
        missile.position = origin
        return missile
    }

    override func flashDamage() {
        for sprite in [body!, rack] {
            sprite.run(.sequence([.colorize(with: .white, colorBlendFactor: 0.75, duration: 0.045),
                                  .colorize(withColorBlendFactor: 0, duration: 0.1)]), withKey: "damage")
        }
    }
}

/// Guided rocket. Turns toward `targetProvider` at a limited rate for its three-second burn.
final class HomingMissile: Bullet {
    /// Returns the helicopter's position while it can be tracked.
    var targetProvider: (() -> CGPoint?)?

    init(heading: CGVector) {
        super.init(owner: .enemy, direction: heading, speed: GameConfig.homingMissileSpeed)
        let rotation = visualNode.zRotation
        visualNode.removeFromParent()
        let art = SKSpriteNode(texture: EnemyArt.missile, size: EnemyArt.missileSize)
        art.zRotation = rotation
        visualNode = art
        addChild(art)
        var lastElapsed: CGFloat = 0
        run(.customAction(withDuration: 3.0) { [weak self] _, elapsed in
            let dt = max(0, elapsed - lastElapsed)
            lastElapsed = elapsed
            self?.steer(deltaTime: dt)
        }, withKey: "guidance")
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// One guidance step: rotate the velocity toward the target by at most the turn rate.
    func steer(deltaTime: CGFloat) {
        guard let body = physicsBody else { return }
        var heading = atan2(body.velocity.dy, body.velocity.dx)
        if let target = targetProvider?() {
            let desired = atan2(target.y - position.y, target.x - position.x)
            let difference = atan2(sin(desired - heading), cos(desired - heading))
            let limit = GameConfig.homingMissileTurnRate * deltaTime
            heading += max(-limit, min(limit, difference))
        }
        body.velocity = CGVector(dx: cos(heading) * GameConfig.homingMissileSpeed,
                                 dy: sin(heading) * GameConfig.homingMissileSpeed)
        visualNode.zRotation = heading
    }
}
