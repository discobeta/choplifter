import SpriteKit

/// A distinct mandatory encounter at each five-level milestone in the campaign.
enum BossEncounter: String, CaseIterable {
    case ironclad, stormCrow

    var level: Int { self == .ironclad ? 5 : 10 }
    var title: String { self == .ironclad ? "IRONCLAD" : "STORM CROW" }
    var subtitle: String { self == .ironclad ? "ARMORED RIVER GUNBOAT" : "HEAVY ATTACK HELICOPTER" }
    var maxHealth: Int { self == .ironclad ? 60 : 90 }
    var reward: Int { self == .ironclad ? 5000 : 10000 }
    var artwork: String { self == .ironclad ? "campaign_boat" : "campaign_helicopter" }
    var tactics: String {
        self == .ironclad
            ? "Dodge the marked broadside. Bomb the deck while its guns reload."
            : "Move out of the targeting line. Strike between its three-shot bursts."
    }
    static func encounter(at level: Int) -> BossEncounter? { allCases.first { $0.level == level } }
}

/// Boss weapons follow a readable warning / attack / recovery cycle, using simulation time.
final class BossEnemy: SKNode {
    enum AttackPhase { case recovering, warning, firing, defeated }
    let encounter: BossEncounter
    private(set) var health: Int
    private(set) var phase: AttackPhase = .recovering
    private(set) var isEngaged = false
    var isDefeated: Bool { health == 0 }
    var isEnraged: Bool { health > 0 && health <= encounter.maxHealth / 2 }
    var status: String {
        if isDefeated { return "TARGET DESTROYED" }
        if !isEngaged { return "TARGET LOCATED · APPROACH TO ENGAGE" }
        switch phase {
        case .warning: return encounter == .ironclad ? "BRACE · BROADSIDE INCOMING" : "BREAK AWAY · BURST INCOMING"
        case .firing: return "ATTACKING · KEEP MOVING"
        default: return isEnraged ? "PHASE 2 · RELOADING" : "RELOADING · STRIKE NOW"
        }
    }

    private let rig = SKNode()
    private let warningLine = SKShapeNode()
    private var guns: [SKNode] = []
    private var helicopterArt: SKSpriteNode?
    private var facing: FacingDirection = .left
    private var elapsed: TimeInterval = 0
    private var phaseRemaining: TimeInterval = 2.5
    private var volleysRemaining = 0
    private var volleyIndex = 0
    private var lockedTarget = CGPoint.zero
    private let anchorX: CGFloat
    private var hitboxSize: CGSize { encounter == .ironclad ? CGSize(width: 350, height: 86) : CGSize(width: 265, height: 95) }
    private var hitboxCenter: CGPoint { encounter == .ironclad ? CGPoint(x: 0, y: 45) : CGPoint(x: -15, y: -5) }

    init(encounter: BossEncounter) {
        self.encounter = encounter
        health = encounter.maxHealth
        anchorX = encounter == .ironclad ? 3250 : 6250
        super.init()
        name = "boss_\(encounter.rawValue)"
        position = CGPoint(x: anchorX, y: encounter == .ironclad ? GameConfig.groundLevel + 16 : 510)
        zPosition = 4
        addChild(rig)
        buildVisual()
        warningLine.strokeColor = CampaignStyle.amber.withAlphaComponent(0.95)
        warningLine.lineWidth = 3; warningLine.glowWidth = 2; warningLine.zPosition = 8
        warningLine.isHidden = true; addChild(warningLine)
        let body = SKPhysicsBody(rectangleOf: hitboxSize, center: hitboxCenter)
        body.isDynamic = true; body.affectedByGravity = false; body.allowsRotation = false
        body.categoryBitMask = PhysicsCategory.boss
        body.contactTestBitMask = PhysicsCategory.playerBullet | PhysicsCategory.playerBomb
        body.collisionBitMask = PhysicsCategory.none
        physicsBody = body
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func buildVisual() {
        if encounter == .ironclad {
            let hull = SKSpriteNode(imageNamed: "campaign_boat")
            hull.size = CGSize(width: 420, height: 210); hull.position.y = 66
            hull.color = CampaignStyle.olive; hull.colorBlendFactor = 0.18
            rig.addChild(hull)
            for x: CGFloat in [-108, 110] {
                let armor = SKShapeNode(rectOf: CGSize(width: 68, height: 25), cornerRadius: 5)
                armor.position = CGPoint(x: x, y: 41)
                armor.fillColor = CampaignStyle.olive; armor.strokeColor = UIColor(white: 0.48, alpha: 1)
                rig.addChild(armor)
                let gun = SKNode(); gun.position = CGPoint(x: x, y: 54); rig.addChild(gun)
                let barrel = SKSpriteNode(color: UIColor(white: 0.22, alpha: 1), size: CGSize(width: 54, height: 7))
                barrel.anchorPoint = CGPoint(x: 0, y: 0.5); gun.addChild(barrel); guns.append(gun)
                for offset: CGFloat in [-22, 0, 22] {
                    let rivet = SKShapeNode(circleOfRadius: 1.5)
                    rivet.fillColor = CampaignStyle.paper; rivet.strokeColor = .clear
                    rivet.position = CGPoint(x: x + offset, y: 36); rig.addChild(rivet)
                }
            }
            let pennant = SKSpriteNode(color: CampaignStyle.amber, size: CGSize(width: 22, height: 11))
            pennant.position = CGPoint(x: 0, y: 150); rig.addChild(pennant)
        } else {
            let art = HelicopterSprite.makeNode(width: 380, facing: .left)
            art.color = CampaignStyle.olive; art.colorBlendFactor = 0.15
            helicopterArt = art; rig.addChild(art)
            for x: CGFloat in [-57, 30] {
                let pod = SKShapeNode(rectOf: CGSize(width: 56, height: 23), cornerRadius: 7)
                pod.position = CGPoint(x: x, y: -37)
                pod.fillColor = UIColor(red: 0.19, green: 0.23, blue: 0.15, alpha: 1)
                pod.strokeColor = CampaignStyle.amber.withAlphaComponent(0.7); pod.lineWidth = 1.5
                rig.addChild(pod)
                for offset: CGFloat in [-17, -4, 9] {
                    let tube = SKShapeNode(circleOfRadius: 3)
                    tube.fillColor = .black; tube.strokeColor = UIColor(white: 0.4, alpha: 1)
                    tube.position = CGPoint(x: x + offset, y: -37); rig.addChild(tube)
                }
            }
        }
        let insignia = MenuStyle.label(encounter == .ironclad ? "05" : "10", font: MenuStyle.monoFont, size: 16, color: CampaignStyle.amber)
        insignia.position = CGPoint(x: 0, y: encounter == .ironclad ? 65 : 0); rig.addChild(insignia)
    }

    func update(deltaTime: TimeInterval, target: CGPoint?) -> [Bullet] {
        guard !isDefeated else { return [] }
        let dt = max(0, min(deltaTime, 0.1))
        elapsed += dt
        if encounter == .ironclad {
            position.x = anchorX + sin(elapsed * 0.3) * 135
            rig.position.y = sin(elapsed * 1.5) * 2
        } else {
            position.x = anchorX + sin(elapsed * (isEnraged ? 0.8 : 0.55)) * 360
            position.y = 510 + sin(elapsed * 0.9) * 145
            rig.zRotation = cos(elapsed * 0.55) * 0.045
        }
        guard let target, hypot(target.x - position.x, target.y - position.y) < 1150 else {
            isEngaged = false; phase = .recovering; phaseRemaining = 1.8
            warningLine.isHidden = true
            return []
        }
        isEngaged = true
        let aimTarget = phase == .warning || phase == .firing ? lockedTarget : target
        let desiredFacing: FacingDirection = aimTarget.x < position.x ? .left : .right
        if let helicopterArt, desiredFacing != facing {
            facing = desiredFacing
            HelicopterSprite.animate(helicopterArt, facing: facing, turning: true)
        }
        for gun in guns {
            gun.zRotation = atan2(aimTarget.y - position.y - gun.position.y, aimTarget.x - position.x - gun.position.x)
        }
        phaseRemaining -= dt
        if phase == .warning { drawWarning() }
        guard phaseRemaining <= 0 else { return [] }
        switch phase {
        case .recovering:
            lockedTarget = target
            phase = .warning; phaseRemaining = isEnraged ? 0.9 : 1.2
            warningLine.isHidden = false; drawWarning()
            return []
        case .warning:
            phase = .firing
            volleysRemaining = encounter == .ironclad ? 1 : 3
            warningLine.isHidden = true
            return fireVolley()
        case .firing: return fireVolley()
        case .defeated: return []
        }
    }

    private var muzzle: CGPoint {
        if encounter == .ironclad {
            let gun = guns[volleyIndex % guns.count]
            return CGPoint(x: position.x + gun.position.x + cos(gun.zRotation) * 54,
                           y: position.y + gun.position.y + sin(gun.zRotation) * 54)
        }
        return CGPoint(x: position.x + (facing == .left ? -115 : 115), y: position.y - 37)
    }

    private func drawWarning() {
        let start = muzzle
        let path = CGMutablePath()
        path.move(to: CGPoint(x: start.x - position.x, y: start.y - position.y))
        path.addLine(to: CGPoint(x: lockedTarget.x - position.x, y: lockedTarget.y - position.y))
        warningLine.path = path
    }

    private func fireVolley() -> [Bullet] {
        let origin = muzzle
        let speed: CGFloat = encounter == .ironclad ? 360 : 440
        let dx = lockedTarget.x - origin.x, dy = lockedTarget.y - origin.y
        let flightTime = hypot(dx, dy) / speed
        let arc = encounter == .ironclad ? 0.5 * GameConfig.tankShellGravity * flightTime * flightTime : 0
        let angle = atan2(dy + arc, dx)
        let count = isEnraged ? 5 : 3
        let spread: CGFloat = encounter == .ironclad ? 0.19 : 0.14
        var shots: [Bullet] = []
        for index in 0..<count {
            let aim = angle + CGFloat(index - count / 2) * spread
            let shot = Bullet(owner: .enemy, direction: CGVector(dx: cos(aim), dy: sin(aim)), speed: speed,
                              kind: encounter == .ironclad ? .shell : .bullet)
            if encounter == .stormCrow { shot.setScale(1.7) }
            shot.position = origin
            shots.append(shot)
        }
        let flash = Effects.fireball(radius: 15, duration: 0.16)
        flash.position = CGPoint(x: origin.x - position.x, y: origin.y - position.y); addChild(flash)
        volleyIndex += 1; volleysRemaining -= 1
        if volleysRemaining > 0 {
            phaseRemaining = 0.24
        } else {
            phase = .recovering
            phaseRemaining = isEnraged ? 1.7 : 2.5
        }
        return shots
    }

    func intersectsBlast(at point: CGPoint, radius: CGFloat) -> Bool {
        let center = CGPoint(x: position.x + hitboxCenter.x, y: position.y + hitboxCenter.y)
        let dx = max(0, abs(point.x - center.x) - hitboxSize.width / 2)
        let dy = max(0, abs(point.y - center.y) - hitboxSize.height / 2)
        return hypot(dx, dy) <= radius
    }

    @discardableResult
    func takeDamage(_ amount: Int) -> Bool {
        guard !isDefeated, amount > 0 else { return false }
        health = max(0, health - amount)
        rig.run(.sequence([.fadeAlpha(to: 0.45, duration: 0.045), .fadeIn(withDuration: 0.08)]), withKey: "damageFlash")
        guard isDefeated else { return false }
        phase = .defeated; isEngaged = false; warningLine.isHidden = true
        physicsBody?.categoryBitMask = PhysicsCategory.none
        physicsBody?.contactTestBitMask = PhysicsCategory.none
        physicsBody?.velocity = .zero
        let blast = Effects.fireball(radius: 165, duration: 1.2)
        blast.zPosition = 12; addChild(blast)
        rig.run(.group([.moveBy(x: 0, y: -85, duration: 1.2), .rotate(byAngle: -0.22, duration: 1.2), .fadeOut(withDuration: 1.4)]))
        run(.sequence([.wait(forDuration: 1.5), .removeFromParent()]))
        return true
    }
}
