import SpriteKit

class Base: SKNode {

    enum Style {
        /// Landing slab with a pad, silo and flag on solid ground.
        case airfield
        /// Aircraft carrier: a long deck over the water with an island superstructure.
        case carrier
    }

    let style: Style

    // MARK: - Visual nodes
    private var platformNode: SKSpriteNode!
    private var padNode: SKSpriteNode!
    private var hLabel: SKLabelNode!
    private var flagPole: SKSpriteNode!
    private var flag: SKNode!

    /// World-space point where defense missiles launch from (set during buildVisual).
    var missileLaunchPoint: CGPoint = .zero

    // MARK: - Computed properties

    /// The rectangle area where the helicopter can land.
    var landingZone: CGRect {
        let padWidth: CGFloat
        switch style {
        case .airfield: padWidth = GameConfig.basePadSize.width + 40 // generous horizontal bounds
        case .carrier:  padWidth = GameConfig.carrierLandingWidth
        }
        let zoneHeight: CGFloat = 60
        return CGRect(
            x: position.x - padWidth / 2,
            y: GameConfig.groundLevel,
            width: padWidth,
            height: zoneHeight
        )
    }

    /// Footprint used for the physics body and, on the carrier, the deck.
    private var footprint: CGSize {
        switch style {
        case .airfield: return GameConfig.baseSize
        case .carrier:  return CGSize(width: GameConfig.carrierDeckWidth, height: GameConfig.baseSize.height)
        }
    }

    // MARK: - Init

    init(style: Style = .airfield) {
        self.style = style
        super.init()
        position = CGPoint(x: GameConfig.baseX, y: GameConfig.groundLevel + GameConfig.baseSize.height / 2)
        switch style {
        case .airfield: buildVisual()
        case .carrier:  buildCarrierVisual()
        }
        setupPhysics()
        zPosition = 1
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Visual setup

    private func buildVisual() {
        let baseSize = GameConfig.baseSize
        let padSize = GameConfig.basePadSize

        // Platform
        platformNode = SKSpriteNode(color: GameConfig.baseColor, size: baseSize)
        addChild(platformNode)

        // Landing pad
        padNode = SKSpriteNode(color: GameConfig.basePadColor, size: padSize)
        padNode.position = CGPoint(x: 0, y: baseSize.height / 2 + padSize.height / 2)
        addChild(padNode)

        // "H" label on pad
        hLabel = SKLabelNode(text: "H")
        hLabel.fontName = "Helvetica-Bold"
        hLabel.fontSize = 20
        hLabel.fontColor = .white
        hLabel.verticalAlignmentMode = .center
        hLabel.horizontalAlignmentMode = .center
        hLabel.position = CGPoint(x: 0, y: baseSize.height / 2 + padSize.height / 2)
        hLabel.zPosition = 1
        addChild(hLabel)

        // Missile silo on the left side of the base
        let siloSize = CGSize(width: 18, height: 28)
        let silo = SKSpriteNode(color: UIColor(red: 0.35, green: 0.35, blue: 0.4, alpha: 1.0), size: siloSize)
        silo.position = CGPoint(x: -baseSize.width / 2 + 20, y: baseSize.height / 2 + siloSize.height / 2)
        addChild(silo)

        // Silo door (top detail)
        let door = SKSpriteNode(color: UIColor(red: 0.5, green: 0.15, blue: 0.15, alpha: 1.0), size: CGSize(width: 14, height: 4))
        door.position = CGPoint(x: silo.position.x, y: silo.position.y + siloSize.height / 2 - 2)
        addChild(door)

        // Missile launch point stored for reference
        missileLaunchPoint = CGPoint(x: position.x + silo.position.x, y: position.y + silo.position.y + siloSize.height / 2)

        // Flag pole on one side of the base
        let poleHeight: CGFloat = 30
        flagPole = SKSpriteNode(color: .gray, size: CGSize(width: 2, height: poleHeight))
        flagPole.position = CGPoint(x: baseSize.width / 2 - 10, y: baseSize.height / 2 + poleHeight / 2)
        addChild(flagPole)

        flag = buildAmericanFlag()
        flag.position = CGPoint(x: baseSize.width / 2 + 8, y: baseSize.height / 2 + poleHeight - 5)
        addChild(flag)
    }

    // MARK: - Carrier

    /// Side view of a carrier. The flight deck top sits at the same height as the airfield
    /// slab so landing feels identical; the hull drops just below the waterline.
    private func buildCarrierVisual() {
        let deckWidth = GameConfig.carrierDeckWidth
        let deckTop: CGFloat = GameConfig.baseSize.height / 2          // world groundLevel + 20
        let deckThickness: CGFloat = 8
        let waterline: CGFloat = -GameConfig.baseSize.height / 2        // world groundLevel
        let hullBottom: CGFloat = waterline - 16

        let steel = UIColor(red: 0.46, green: 0.49, blue: 0.53, alpha: 1.0)
        let steelDark = UIColor(red: 0.30, green: 0.33, blue: 0.37, alpha: 1.0)
        let deckGrey = UIColor(red: 0.34, green: 0.37, blue: 0.41, alpha: 1.0)
        let marking = UIColor(white: 0.92, alpha: 0.9)

        // Hull: slab-sided, with a raked bow on the right and a squared stern on the left.
        let hull = CGMutablePath()
        hull.move(to: CGPoint(x: -deckWidth / 2 + 6, y: deckTop - deckThickness))
        hull.addLine(to: CGPoint(x: deckWidth / 2 - 30, y: deckTop - deckThickness))
        hull.addLine(to: CGPoint(x: deckWidth / 2 - 4, y: waterline + 2))
        hull.addLine(to: CGPoint(x: deckWidth / 2 - 24, y: hullBottom))
        hull.addLine(to: CGPoint(x: -deckWidth / 2 + 26, y: hullBottom))
        hull.addLine(to: CGPoint(x: -deckWidth / 2 + 6, y: waterline + 2))
        hull.closeSubpath()
        let hullNode = SKShapeNode(path: hull)
        hullNode.fillColor = steel
        hullNode.strokeColor = steelDark
        hullNode.lineWidth = 1.5
        hullNode.zPosition = -0.5
        addChild(hullNode)

        // Hangar-deck shadow band and a red boot-topping stripe at the waterline.
        let band = SKSpriteNode(color: steelDark, size: CGSize(width: deckWidth - 60, height: 5))
        band.position = CGPoint(x: -8, y: deckTop - deckThickness - 3)
        band.zPosition = -0.4
        addChild(band)
        let bootTop = SKSpriteNode(color: UIColor(red: 0.55, green: 0.18, blue: 0.14, alpha: 1.0),
                                   size: CGSize(width: deckWidth - 44, height: 4))
        bootTop.position = CGPoint(x: 0, y: waterline + 2)
        bootTop.zPosition = -0.4
        addChild(bootTop)

        // Flight deck with a lighter edge line.
        platformNode = SKSpriteNode(color: deckGrey, size: CGSize(width: deckWidth, height: deckThickness))
        platformNode.position = CGPoint(x: 0, y: deckTop - deckThickness / 2)
        addChild(platformNode)
        let deckEdge = SKSpriteNode(color: UIColor(white: 0.62, alpha: 1.0), size: CGSize(width: deckWidth, height: 1.5))
        deckEdge.position = CGPoint(x: 0, y: deckTop - 0.75)
        deckEdge.zPosition = 0.2
        addChild(deckEdge)

        // Dashed centreline down the deck.
        var dashX = -deckWidth / 2 + 24
        while dashX < deckWidth / 2 - 40 {
            let dash = SKSpriteNode(color: marking, size: CGSize(width: 18, height: 1.5))
            dash.position = CGPoint(x: dashX, y: deckTop - 4)
            dash.zPosition = 0.3
            addChild(dash)
            dashX += 40
        }

        // Landing spot: ringed "H" just aft of centre.
        let padX: CGFloat = -40
        padNode = SKSpriteNode(color: UIColor(white: 0.5, alpha: 1.0), size: CGSize(width: 70, height: 2))
        padNode.position = CGPoint(x: padX, y: deckTop + 1)
        padNode.zPosition = 0.3
        addChild(padNode)
        hLabel = SKLabelNode(text: "H")
        hLabel.fontName = "Helvetica-Bold"
        hLabel.fontSize = 16
        hLabel.fontColor = marking
        hLabel.verticalAlignmentMode = .center
        hLabel.horizontalAlignmentMode = .center
        hLabel.position = CGPoint(x: padX, y: deckTop - 3)
        hLabel.zPosition = 0.4
        addChild(hLabel)

        // Island superstructure forward of centre, with bridge windows and a radar mast.
        let islandX: CGFloat = 160
        let islandSize = CGSize(width: 62, height: 46)
        let island = SKSpriteNode(color: steel, size: islandSize)
        island.position = CGPoint(x: islandX, y: deckTop + islandSize.height / 2)
        addChild(island)
        let islandShade = SKSpriteNode(color: steelDark, size: CGSize(width: islandSize.width, height: 4))
        islandShade.position = CGPoint(x: islandX, y: deckTop + islandSize.height - 2)
        addChild(islandShade)
        let bridge = SKSpriteNode(color: UIColor(red: 0.52, green: 0.56, blue: 0.60, alpha: 1.0),
                                  size: CGSize(width: islandSize.width + 14, height: 14))
        bridge.position = CGPoint(x: islandX, y: deckTop + islandSize.height - 12)
        addChild(bridge)
        for i in 0..<5 {
            let window = SKSpriteNode(color: UIColor(red: 0.55, green: 0.85, blue: 0.95, alpha: 1.0),
                                      size: CGSize(width: 8, height: 5))
            window.position = CGPoint(x: islandX - 28 + CGFloat(i) * 14, y: bridge.position.y + 1)
            window.zPosition = 0.2
            addChild(window)
        }
        let mast = SKSpriteNode(color: steelDark, size: CGSize(width: 3, height: 30))
        mast.position = CGPoint(x: islandX + 8, y: deckTop + islandSize.height + 15)
        addChild(mast)
        let radar = SKSpriteNode(color: UIColor(white: 0.8, alpha: 1.0), size: CGSize(width: 26, height: 3))
        radar.position = CGPoint(x: islandX + 8, y: deckTop + islandSize.height + 30)
        radar.zPosition = 0.2
        addChild(radar)
        radar.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.scaleX(to: 0.15, duration: 0.6),
            SKAction.scaleX(to: 1.0, duration: 0.6)
        ])))

        // Ensign on the island.
        let poleHeight: CGFloat = 26
        flagPole = SKSpriteNode(color: .gray, size: CGSize(width: 2, height: poleHeight))
        flagPole.position = CGPoint(x: islandX - 24, y: deckTop + islandSize.height + poleHeight / 2)
        addChild(flagPole)
        flag = buildAmericanFlag()
        flag.position = CGPoint(x: islandX - 24 + 12, y: deckTop + islandSize.height + poleHeight - 6)
        addChild(flag)

        // SAM box launcher on the stern sponson; base defense missiles launch from here.
        let launcherX = -deckWidth / 2 + 30
        let launcher = SKSpriteNode(color: steelDark, size: CGSize(width: 30, height: 12))
        launcher.position = CGPoint(x: launcherX, y: deckTop + 6)
        addChild(launcher)
        for i in 0..<2 {
            let tube = SKSpriteNode(color: UIColor(red: 0.5, green: 0.15, blue: 0.15, alpha: 1.0),
                                    size: CGSize(width: 5, height: 5))
            tube.position = CGPoint(x: launcherX - 7 + CGFloat(i) * 14, y: deckTop + 13)
            addChild(tube)
        }
        missileLaunchPoint = CGPoint(x: position.x + launcherX, y: position.y + deckTop + 16)

        // Bow wave foam where the hull meets the water.
        let foam = SKShapeNode(ellipseOf: CGSize(width: 70, height: 8))
        foam.fillColor = UIColor(white: 1.0, alpha: 0.55)
        foam.strokeColor = .clear
        foam.position = CGPoint(x: deckWidth / 2 - 10, y: waterline)
        foam.zPosition = -0.3
        addChild(foam)
        foam.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.3, duration: 0.8),
            SKAction.fadeAlpha(to: 0.7, duration: 0.8)
        ])))
    }

    private func buildAmericanFlag() -> SKNode {
        let flagNode = SKNode()
        let flagSize = CGSize(width: 22, height: 14)

        let background = SKShapeNode(rectOf: flagSize)
        background.fillColor = .white
        background.strokeColor = UIColor(white: 0.85, alpha: 1.0)
        background.lineWidth = 0.5
        flagNode.addChild(background)

        let stripeHeight = flagSize.height / 7
        for index in 0..<7 {
            guard index % 2 == 0 else { continue }
            let stripe = SKShapeNode(rectOf: CGSize(width: flagSize.width, height: stripeHeight))
            stripe.fillColor = UIColor(red: 0.74, green: 0.1, blue: 0.16, alpha: 1.0)
            stripe.strokeColor = .clear
            stripe.position = CGPoint(
                x: 0,
                y: flagSize.height / 2 - stripeHeight / 2 - CGFloat(index) * stripeHeight
            )
            flagNode.addChild(stripe)
        }

        let cantonSize = CGSize(width: flagSize.width * 0.45, height: stripeHeight * 4)
        let canton = SKShapeNode(rectOf: cantonSize)
        canton.fillColor = UIColor(red: 0.0, green: 0.24, blue: 0.53, alpha: 1.0)
        canton.strokeColor = .clear
        canton.position = CGPoint(
            x: -flagSize.width / 2 + cantonSize.width / 2,
            y: flagSize.height / 2 - cantonSize.height / 2
        )
        flagNode.addChild(canton)

        let starRows = 3
        let starCols = 4
        for row in 0..<starRows {
            for col in 0..<starCols {
                let star = SKShapeNode(circleOfRadius: 0.45)
                star.fillColor = .white
                star.strokeColor = .clear
                star.position = CGPoint(
                    x: canton.position.x - cantonSize.width / 2 + 2.2 + CGFloat(col) * 2.2,
                    y: canton.position.y + cantonSize.height / 2 - 1.8 - CGFloat(row) * 1.8
                )
                flagNode.addChild(star)
            }
        }

        let wave = SKAction.sequence([
            SKAction.rotate(toAngle: 0.02, duration: 0.7),
            SKAction.rotate(toAngle: -0.03, duration: 0.9),
            SKAction.rotate(toAngle: 0.01, duration: 0.7)
        ])
        flagNode.run(SKAction.repeatForever(wave))
        flagNode.zPosition = 2

        return flagNode
    }

    private func setupPhysics() {
        let body = SKPhysicsBody(rectangleOf: footprint)
        body.isDynamic = false
        body.categoryBitMask = PhysicsCategory.base
        body.contactTestBitMask = PhysicsCategory.helicopter
        body.collisionBitMask = PhysicsCategory.none
        physicsBody = body
    }

    // MARK: - Landing zone check

    func isHelicopterInZone(_ heliPosition: CGPoint) -> Bool {
        return landingZone.contains(heliPosition)
    }
}
