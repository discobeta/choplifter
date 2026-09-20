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

    // MARK: - Properties
    var state: HostageState = .inBuilding

    /// Called when the hostage is ready to board the helicopter.
    var onBoard: (() -> Void)?

    // MARK: - Init

    override init() {
        super.init()
        buildVisual()
        isHidden = true
        zPosition = 2
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Visual setup

    private enum Headgear: CaseIterable {
        case helmet, cap, bandana, bare
    }

    /// Randomised outfit so a crowd of hostages doesn't look like clones.
    private struct Look {
        let skin: UIColor
        let hair: UIColor
        let shirt: UIColor
        let pants: UIColor
        let headgear: Headgear

        static func random() -> Look {
            let skins = [
                UIColor(red: 0.96, green: 0.82, blue: 0.66, alpha: 1.0),
                UIColor(red: 0.85, green: 0.66, blue: 0.48, alpha: 1.0),
                UIColor(red: 0.60, green: 0.42, blue: 0.28, alpha: 1.0)
            ]
            let hairs = [
                UIColor(red: 0.16, green: 0.10, blue: 0.06, alpha: 1.0),
                UIColor(red: 0.45, green: 0.28, blue: 0.14, alpha: 1.0),
                UIColor(red: 0.82, green: 0.68, blue: 0.36, alpha: 1.0),
                UIColor(red: 0.30, green: 0.30, blue: 0.32, alpha: 1.0)
            ]
            let shirts = [
                UIColor(red: 0.42, green: 0.50, blue: 0.28, alpha: 1.0),   // olive
                UIColor(red: 0.78, green: 0.70, blue: 0.50, alpha: 1.0),   // khaki
                UIColor(red: 0.92, green: 0.92, blue: 0.88, alpha: 1.0),   // white tee
                UIColor(red: 0.30, green: 0.44, blue: 0.70, alpha: 1.0),   // blue
                UIColor(red: 0.72, green: 0.30, blue: 0.24, alpha: 1.0)    // rust
            ]
            let pants = [
                UIColor(red: 0.30, green: 0.38, blue: 0.22, alpha: 1.0),
                UIColor(red: 0.62, green: 0.52, blue: 0.36, alpha: 1.0),
                UIColor(red: 0.22, green: 0.26, blue: 0.40, alpha: 1.0)
            ]
            return Look(
                skin: skins.randomElement()!,
                hair: hairs.randomElement()!,
                shirt: shirts.randomElement()!,
                pants: pants.randomElement()!,
                headgear: Headgear.allCases.randomElement()!
            )
        }
    }

    private func buildVisual() {
        spriteRoot = SKNode()
        spriteRoot.zPosition = 1
        addChild(spriteRoot)

        let look = Look.random()
        let outline = UIColor(red: 0.12, green: 0.09, blue: 0.08, alpha: 1.0)
        let bootColor = UIColor(red: 0.16, green: 0.12, blue: 0.09, alpha: 1.0)

        // Ground shadow.
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 14, height: 4))
        shadow.fillColor = UIColor(white: 0.0, alpha: 0.35)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -13)
        shadow.zPosition = -1
        spriteRoot.addChild(shadow)

        // Legs swing from the hip; boots ride along as children.
        func makeLeg(x: CGFloat) -> SKNode {
            let leg = SKSpriteNode(color: look.pants, size: CGSize(width: 3.6, height: 8.5))
            leg.anchorPoint = CGPoint(x: 0.5, y: 1)
            leg.position = CGPoint(x: x, y: -4)
            let boot = SKSpriteNode(color: bootColor, size: CGSize(width: 4.4, height: 2.6))
            boot.position = CGPoint(x: 0.4, y: -8.5)
            leg.addChild(boot)
            return leg
        }
        leftLegNode = makeLeg(x: -2)
        rightLegNode = makeLeg(x: 2)
        rightLegNode.zPosition = -0.2
        spriteRoot.addChild(leftLegNode)
        spriteRoot.addChild(rightLegNode)

        // Torso: shirt with a belt and a collar.
        torsoNode = SKNode()
        spriteRoot.addChild(torsoNode)
        let shirt = SKShapeNode(rectOf: CGSize(width: 9.5, height: 9.5), cornerRadius: 2)
        shirt.fillColor = look.shirt
        shirt.strokeColor = outline
        shirt.lineWidth = 0.8
        torsoNode.addChild(shirt)
        let belt = SKSpriteNode(color: outline, size: CGSize(width: 9.5, height: 1.6))
        belt.position = CGPoint(x: 0, y: -4)
        torsoNode.addChild(belt)
        let buckle = SKSpriteNode(color: UIColor(red: 0.85, green: 0.70, blue: 0.30, alpha: 1.0), size: CGSize(width: 1.8, height: 1.6))
        buckle.position = belt.position
        buckle.zPosition = 0.1
        torsoNode.addChild(buckle)
        let collar = SKShapeNode(path: {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: -2.5, y: 4.7))
            p.addLine(to: CGPoint(x: 0, y: 2.6))
            p.addLine(to: CGPoint(x: 2.5, y: 4.7))
            return p
        }())
        collar.strokeColor = outline
        collar.lineWidth = 0.8
        torsoNode.addChild(collar)

        // Arms hang from the shoulders; hands are skin-toned.
        func makeArm(x: CGFloat) -> SKNode {
            let arm = SKSpriteNode(color: look.shirt, size: CGSize(width: 2.8, height: 7.5))
            arm.anchorPoint = CGPoint(x: 0.5, y: 1)
            arm.position = CGPoint(x: x, y: 3.6)
            let hand = SKSpriteNode(color: look.skin, size: CGSize(width: 2.8, height: 2.4))
            hand.position = CGPoint(x: 0, y: -8.2)
            arm.addChild(hand)
            return arm
        }
        leftArmNode = makeArm(x: -5.6)
        rightArmNode = makeArm(x: 5.6)
        leftArmNode.zPosition = -0.1
        torsoNode.addChild(leftArmNode)
        torsoNode.addChild(rightArmNode)

        // Head with a face, plus hair or headgear.
        headNode = SKNode()
        headNode.position = CGPoint(x: 0, y: 8.6)
        torsoNode.addChild(headNode)
        let face = SKShapeNode(circleOfRadius: 4.2)
        face.fillColor = look.skin
        face.strokeColor = outline
        face.lineWidth = 0.8
        headNode.addChild(face)
        let eye = SKSpriteNode(color: outline, size: CGSize(width: 1.2, height: 1.4))
        eye.position = CGPoint(x: 1.8, y: 0.4)
        eye.zPosition = 0.2
        headNode.addChild(eye)

        switch look.headgear {
        case .helmet:
            let helmet = SKShapeNode(path: {
                let p = CGMutablePath()
                p.addArc(center: CGPoint(x: 0, y: 0.6), radius: 5, startAngle: 0, endAngle: .pi, clockwise: false)
                p.closeSubpath()
                return p
            }())
            helmet.fillColor = UIColor(red: 0.34, green: 0.44, blue: 0.24, alpha: 1.0)
            helmet.strokeColor = outline
            helmet.lineWidth = 0.8
            helmet.zPosition = 0.3
            headNode.addChild(helmet)
            let brim = SKSpriteNode(color: UIColor(red: 0.26, green: 0.34, blue: 0.18, alpha: 1.0), size: CGSize(width: 11, height: 1.6))
            brim.position = CGPoint(x: 0, y: 0.6)
            brim.zPosition = 0.3
            headNode.addChild(brim)
        case .cap:
            let crown = SKShapeNode(path: {
                let p = CGMutablePath()
                p.addArc(center: CGPoint(x: 0, y: 1.2), radius: 4.3, startAngle: 0, endAngle: .pi, clockwise: false)
                p.closeSubpath()
                return p
            }())
            crown.fillColor = UIColor(red: 0.72, green: 0.24, blue: 0.20, alpha: 1.0)
            crown.strokeColor = outline
            crown.lineWidth = 0.8
            crown.zPosition = 0.3
            headNode.addChild(crown)
            let peak = SKSpriteNode(color: UIColor(red: 0.55, green: 0.16, blue: 0.14, alpha: 1.0), size: CGSize(width: 5, height: 1.4))
            peak.position = CGPoint(x: 4.5, y: 1.2)
            peak.zPosition = 0.3
            headNode.addChild(peak)
        case .bandana:
            let band = SKSpriteNode(color: UIColor(red: 0.20, green: 0.40, blue: 0.70, alpha: 1.0), size: CGSize(width: 9, height: 2.2))
            band.position = CGPoint(x: 0, y: 2.4)
            band.zPosition = 0.3
            headNode.addChild(band)
            let tail = SKSpriteNode(color: band.color, size: CGSize(width: 3.5, height: 1.4))
            tail.position = CGPoint(x: -5.2, y: 1.6)
            tail.zRotation = -0.5
            tail.zPosition = 0.3
            headNode.addChild(tail)
            let hair = SKShapeNode(path: {
                let p = CGMutablePath()
                p.addArc(center: CGPoint(x: 0, y: 1.6), radius: 4.2, startAngle: 0, endAngle: .pi, clockwise: false)
                p.closeSubpath()
                return p
            }())
            hair.fillColor = look.hair
            hair.strokeColor = .clear
            hair.zPosition = 0.25
            headNode.addChild(hair)
        case .bare:
            let hair = SKShapeNode(path: {
                let p = CGMutablePath()
                p.addArc(center: CGPoint(x: 0, y: 0.8), radius: 4.4, startAngle: -0.15, endAngle: .pi + 0.15, clockwise: false)
                p.closeSubpath()
                return p
            }())
            hair.fillColor = look.hair
            hair.strokeColor = outline
            hair.lineWidth = 0.8
            hair.zPosition = 0.3
            headNode.addChild(hair)
        }

        spriteRoot.setScale(1.15)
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
            guard let heliPos = helicopterPosition else { return }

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
