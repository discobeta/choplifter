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
        buildCampaignOutpost()
        setupPhysics()
        zPosition = 1
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Visual setup

    private func buildCampaignOutpost() {
        buildingNode = SKSpriteNode(imageNamed: "campaign_outpost")
        buildingNode.size = CGSize(width: 142, height: 95)
        buildingNode.anchorPoint = CGPoint(x: 0.5, y: 0)
        buildingNode.position.y = -GameConfig.barracksSize.height / 2
        addChild(buildingNode)
        doorNode = SKSpriteNode(color: .clear, size: CGSize(width: 16, height: 29))
        doorNode.position = CGPoint(x: 0, y: -GameConfig.barracksSize.height / 2 + 17)
        doorNode.zPosition = 2; addChild(doorNode)
        let marker = MenuStyle.label("RESCUE", font: MenuStyle.monoFont, size: 15, color: CampaignStyle.amber)
        marker.name = "campMarker"; marker.position = CGPoint(x: 0, y: 82); addChild(marker)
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
        buildingNode.colorBlendFactor = 0.25
        (childNode(withName: "campMarker") as? SKLabelNode)?.text = "LZ OPEN"
        (childNode(withName: "campMarker") as? SKLabelNode)?.fontColor = .green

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
