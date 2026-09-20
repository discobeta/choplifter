import SpriteKit

class Barracks: SKNode {

    enum Style {
        /// Brick barracks with a pitched roof.
        case barracks
        /// Bamboo hut with a thatched roof, for island levels.
        case hut
    }

    let style: Style

    // MARK: - Visual nodes
    private var buildingNode: SKSpriteNode!
    private var roofNode: SKShapeNode!
    private var doorNode: SKSpriteNode!

    // MARK: - Properties
    var state: BarracksState = .closed
    var hostageCount: Int = GameConfig.hostagesPerBarracks

    /// The point where hostages emerge from.
    var exitPoint: CGPoint {
        return CGPoint(x: position.x, y: GameConfig.groundLevel + 12)
    }

    // MARK: - Init

    init(positionX: CGFloat, style: Style = .barracks) {
        self.style = style
        super.init()
        let barracksHeight = GameConfig.barracksSize.height
        position = CGPoint(x: positionX, y: GameConfig.groundLevel + barracksHeight / 2)
        switch style {
        case .barracks: buildVisual()
        case .hut:      buildHutVisual()
        }
        setupPhysics()
        zPosition = 1
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Visual setup

    private func buildVisual() {
        let size = GameConfig.barracksSize

        // Building body
        buildingNode = SKSpriteNode(color: GameConfig.barracksColor, size: size)
        addChild(buildingNode)

        // Roof (triangle on top)
        let roofPath = CGMutablePath()
        let roofHalfWidth = size.width / 2 + 5
        let roofHeight: CGFloat = 20
        let roofBaseY = size.height / 2
        roofPath.move(to: CGPoint(x: -roofHalfWidth, y: roofBaseY))
        roofPath.addLine(to: CGPoint(x: 0, y: roofBaseY + roofHeight))
        roofPath.addLine(to: CGPoint(x: roofHalfWidth, y: roofBaseY))
        roofPath.closeSubpath()

        roofNode = SKShapeNode(path: roofPath)
        roofNode.fillColor = UIColor(red: 0.4, green: 0.22, blue: 0.14, alpha: 1.0)
        roofNode.strokeColor = .clear
        addChild(roofNode)

        // Door (bottom-center)
        let doorSize = CGSize(width: size.width * 0.3, height: size.height * 0.4)
        doorNode = SKSpriteNode(color: UIColor(red: 0.35, green: 0.2, blue: 0.12, alpha: 1.0), size: doorSize)
        doorNode.position = CGPoint(x: 0, y: -size.height / 2 + doorSize.height / 2)
        addChild(doorNode)
    }

    /// Bamboo walls under a deep thatched roof, raised on short stilts.
    private func buildHutVisual() {
        let size = GameConfig.barracksSize
        let bamboo = UIColor(red: 0.78, green: 0.64, blue: 0.40, alpha: 1.0)
        let bambooLine = UIColor(red: 0.58, green: 0.44, blue: 0.24, alpha: 1.0)
        let thatch = UIColor(red: 0.62, green: 0.48, blue: 0.24, alpha: 1.0)
        let thatchDark = UIColor(red: 0.46, green: 0.34, blue: 0.16, alpha: 1.0)

        let wallSize = CGSize(width: size.width * 0.82, height: size.height * 0.62)
        buildingNode = SKSpriteNode(color: bamboo, size: wallSize)
        buildingNode.position = CGPoint(x: 0, y: -size.height / 2 + wallSize.height / 2 + 6)
        addChild(buildingNode)

        // Vertical bamboo poles across the wall.
        var poleX = -wallSize.width / 2 + 5
        while poleX < wallSize.width / 2 {
            let pole = SKSpriteNode(color: bambooLine, size: CGSize(width: 1.5, height: wallSize.height))
            pole.position = CGPoint(x: poleX, y: 0)
            buildingNode.addChild(pole)
            poleX += 7
        }

        // Stilts and floor beam.
        let beam = SKSpriteNode(color: bambooLine, size: CGSize(width: wallSize.width + 8, height: 3))
        beam.position = CGPoint(x: 0, y: -size.height / 2 + 6)
        addChild(beam)
        for x in [-wallSize.width * 0.4, 0, wallSize.width * 0.4] {
            let stilt = SKSpriteNode(color: bambooLine, size: CGSize(width: 4, height: 7))
            stilt.position = CGPoint(x: x, y: -size.height / 2 + 2)
            addChild(stilt)
        }

        // Thatched roof: wide, low pitch, with a ragged fringe hanging below the eaves.
        let roofPath = CGMutablePath()
        let eaveY = buildingNode.position.y + wallSize.height / 2 - 2
        let halfWidth = size.width / 2 + 10
        let peak: CGFloat = 30
        roofPath.move(to: CGPoint(x: -halfWidth, y: eaveY))
        roofPath.addQuadCurve(to: CGPoint(x: 0, y: eaveY + peak), control: CGPoint(x: -halfWidth * 0.45, y: eaveY + peak * 0.9))
        roofPath.addQuadCurve(to: CGPoint(x: halfWidth, y: eaveY), control: CGPoint(x: halfWidth * 0.45, y: eaveY + peak * 0.9))
        var fringeX = halfWidth
        while fringeX > -halfWidth {
            roofPath.addLine(to: CGPoint(x: fringeX - 4, y: eaveY - 6))
            roofPath.addLine(to: CGPoint(x: fringeX - 8, y: eaveY - 1))
            fringeX -= 8
        }
        roofPath.closeSubpath()
        roofNode = SKShapeNode(path: roofPath)
        roofNode.fillColor = thatch
        roofNode.strokeColor = thatchDark
        roofNode.lineWidth = 1
        roofNode.zPosition = 0.5
        addChild(roofNode)

        // Thatch texture: a few darker strands down the roof.
        for i in 0..<6 {
            let t = CGFloat(i) / 5
            let x = -halfWidth * 0.8 + t * halfWidth * 1.6
            let strand = SKShapeNode(rectOf: CGSize(width: 1.5, height: peak * (1 - abs(t - 0.5) * 1.2)))
            strand.fillColor = thatchDark.withAlphaComponent(0.6)
            strand.strokeColor = .clear
            strand.position = CGPoint(x: x, y: eaveY + peak * (1 - abs(t - 0.5) * 1.2) / 2)
            strand.zPosition = 0.6
            addChild(strand)
        }

        // Doorway with a rolled-up blind above it.
        let doorSize = CGSize(width: wallSize.width * 0.3, height: wallSize.height * 0.6)
        doorNode = SKSpriteNode(color: UIColor(red: 0.42, green: 0.30, blue: 0.16, alpha: 1.0), size: doorSize)
        doorNode.position = CGPoint(x: 0, y: buildingNode.position.y - wallSize.height / 2 + doorSize.height / 2)
        doorNode.zPosition = 0.2
        addChild(doorNode)
        let blind = SKSpriteNode(color: thatchDark, size: CGSize(width: doorSize.width + 4, height: 4))
        blind.position = CGPoint(x: 0, y: doorNode.position.y + doorSize.height / 2 + 1)
        blind.zPosition = 0.3
        addChild(blind)
    }

    private func setupPhysics() {
        let body = SKPhysicsBody(rectangleOf: GameConfig.barracksSize)
        body.isDynamic = false
        body.categoryBitMask = PhysicsCategory.barracks
        body.contactTestBitMask = PhysicsCategory.playerBullet
        body.collisionBitMask = PhysicsCategory.none
        physicsBody = body
    }

    // MARK: - Interaction

    /// Call when hit by a player bullet. Returns true if the barracks was just opened.
    func hit() -> Bool {
        guard state == .closed else { return false }

        state = .opened

        // Visual change: building changes color to show damage
        switch style {
        case .barracks: buildingNode.color = GameConfig.barracksOpenColor
        case .hut:      buildingNode.color = UIColor(red: 0.52, green: 0.40, blue: 0.22, alpha: 1.0)
        }

        // Door opens (becomes black to show open doorway)
        doorNode.color = .black

        // Slight shake effect
        let shake = SKAction.sequence([
            SKAction.moveBy(x: 3, y: 0, duration: 0.03),
            SKAction.moveBy(x: -6, y: 0, duration: 0.03),
            SKAction.moveBy(x: 3, y: 0, duration: 0.03)
        ])
        buildingNode.run(SKAction.repeat(shake, count: 3))

        return true
    }

    /// Creates and returns hostage nodes positioned at the exit point.
    func releaseHostages() -> [Hostage] {
        guard state == .opened else { return [] }

        var hostages: [Hostage] = []
        for i in 0..<hostageCount {
            let hostage = Hostage()
            // Slight random horizontal spread so they don't all stack
            let spreadX = CGFloat(i - hostageCount / 2) * 6.0 + CGFloat.random(in: -3...3)
            let releasePos = CGPoint(x: exitPoint.x + spreadX, y: exitPoint.y)
            hostage.release(at: releasePos)
            hostages.append(hostage)
        }

        state = .empty
        hostageCount = 0
        return hostages
    }
}
