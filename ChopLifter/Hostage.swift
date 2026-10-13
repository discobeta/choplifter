import SpriteKit

class Hostage: SKNode {

    // MARK: - Visual nodes
    private var spriteRoot: SKNode!
    private var torsoNode: SKNode!
    private var headNode: SKNode!
    private var leftLegNode: SKNode!
    private var rightLegNode: SKNode!
    private var leftArmNode: SKNode!
    private var rightArmNode: SKNode!
    private var isWaving = false
    private static var visualTemplates: [SKNode] = []

    /// Four shared, articulated looks replace thousands of individual vector details.
    /// Warm these before the mission starts so opening a camp only copies small sprite rigs.
    static func prepareVisuals(in view: SKView) {
        guard visualTemplates.isEmpty else { return }
        for index in 0..<4 {
            let person = Hostage(lookIndex: index)
            for joint in [person.leftLegNode!, person.rightLegNode!, person.leftArmNode!,
                          person.rightArmNode!, person.headNode!] {
                Effects.flattenArtwork(in: joint, using: view)
            }
            Effects.flattenArtwork(in: person.torsoNode, using: view,
                                   preserving: [person.leftArmNode, person.rightArmNode, person.headNode])
            person.spriteRoot.removeFromParent()
            visualTemplates.append(person.spriteRoot)
        }
    }

    // MARK: - Properties
    var state: HostageState = .inBuilding

    /// Called when the hostage is ready to board the helicopter.
    var onBoard: (() -> Void)?

    // MARK: - Init

    override init() {
        super.init()
        if let template = Self.visualTemplates.randomElement() {
            spriteRoot = template.copy() as? SKNode
            addChild(spriteRoot)
            torsoNode = spriteRoot.childNode(withName: "torso")
            leftLegNode = spriteRoot.childNode(withName: "leftLeg")
            rightLegNode = spriteRoot.childNode(withName: "rightLeg")
            leftArmNode = torsoNode.childNode(withName: "leftArm")
            rightArmNode = torsoNode.childNode(withName: "rightArm")
            headNode = torsoNode.childNode(withName: "head")
        } else {
            buildVisual()
        }
        isHidden = true
        zPosition = 2
    }

    private init(lookIndex: Int) {
        super.init()
        buildVisual(lookIndex: lookIndex)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Visual setup

    /// Faded prison clothing, varied complexions and unkempt hair distinguish rescued POWs.
    private struct Look {
        let skin: UIColor
        let hair: UIColor
        let shirt: UIColor
        let pants: UIColor
        let striped: Bool
        let rolledSleeves: Bool
        let stubble: Bool

        static func random(outfitIndex: Int? = nil) -> Look {
            let skins = [
                UIColor(red: 0.84, green: 0.70, blue: 0.54, alpha: 1),
                UIColor(red: 0.71, green: 0.53, blue: 0.37, alpha: 1),
                UIColor(red: 0.48, green: 0.35, blue: 0.25, alpha: 1)
            ]
            let hairs = [
                UIColor(red: 0.17, green: 0.13, blue: 0.10, alpha: 1),
                UIColor(red: 0.31, green: 0.23, blue: 0.16, alpha: 1),
                UIColor(red: 0.43, green: 0.39, blue: 0.30, alpha: 1),
                UIColor(red: 0.34, green: 0.33, blue: 0.30, alpha: 1)
            ]
            let outfits: [(shirt: UIColor, pants: UIColor, striped: Bool)] = [
                (.init(red: 0.57, green: 0.53, blue: 0.40, alpha: 1),
                 .init(red: 0.39, green: 0.37, blue: 0.29, alpha: 1), false),
                (.init(red: 0.32, green: 0.34, blue: 0.32, alpha: 1),
                 .init(red: 0.25, green: 0.27, blue: 0.25, alpha: 1), false),
                (.init(red: 0.57, green: 0.46, blue: 0.43, alpha: 1),
                 .init(red: 0.47, green: 0.40, blue: 0.37, alpha: 1), true),
                (.init(red: 0.62, green: 0.60, blue: 0.52, alpha: 1),
                 .init(red: 0.38, green: 0.39, blue: 0.35, alpha: 1), false)
            ]
            let outfit = outfitIndex.map { outfits[$0] } ?? outfits.randomElement()!
            return Look(skin: skins.randomElement()!, hair: hairs.randomElement()!,
                        shirt: outfit.shirt, pants: outfit.pants, striped: outfit.striped,
                        rolledSleeves: Bool.random(), stubble: Bool.random())
        }
    }

    private func buildVisual(lookIndex: Int? = nil) {
        spriteRoot = SKNode()
        spriteRoot.name = "prisonerVisual"
        spriteRoot.zPosition = 1
        addChild(spriteRoot)

        let look = Look.random(outfitIndex: lookIndex)
        let outline = UIColor(red: 0.18, green: 0.17, blue: 0.13, alpha: 1)
        let rubber = UIColor(red: 0.16, green: 0.17, blue: 0.15, alpha: 1)
        let fadedThread = UIColor(red: 0.75, green: 0.71, blue: 0.60, alpha: 0.55)

        func line(_ points: [CGPoint], color: UIColor, width: CGFloat = 0.45) -> SKShapeNode {
            let path = CGMutablePath()
            if let first = points.first {
                path.move(to: first)
                for point in points.dropFirst() { path.addLine(to: point) }
            }
            let node = SKShapeNode(path: path)
            node.strokeColor = color; node.lineWidth = width
            node.lineCap = .round; node.lineJoin = .round
            return node
        }

        let shadow = SKShapeNode(ellipseOf: CGSize(width: 11, height: 2.5))
        shadow.fillColor = UIColor(white: 0, alpha: 0.25)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -13.2)
        shadow.zPosition = -1
        spriteRoot.addChild(shadow)

        // Loose trousers end above exposed ankles and thin rubber sandals.
        func makeLeg(x: CGFloat) -> SKNode {
            let leg = SKNode()
            leg.position = CGPoint(x: x, y: -4)
            let trousers = SKShapeNode(rectOf: CGSize(width: 3.1, height: 7.7), cornerRadius: 0.6)
            trousers.position.y = -3.85
            trousers.fillColor = look.pants; trousers.strokeColor = outline; trousers.lineWidth = 0.4
            leg.addChild(trousers)
            if look.striped {
                for stripeX: CGFloat in [-0.7, 0.6] {
                    leg.addChild(line([CGPoint(x: stripeX, y: -0.5), CGPoint(x: stripeX, y: -7.1)],
                                      color: fadedThread, width: 0.35))
                }
            }
            let foot = SKShapeNode(rectOf: CGSize(width: 3.5, height: 1.9), cornerRadius: 0.6)
            foot.position = CGPoint(x: 0.3, y: -8.35)
            foot.fillColor = look.skin; foot.strokeColor = .clear
            leg.addChild(foot)
            let sole = SKSpriteNode(color: rubber, size: CGSize(width: 4, height: 0.8))
            sole.position = CGPoint(x: 0.4, y: -9.4)
            leg.addChild(sole)
            leg.addChild(line([CGPoint(x: -0.5, y: -8), CGPoint(x: 0.4, y: -9.1),
                              CGPoint(x: 1.4, y: -8.2)], color: rubber, width: 0.55))
            return leg
        }
        leftLegNode = makeLeg(x: -1.8)
        rightLegNode = makeLeg(x: 1.8)
        rightLegNode.zPosition = -0.2
        spriteRoot.addChild(leftLegNode); spriteRoot.addChild(rightLegNode)

        torsoNode = SKNode()
        torsoNode.zRotation = -0.045
        spriteRoot.addChild(torsoNode)
        let shirtPath = CGMutablePath()
        shirtPath.move(to: CGPoint(x: -3.5, y: 4.6))
        shirtPath.addLine(to: CGPoint(x: 3.5, y: 4.6))
        shirtPath.addLine(to: CGPoint(x: 4, y: -4.6))
        shirtPath.addLine(to: CGPoint(x: 1.9, y: -4.1))
        shirtPath.addLine(to: CGPoint(x: 0.6, y: -4.8))
        shirtPath.addLine(to: CGPoint(x: -1.2, y: -4.3))
        shirtPath.addLine(to: CGPoint(x: -3.9, y: -4.7))
        shirtPath.closeSubpath()
        let shirt = SKShapeNode(path: shirtPath)
        shirt.fillColor = look.shirt; shirt.strokeColor = outline; shirt.lineWidth = 0.5
        torsoNode.addChild(shirt)
        if look.striped {
            for x: CGFloat in [-2.6, -0.9, 0.9, 2.6] {
                torsoNode.addChild(line([CGPoint(x: x, y: 3.7), CGPoint(x: x, y: -3.7)],
                                       color: fadedThread, width: 0.55))
            }
        }
        torsoNode.addChild(line([CGPoint(x: -2.2, y: 4.5), CGPoint(x: 0, y: 2.4),
                                 CGPoint(x: 2.2, y: 4.5)], color: outline, width: 0.55))
        torsoNode.addChild(line([CGPoint(x: 0, y: 2.4), CGPoint(x: 0.3, y: -2.8)],
                               color: outline.withAlphaComponent(0.5)))

        // Small fabric repair and worn seams read as captivity clothing at close range.
        let patch = SKShapeNode(rectOf: CGSize(width: 2.5, height: 2), cornerRadius: 0.15)
        patch.position = CGPoint(x: -1.8, y: -1.4); patch.zRotation = 0.12
        patch.fillColor = UIColor(red: 0.39, green: 0.37, blue: 0.30, alpha: 0.8)
        patch.strokeColor = fadedThread; patch.lineWidth = 0.3
        torsoNode.addChild(patch)
        torsoNode.addChild(line([CGPoint(x: 1, y: -3.3), CGPoint(x: 2.5, y: -3.7),
                                 CGPoint(x: 3.2, y: -3.3)], color: fadedThread))

        func makeArm(x: CGFloat) -> SKNode {
            let arm = SKNode()
            arm.position = CGPoint(x: x, y: 3.5)
            let skin = SKShapeNode(rectOf: CGSize(width: 2.1, height: 8), cornerRadius: 0.85)
            skin.position.y = -4.1; skin.fillColor = look.skin; skin.strokeColor = .clear
            arm.addChild(skin)
            let sleeveLength: CGFloat = look.rolledSleeves ? 4.3 : 6.6
            let sleeve = SKShapeNode(rectOf: CGSize(width: 2.7, height: sleeveLength), cornerRadius: 0.6)
            sleeve.position.y = -sleeveLength / 2
            sleeve.fillColor = look.shirt; sleeve.strokeColor = outline; sleeve.lineWidth = 0.4
            arm.addChild(sleeve)
            arm.addChild(line([CGPoint(x: -1, y: -sleeveLength + 0.6),
                              CGPoint(x: 1, y: -sleeveLength + 0.6)], color: fadedThread))
            let hand = SKShapeNode(ellipseOf: CGSize(width: 2.1, height: 2.2))
            hand.position.y = -8.1; hand.fillColor = look.skin; hand.strokeColor = .clear
            arm.addChild(hand)
            return arm
        }
        leftArmNode = makeArm(x: -4.5)
        rightArmNode = makeArm(x: 4.5)
        leftArmNode.zPosition = -0.1
        torsoNode.addChild(leftArmNode); torsoNode.addChild(rightArmNode)

        // Bare head, subdued expression and uneven hair replace military headgear.
        headNode = SKNode()
        headNode.position = CGPoint(x: 0.35, y: 8.6)
        torsoNode.addChild(headNode)
        let neck = SKSpriteNode(color: look.skin, size: CGSize(width: 2.4, height: 2.5))
        neck.position.y = -3.5; headNode.addChild(neck)
        let face = SKShapeNode(ellipseOf: CGSize(width: 6.7, height: 7.6))
        face.fillColor = look.skin; face.strokeColor = outline; face.lineWidth = 0.45
        headNode.addChild(face)
        headNode.addChild(line([CGPoint(x: 1.1, y: 0.7), CGPoint(x: 2.2, y: 0.5)],
                              color: outline, width: 0.55))
        headNode.addChild(line([CGPoint(x: 1.1, y: -1.9), CGPoint(x: 2, y: -2)],
                              color: outline.withAlphaComponent(0.65), width: 0.4))
        if look.stubble {
            let stubble = SKShapeNode(ellipseOf: CGSize(width: 4.9, height: 2.7))
            stubble.position = CGPoint(x: 0.2, y: -1.8)
            stubble.fillColor = look.hair.withAlphaComponent(0.22); stubble.strokeColor = .clear
            headNode.addChild(stubble)
        }
        let hairPath = CGMutablePath()
        let hairPoints = [CGPoint(x: -3.1, y: 0.8), CGPoint(x: -3.4, y: 2.8),
                          CGPoint(x: -2, y: 3.6), CGPoint(x: -1.1, y: 4),
                          CGPoint(x: 0, y: 3.5), CGPoint(x: 1.1, y: 3.9),
                          CGPoint(x: 2.9, y: 2.7), CGPoint(x: 3.1, y: 1.9),
                          CGPoint(x: 1.3, y: 2.4), CGPoint(x: -0.5, y: 2.6),
                          CGPoint(x: -2, y: 1.7)]
        hairPath.addLines(between: hairPoints); hairPath.closeSubpath()
        let hair = SKShapeNode(path: hairPath)
        hair.fillColor = look.hair; hair.strokeColor = .clear
        headNode.addChild(hair)

        spriteRoot.setScale(GameConfig.hostageVisualScale)
        spriteRoot.position.y = 13.8 * GameConfig.hostageVisualScale - GameConfig.hostageSize.height / 2
        torsoNode.name = "torso"
        leftLegNode.name = "leftLeg"; rightLegNode.name = "rightLeg"
        leftArmNode.name = "leftArm"; rightArmNode.name = "rightArm"
        headNode.name = "head"
        rightArmNode.zPosition = 0.1; headNode.zPosition = 0.1
    }

    // MARK: - Animation

    /// Raises an arm and waves it at the chopper.
    private func setWaving(_ waving: Bool) {
        guard waving != isWaving else { return }
        isWaving = waving
        rightArmNode.removeAction(forKey: "wave")
        if waving {
            rightArmNode.run(SKAction.sequence([
                SKAction.rotate(toAngle: 2.7, duration: 0.15),
                SKAction.repeatForever(SKAction.sequence([
                    SKAction.rotate(toAngle: 2.35, duration: 0.22),
                    SKAction.rotate(toAngle: 3.0, duration: 0.22)
                ]))
            ]), withKey: "wave")
        } else {
            rightArmNode.run(SKAction.rotate(toAngle: 0, duration: 0.15), withKey: "wave")
        }
    }

    private func animateWalk() {
        let t = CACurrentMediaTime() * 11.0
        let swing = CGFloat(sin(t))
        torsoNode.position.y = CGFloat(abs(sin(t)) * 1.2)
        leftLegNode.zRotation = swing * 0.45
        rightLegNode.zRotation = -swing * 0.45
        leftArmNode.zRotation = -swing * 0.35
        rightArmNode.zRotation = swing * 0.35
    }

    private func standStill() {
        torsoNode.position.y = 0
        leftLegNode.zRotation = 0
        rightLegNode.zRotation = 0
        leftArmNode.zRotation = 0
    }

    // MARK: - State management

    func release(at releasePosition: CGPoint) {
        position = releasePosition
        state = .released
        isHidden = false

        // Set up physics body
        let body = SKPhysicsBody(rectangleOf: GameConfig.hostageSize)
        body.isDynamic = true
        body.allowsRotation = false
        body.affectedByGravity = true
        body.categoryBitMask = PhysicsCategory.hostage
        body.contactTestBitMask = PhysicsCategory.playerBullet | PhysicsCategory.enemyBullet | PhysicsCategory.helicopter
        body.collisionBitMask = PhysicsCategory.ground
        physicsBody = body
    }

    func update(deltaTime: TimeInterval, helicopterPosition: CGPoint?, helicopterCanBoard: Bool) {
        switch state {
        case .released:
            // Stand still; wait for helicopter to land nearby
            physicsBody?.velocity = CGVector(dx: 0, dy: physicsBody?.velocity.dy ?? 0)
            standStill()
            if let heliPos = helicopterPosition {
                let distance = abs(heliPos.x - position.x)
                // Face the chopper and flag it down once it is close.
                spriteRoot.xScale = (heliPos.x >= position.x ? 1 : -1) * abs(spriteRoot.xScale)
                setWaving(distance < 520)
                if helicopterCanBoard && distance < GameConfig.hostageBoardingRange {
                    state = .walking
                    setWaving(false)
                }
            } else {
                setWaving(false)
            }

        case .walking:
            guard let heliPos = helicopterPosition, helicopterCanBoard else {
                state = .released
                physicsBody?.velocity.dx = 0
                standStill()
                return
            }

            let direction: CGFloat = heliPos.x > position.x ? 1.0 : -1.0
            let moveSpeed = GameConfig.hostageWalkSpeed
            position.x += direction * moveSpeed * CGFloat(deltaTime)
            spriteRoot.xScale = direction * abs(spriteRoot.xScale)

            // Keep on ground
            if position.y < GameConfig.groundLevel + GameConfig.hostageSize.height / 2 {
                position.y = GameConfig.groundLevel + GameConfig.hostageSize.height / 2
            }

            animateWalk()

            let distanceToHeli = abs(heliPos.x - position.x)
            if distanceToHeli < 30 {
                state = .boarding
                board()
            }

        case .boarding:
            // Handled in board()
            break

        default:
            break
        }
    }

    private func board() {
        onBoard?()
        state = .onboard

        // Shrink and disappear
        let shrink = SKAction.scale(to: 0.1, duration: 0.2)
        let fadeOut = SKAction.fadeOut(withDuration: 0.1)
        let remove = SKAction.removeFromParent()
        run(SKAction.sequence([SKAction.group([shrink, fadeOut]), remove]))
    }

    // MARK: - Kill

    func kill() {
        guard state != .dead && state != .onboard && state != .rescued else { return }
        state = .dead
        physicsBody?.categoryBitMask = PhysicsCategory.none
        physicsBody?.contactTestBitMask = PhysicsCategory.none

        // Red burst effect
        let burst = SKShapeNode(circleOfRadius: 10)
        burst.fillColor = .red
        burst.strokeColor = .clear
        burst.zPosition = 10
        burst.position = .zero
        addChild(burst)

        let expand = SKAction.scale(to: 2.0, duration: 0.2)
        let fade = SKAction.fadeOut(withDuration: 0.3)
        burst.run(SKAction.sequence([SKAction.group([expand, fade]), SKAction.removeFromParent()]))

        // Flash sprite red and fade out
        colorizeSprite(spriteRoot, color: .red)
        let bodyFade = SKAction.fadeOut(withDuration: 0.5)
        let remove = SKAction.removeFromParent()
        run(SKAction.sequence([bodyFade, remove]))
    }

    // MARK: - Rescue

    func rescue() {
        state = .rescued
    }

    private func colorizeSprite(_ node: SKNode, color: UIColor) {
        for child in node.children {
            if let sprite = child as? SKSpriteNode {
                sprite.color = color
                sprite.colorBlendFactor = 1.0
            } else if let shape = child as? SKShapeNode {
                if shape.fillColor != .clear { shape.fillColor = color }
                if shape.strokeColor != .clear { shape.strokeColor = color }
            }
            colorizeSprite(child, color: color)
        }
    }
}
