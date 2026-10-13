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
        hullRoot = SKNode(); addChild(hullRoot)
        let art = SKSpriteNode(imageNamed: "campaign_boat")
        art.size = CGSize(width: hullLength, height: hullLength / 2)
        art.position.y = art.size.height * 0.39 - 10
        art.color = CampaignStyle.ink; art.colorBlendFactor = 0.2
        hullRoot.addChild(art)
        numberLabel = MenuStyle.label("HEAVY PATROL", font: MenuStyle.monoFont, size: 12, color: CampaignStyle.amber)
        numberLabel.position = CGPoint(x: 0, y: 110); hullRoot.addChild(numberLabel)
        for x: CGFloat in [-78, 72] {
            let pivot = CGPoint(x: x, y: 28)
            let turret = SKNode(); turret.position = pivot; hullRoot.addChild(turret)
            let barrel = SKSpriteNode(color: UIColor(white: 0.16, alpha: 1), size: CGSize(width: barrelLength, height: 4))
            barrel.anchorPoint = CGPoint(x: 0, y: 0.5); turret.addChild(barrel)
            turrets.append(Turret(pivot: pivot, node: turret, angle: 0.2))
        }
        flashOverlay = SKShapeNode(rectOf: CGSize(width: hullLength * 0.8, height: 18), cornerRadius: 6)
        flashOverlay.fillColor = CampaignStyle.amber; flashOverlay.strokeColor = .clear
        flashOverlay.alpha = 0; flashOverlay.zPosition = 1; hullRoot.addChild(flashOverlay)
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
