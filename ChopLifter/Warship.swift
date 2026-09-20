import SpriteKit

/// Destroyer-sized warship for the storm finale. Twice the length of a gunboat, far tougher,
/// and armed with two turrets that fire in turn so shells arrive at a steady rhythm.
class Warship: Boat {

    private struct Turret {
        let pivot: CGPoint
        let node: SKNode
        var angle: CGFloat
    }

    private var turrets: [Turret] = []
    private var nextTurret = 0
    private let barrelLength: CGFloat = 30

    // MARK: - Override points

    override var moveSpeed: CGFloat { GameConfig.warshipSpeed }
    override var fireInterval: TimeInterval { GameConfig.warshipFireInterval }
    override var hullLength: CGFloat { 236 }

    override func muzzlePoint(toward helicopterPosition: CGPoint) -> CGPoint {
        let turret = turrets[nextTurret]
        nextTurret = (nextTurret + 1) % turrets.count
        let dir: CGFloat = movingRight ? 1 : -1
        return CGPoint(
            x: dir * (turret.pivot.x + cos(turret.angle) * barrelLength),
            y: turret.pivot.y + sin(turret.angle) * barrelLength + hullRoot.position.y
        )
    }

    // MARK: - Init

    override init(at positionX: CGFloat) {
        super.init(at: positionX)
        health = GameConfig.warshipHealth
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Visual

    override func buildVisual() {
        hullRoot = SKNode()
        addChild(hullRoot)

        let steel = UIColor(red: 0.30, green: 0.33, blue: 0.38, alpha: 1.0)
        let steelDark = UIColor(red: 0.15, green: 0.17, blue: 0.21, alpha: 1.0)
        let steelLight = UIColor(red: 0.48, green: 0.52, blue: 0.57, alpha: 1.0)
        let half = hullLength / 2

        // Hull: tall freeboard, clipper bow to the right, transom stern to the left.
        let hull = CGMutablePath()
        hull.move(to: CGPoint(x: -half + 6, y: -10))
        hull.addLine(to: CGPoint(x: -half, y: 12))
        hull.addLine(to: CGPoint(x: half - 40, y: 12))
        hull.addLine(to: CGPoint(x: half, y: 16))
        hull.addLine(to: CGPoint(x: half - 30, y: -10))
        hull.closeSubpath()
        let hullNode = SKShapeNode(path: hull)
        hullNode.fillColor = steel
        hullNode.strokeColor = steelDark
        hullNode.lineWidth = 1.5
        hullRoot.addChild(hullNode)

        let deckStripe = SKSpriteNode(color: steelLight, size: CGSize(width: hullLength - 44, height: 3))
        deckStripe.position = CGPoint(x: -14, y: 10)
        hullRoot.addChild(deckStripe)
        let bootTop = SKSpriteNode(color: UIColor(red: 0.55, green: 0.16, blue: 0.13, alpha: 1.0), size: CGSize(width: hullLength - 30, height: 4))
        bootTop.position = CGPoint(x: -6, y: -7)
        hullRoot.addChild(bootTop)
        // Porthole row.
        var portX = -half + 30
        while portX < half - 60 {
            let port = SKShapeNode(circleOfRadius: 1.6)
            port.fillColor = UIColor(red: 0.6, green: 0.8, blue: 0.9, alpha: 0.9)
            port.strokeColor = .clear
            port.position = CGPoint(x: portX, y: 2)
            hullRoot.addChild(port)
            portX += 16
        }

        numberLabel = SKLabelNode(fontNamed: "Helvetica-Bold")
        numberLabel.text = String(Int.random(in: 100...999))
        numberLabel.fontSize = 11
        numberLabel.fontColor = UIColor(white: 0.9, alpha: 0.9)
        numberLabel.verticalAlignmentMode = .center
        numberLabel.position = CGPoint(x: half - 48, y: 0)
        hullRoot.addChild(numberLabel)

        // Superstructure: stepped bridge block amidships, funnel and a mast with radar.
        let lower = SKShapeNode(rectOf: CGSize(width: 96, height: 16), cornerRadius: 2)
        lower.fillColor = steelLight
        lower.strokeColor = steelDark
        lower.lineWidth = 1
        lower.position = CGPoint(x: -6, y: 20)
        hullRoot.addChild(lower)
        let bridge = SKShapeNode(rectOf: CGSize(width: 54, height: 16), cornerRadius: 2)
        bridge.fillColor = steel
        bridge.strokeColor = steelDark
        bridge.lineWidth = 1
        bridge.position = CGPoint(x: 6, y: 36)
        hullRoot.addChild(bridge)
        for i in 0..<5 {
            let window = SKSpriteNode(color: UIColor(red: 0.95, green: 0.85, blue: 0.5, alpha: 1.0), size: CGSize(width: 7, height: 5))
            window.position = CGPoint(x: -14 + CGFloat(i) * 10, y: 38)
            window.zPosition = 0.1
            hullRoot.addChild(window)
        }
        let funnel = SKShapeNode(rectOf: CGSize(width: 14, height: 22))
        funnel.fillColor = steelDark
        funnel.strokeColor = .clear
        funnel.position = CGPoint(x: -34, y: 38)
        hullRoot.addChild(funnel)
        let funnelCap = SKSpriteNode(color: UIColor(red: 0.5, green: 0.16, blue: 0.13, alpha: 1.0), size: CGSize(width: 14, height: 4))
        funnelCap.position = CGPoint(x: -34, y: 47)
        hullRoot.addChild(funnelCap)
        let mast = SKSpriteNode(color: steelDark, size: CGSize(width: 3, height: 34))
        mast.position = CGPoint(x: 12, y: 60)
        hullRoot.addChild(mast)
        let radar = SKSpriteNode(color: UIColor(white: 0.8, alpha: 1.0), size: CGSize(width: 22, height: 3))
        radar.position = CGPoint(x: 12, y: 76)
        hullRoot.addChild(radar)
        radar.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.scaleX(to: 0.15, duration: 0.7),
            SKAction.scaleX(to: 1.0, duration: 0.7)
        ])))
        let masthead = SKShapeNode(circleOfRadius: 2.5)
        masthead.fillColor = UIColor(red: 1.0, green: 0.3, blue: 0.2, alpha: 1.0)
        masthead.strokeColor = .clear
        masthead.glowWidth = 3
        masthead.position = CGPoint(x: 12, y: 78)
        hullRoot.addChild(masthead)
        masthead.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.2, duration: 0.6),
            SKAction.fadeAlpha(to: 1.0, duration: 0.6)
        ])))

        // Smoke from the funnel.
        hullRoot.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.run { [weak self] in
                guard let self else { return }
                let puff = SKShapeNode(circleOfRadius: CGFloat.random(in: 3...6))
                puff.fillColor = UIColor(white: 0.35, alpha: 0.45)
                puff.strokeColor = .clear
                puff.position = CGPoint(x: -34, y: 50)
                puff.zPosition = -0.2
                self.hullRoot.addChild(puff)
                puff.run(SKAction.sequence([
                    SKAction.group([
                        SKAction.moveBy(x: CGFloat.random(in: -30...(-14)), y: 34, duration: 1.4),
                        SKAction.scale(to: 2.4, duration: 1.4),
                        SKAction.fadeOut(withDuration: 1.4)
                    ]),
                    SKAction.removeFromParent()
                ]))
            },
            SKAction.wait(forDuration: 0.22)
        ])), withKey: "smoke")

        // Turrets fore and aft.
        for pivot in [CGPoint(x: 66, y: 16), CGPoint(x: -84, y: 16)] {
            let base = SKShapeNode(rectOf: CGSize(width: 22, height: 10), cornerRadius: 4)
            base.fillColor = steelDark
            base.strokeColor = .clear
            base.position = CGPoint(x: pivot.x - 4, y: pivot.y - 2)
            hullRoot.addChild(base)
            let turret = SKNode()
            turret.position = pivot
            turret.zRotation = 0.2
            hullRoot.addChild(turret)
            let barrel = SKSpriteNode(color: steelDark, size: CGSize(width: barrelLength, height: 4.5))
            barrel.anchorPoint = CGPoint(x: 0, y: 0.5)
            turret.addChild(barrel)
            let brake = SKSpriteNode(color: steelLight, size: CGSize(width: 5, height: 7))
            brake.position = CGPoint(x: barrelLength - 2, y: 0)
            turret.addChild(brake)
            let housing = SKShapeNode(rectOf: CGSize(width: 14, height: 12), cornerRadius: 3)
            housing.fillColor = steel
            housing.strokeColor = steelDark
            housing.lineWidth = 1
            housing.position = CGPoint(x: pivot.x - 5, y: pivot.y + 3)
            housing.zPosition = 0.2
            hullRoot.addChild(housing)
            turrets.append(Turret(pivot: pivot, node: turret, angle: 0.2))
        }

        // Wake and bow wave.
        let wake = SKShapeNode(ellipseOf: CGSize(width: 70, height: 9))
        wake.fillColor = UIColor(white: 1.0, alpha: 0.55)
        wake.strokeColor = .clear
        wake.position = CGPoint(x: -half - 30, y: -10)
        wake.zPosition = -0.1
        hullRoot.addChild(wake)
        wake.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.group([SKAction.scaleX(to: 0.7, duration: 0.4), SKAction.fadeAlpha(to: 0.3, duration: 0.4)]),
            SKAction.group([SKAction.scaleX(to: 1.0, duration: 0.4), SKAction.fadeAlpha(to: 0.55, duration: 0.4)])
        ])))
        let spray = SKShapeNode(ellipseOf: CGSize(width: 26, height: 7))
        spray.fillColor = UIColor(white: 1.0, alpha: 0.5)
        spray.strokeColor = .clear
        spray.position = CGPoint(x: half - 4, y: -8)
        spray.zPosition = -0.1
        hullRoot.addChild(spray)

        flashOverlay = SKShapeNode(path: hull)
        flashOverlay.fillColor = .white
        flashOverlay.strokeColor = .clear
        flashOverlay.alpha = 0
        flashOverlay.zPosition = 0.5
        hullRoot.addChild(flashOverlay)

        startBobbing(amplitude: 2, roll: 0.015, period: 1.6)
        applyFacing(movingRight: movingRight, elevated: false)
    }

    // MARK: - Behaviour

    /// Each turret tracks the chopper from its own position on the deck.
    override func aim(at helicopterPosition: CGPoint) {
        let dir: CGFloat = movingRight ? 1 : -1
        for i in turrets.indices {
            let worldX = position.x + turrets[i].pivot.x * dir
            let dx = (helicopterPosition.x - worldX) * dir
            let dy = helicopterPosition.y - position.y - turrets[i].pivot.y
            let target = max(-0.1, min(1.3, atan2(dy, max(dx, 40))))
            turrets[i].angle += (target - turrets[i].angle) * 0.1
            turrets[i].node.zRotation = turrets[i].angle
        }
    }
}
