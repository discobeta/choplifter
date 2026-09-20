import SpriteKit

/// Gunboat for sea levels. Shares patrol, firing and damage logic with `Tank`; the differences
/// are a drawn hull that bobs on the water, a deck gun that tracks the chopper, and a sinking
/// death instead of a burning wreck.
class Boat: Tank {

    // MARK: - Visual nodes

    /// Everything drawn for the boat, facing right. Flipped with `xScale` to face left.
    var hullRoot: SKNode!
    private var hullNode: SKShapeNode!
    private var cabinNode: SKShapeNode!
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

    override var moveSpeed: CGFloat { GameConfig.boatSpeed }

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
        hullRoot = SKNode()
        addChild(hullRoot)

        let steel = UIColor(red: 0.33, green: 0.36, blue: 0.40, alpha: 1.0)
        let steelDark = UIColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1.0)
        let steelLight = UIColor(red: 0.55, green: 0.58, blue: 0.62, alpha: 1.0)

        // Hull: squared stern on the left, raked bow to the right, bottom at the waterline.
        let hull = CGMutablePath()
        hull.move(to: CGPoint(x: -58, y: -10))
        hull.addLine(to: CGPoint(x: -60, y: 6))
        hull.addLine(to: CGPoint(x: 46, y: 6))
        hull.addLine(to: CGPoint(x: 66, y: 2))
        hull.addLine(to: CGPoint(x: 52, y: -10))
        hull.closeSubpath()
        hullNode = SKShapeNode(path: hull)
        hullNode.fillColor = steel
        hullNode.strokeColor = steelDark
        hullNode.lineWidth = 1.5
        hullRoot.addChild(hullNode)

        // Deck stripe and a red boot-topping line along the waterline.
        let deckStripe = SKSpriteNode(color: steelLight, size: CGSize(width: 104, height: 3))
        deckStripe.position = CGPoint(x: -6, y: 4)
        hullRoot.addChild(deckStripe)
        let bootTop = SKSpriteNode(color: UIColor(red: 0.6, green: 0.18, blue: 0.14, alpha: 1.0), size: CGSize(width: 106, height: 3))
        bootTop.position = CGPoint(x: -4, y: -7)
        hullRoot.addChild(bootTop)

        // Hull number.
        numberLabel = SKLabelNode(fontNamed: "Helvetica-Bold")
        numberLabel.text = String(Int.random(in: 11...89))
        numberLabel.fontSize = 8
        numberLabel.fontColor = UIColor(white: 0.9, alpha: 0.9)
        numberLabel.verticalAlignmentMode = .center
        numberLabel.position = CGPoint(x: 38, y: -2)
        hullRoot.addChild(numberLabel)

        // Cabin amidships with a row of windows and a small mast.
        let cabinPath = CGMutablePath()
        cabinPath.addRoundedRect(in: CGRect(x: -26, y: 6, width: 38, height: 16), cornerWidth: 3, cornerHeight: 3)
        cabinNode = SKShapeNode(path: cabinPath)
        cabinNode.fillColor = steelLight
        cabinNode.strokeColor = steelDark
        cabinNode.lineWidth = 1
        hullRoot.addChild(cabinNode)
        for i in 0..<3 {
            let window = SKSpriteNode(color: UIColor(red: 0.55, green: 0.85, blue: 0.95, alpha: 1.0), size: CGSize(width: 7, height: 5))
            window.position = CGPoint(x: -18 + CGFloat(i) * 11, y: 15)
            window.zPosition = 0.1
            hullRoot.addChild(window)
        }
        let mast = SKSpriteNode(color: steelDark, size: CGSize(width: 2, height: 16))
        mast.position = CGPoint(x: -14, y: 30)
        hullRoot.addChild(mast)
        let pennant = SKShapeNode(path: {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 0, y: 0))
            p.addLine(to: CGPoint(x: 10, y: -2))
            p.addLine(to: CGPoint(x: 0, y: -5))
            p.closeSubpath()
            return p
        }())
        pennant.fillColor = UIColor(red: 0.85, green: 0.15, blue: 0.15, alpha: 1.0)
        pennant.strokeColor = .clear
        pennant.position = CGPoint(x: -13, y: 38)
        hullRoot.addChild(pennant)
        pennant.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.scaleX(to: 0.7, duration: 0.25),
            SKAction.scaleX(to: 1.0, duration: 0.25)
        ])))

        // Deck gun forward: a mount, a rotating barrel and a shield.
        let mount = SKShapeNode(circleOfRadius: 6)
        mount.fillColor = steelDark
        mount.strokeColor = .clear
        mount.position = gunPivot
        hullRoot.addChild(mount)
        gunNode = SKNode()
        gunNode.position = gunPivot
        gunNode.zRotation = gunAngle
        hullRoot.addChild(gunNode)
        let barrel = SKSpriteNode(color: steelDark, size: CGSize(width: barrelLength, height: 4))
        barrel.anchorPoint = CGPoint(x: 0, y: 0.5)
        gunNode.addChild(barrel)
        let muzzleBrake = SKSpriteNode(color: steelLight, size: CGSize(width: 4, height: 6))
        muzzleBrake.position = CGPoint(x: barrelLength - 2, y: 0)
        gunNode.addChild(muzzleBrake)
        let shield = SKShapeNode(rectOf: CGSize(width: 8, height: 12), cornerRadius: 2)
        shield.fillColor = steel
        shield.strokeColor = steelDark
        shield.lineWidth = 1
        shield.position = CGPoint(x: gunPivot.x - 6, y: gunPivot.y + 3)
        shield.zPosition = 0.2
        hullRoot.addChild(shield)

        // Stern wake and bow spray.
        let wake = SKShapeNode(ellipseOf: CGSize(width: 44, height: 8))
        wake.fillColor = UIColor(white: 1.0, alpha: 0.6)
        wake.strokeColor = .clear
        wake.position = CGPoint(x: -76, y: -10)
        wake.zPosition = -0.1
        hullRoot.addChild(wake)
        wake.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.group([SKAction.scaleX(to: 0.7, duration: 0.3), SKAction.fadeAlpha(to: 0.35, duration: 0.3)]),
            SKAction.group([SKAction.scaleX(to: 1.0, duration: 0.3), SKAction.fadeAlpha(to: 0.6, duration: 0.3)])
        ])))
        let spray = SKShapeNode(ellipseOf: CGSize(width: 18, height: 6))
        spray.fillColor = UIColor(white: 1.0, alpha: 0.55)
        spray.strokeColor = .clear
        spray.position = CGPoint(x: 64, y: -8)
        spray.zPosition = -0.1
        hullRoot.addChild(spray)

        // White overlay used for the hit flash.
        flashOverlay = SKShapeNode(path: hull)
        flashOverlay.fillColor = .white
        flashOverlay.strokeColor = .clear
        flashOverlay.alpha = 0
        flashOverlay.zPosition = 0.5
        hullRoot.addChild(flashOverlay)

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
