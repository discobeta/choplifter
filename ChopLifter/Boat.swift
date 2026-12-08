import SpriteKit

/// Gunboat for sea levels. Shares patrol, firing and damage logic with `Tank`; the differences
/// are a textured hull that bobs on the water, a deck gun that tracks the chopper, and a sinking
/// death instead of a burning wreck.
class Boat: Tank {

    // MARK: - Visual nodes

    /// Everything drawn for the boat, facing right. Flipped with `xScale` to face left.
    var hullRoot: SKNode!
    private var gunNode: SKNode!
    /// White copy of the hull outline that pulses on a hit. Subclasses set their own.
    var flashOverlay: SKShapeNode!
    /// Hull number; counter-flipped so it stays readable when the hull is mirrored.
    var numberLabel: SKLabelNode!

    /// Overall hull length, used for the physics body and the size of the sinking splash.
    var hullLength: CGFloat { 130 }

    /// Where the gun pivots, in `hullRoot` space, and how long the barrel is.
    private let gunPivot = CGPoint(x: 26, y: 9)
    private let barrelLength: CGFloat = 24
    /// Current barrel angle in `hullRoot` space (0 = level, positive = raised).
    private var gunAngle: CGFloat = 0.15

    // MARK: - Override points

    override var unit: EnemyUnit { .boat }
    override var moveSpeed: CGFloat { GameConfig.boatSpeed }
    override var fireInterval: TimeInterval { GameConfig.tankFireInterval }
    override var projectileKind: ProjectileKind { .shell }

    /// Waterline sits at local y = -10, so the hull rides with its bottom on the surface.
    override var restingY: CGFloat { GameConfig.groundLevel + 10 }

    override func muzzlePoint(toward helicopterPosition: CGPoint) -> CGPoint {
        let dir: CGFloat = movingRight ? 1 : -1
        return CGPoint(
            x: dir * (gunPivot.x + cos(gunAngle) * barrelLength),
            y: gunPivot.y + sin(gunAngle) * barrelLength + hullRoot.position.y
        )
    }

    // MARK: - Init

    override init(at positionX: CGFloat) {
        super.init(at: positionX)
        health = GameConfig.boatHealth
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Visual

    override func buildVisual() {
        hullRoot = SKNode(); addChild(hullRoot)
        let art = SKSpriteNode(imageNamed: "campaign_boat")
        art.size = CGSize(width: hullLength, height: hullLength / 2)
        art.position.y = art.size.height * 0.39 - 10
        hullRoot.addChild(art)
        gunNode = SKNode(); gunNode.position = gunPivot; hullRoot.addChild(gunNode)
        numberLabel = SKLabelNode(fontNamed: MenuStyle.monoFont)
        numberLabel.text = String(Int.random(in: 11...89)); numberLabel.fontSize = 7
        numberLabel.position = CGPoint(x: -32, y: 0); hullRoot.addChild(numberLabel)
        flashOverlay = SKShapeNode(rectOf: CGSize(width: hullLength * 0.8, height: 12), cornerRadius: 5)
        flashOverlay.fillColor = CampaignStyle.amber; flashOverlay.strokeColor = .clear
        flashOverlay.alpha = 0; flashOverlay.zPosition = 1; hullRoot.addChild(flashOverlay)
        let wake = SKSpriteNode(texture: BackgroundNode.radialGlowTexture(color: .white, diameter: 48), size: CGSize(width: 48, height: 6))
        wake.position = CGPoint(x: -hullLength / 2 - 10, y: -9); wake.alpha = 0.35; hullRoot.addChild(wake)
        wake.run(.repeatForever(.sequence([.scaleX(to: 1.3, duration: 0.6), .scaleX(to: 0.8, duration: 0.6)])))
        startBobbing(amplitude: 3, roll: 0.03, period: 0.9)
        applyFacing(movingRight: movingRight, elevated: false)
    }

    /// Rides the swell: a gentle heave and roll, repeated forever.
    func startBobbing(amplitude: CGFloat, roll: CGFloat, period: TimeInterval) {
        hullRoot.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: amplitude, duration: period).eased(),
                SKAction.rotate(toAngle: roll, duration: period).eased()
            ]),
            SKAction.group([
                SKAction.moveBy(x: 0, y: -amplitude, duration: period).eased(),
                SKAction.rotate(toAngle: -roll, duration: period).eased()
            ])
        ])), withKey: "bob")
    }

    override func setupPhysics() {
        let body = SKPhysicsBody(rectangleOf: CGSize(width: hullLength * 0.85, height: 30), center: CGPoint(x: 0, y: 6))
        body.isDynamic = true
        body.allowsRotation = false
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.tank
        body.contactTestBitMask = PhysicsCategory.playerBullet
        body.collisionBitMask = PhysicsCategory.none   // never shoved by the island shoreline
        physicsBody = body
    }

    // MARK: - Behaviour

    override func aim(at helicopterPosition: CGPoint) {
        // Angle in hull space: x flips with facing so the barrel sweeps the same way either side.
        let dir: CGFloat = movingRight ? 1 : -1
        let dx = (helicopterPosition.x - position.x) * dir
        let dy = helicopterPosition.y - position.y
        let target = max(-0.15, min(1.35, atan2(dy, max(dx, 40))))
        gunAngle += (target - gunAngle) * 0.15
        gunNode.zRotation = gunAngle
    }

    override func applyFacing(movingRight: Bool, elevated: Bool) {
        let dir: CGFloat = movingRight ? 1 : -1
        hullRoot.xScale = dir
        numberLabel.xScale = dir   // keep the hull number readable when the hull is mirrored
    }

    override func flashDamage() {
        flashOverlay.removeAllActions()
        flashOverlay.run(SKAction.repeat(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.8, duration: 0.05),
            SKAction.fadeAlpha(to: 0.0, duration: 0.05)
        ]), count: 3))
    }

    /// Fireball, then the boat rolls over and slips under with a splash.
    override func explode() {
        let explosion = Effects.fireball(radius: hullLength * 0.6, duration: 0.5)
        explosion.zPosition = 10
        explosion.position = CGPoint(x: 0, y: 10)
        addChild(explosion)

        let splash = Effects.splash(width: hullLength * 0.9, duration: 0.9)
        splash.position = CGPoint(x: 0, y: -10)
        splash.zPosition = 9
        addChild(splash)

        hullRoot.removeAllActions()
        let rollDirection: CGFloat = movingRight ? 1 : -1
        hullRoot.run(SKAction.group([
            SKAction.rotate(byAngle: rollDirection * 0.6, duration: 1.4).eased(),
            SKAction.moveBy(x: 0, y: -34, duration: 1.4).eased(),
            SKAction.sequence([SKAction.wait(forDuration: 0.5), SKAction.fadeOut(withDuration: 0.9)])
        ]))
        run(SKAction.sequence([
            SKAction.wait(forDuration: 1.5),
            SKAction.removeFromParent()
        ]))
    }
}

extension SKAction {
    func eased() -> SKAction {
        timingMode = .easeInEaseOut
        return self
    }
}
