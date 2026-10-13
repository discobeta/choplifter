import SpriteKit

/// The cleaned reference body is left-facing. Rotors animate independently of the artwork.
enum HelicopterSprite {
    static let animationKey = "helicopterRotors"
    static let turnAnimationKey = "helicopterTurn"
    private static let texture: SKTexture = {
        let texture = SKTexture(imageNamed: "campaign_helicopter")
        texture.filteringMode = .linear
        return texture
    }()

    /// Measured landmarks in the three transparent views, from shallow yaw to head-on.
    /// Each crop has its own padding; align by mast and skids, never by image bounds.
    private struct TurnPose {
        let texture: SKTexture
        let height: CGFloat
        let hub: CGPoint
        let skidY: CGFloat
        let tail: CGPoint?
        let muzzle: CGPoint
        let exhaust: CGPoint
    }

    private static let turnPoses: [TurnPose] = {
        let sheet = SKTexture(imageNamed: "campaign_helicopter_turn")
        func pose(top: CGFloat, height: CGFloat, hub: CGPoint, skidY: CGFloat,
                  tail: CGPoint?, muzzle: CGPoint, exhaust: CGPoint) -> TurnPose {
            let crop = SKTexture(rect: CGRect(x: 0, y: 1 - (top + height) / 1536,
                                              width: 1, height: height / 1536), in: sheet)
            crop.filteringMode = .linear
            return TurnPose(texture: crop, height: height, hub: hub, skidY: skidY,
                            tail: tail, muzzle: muzzle, exhaust: exhaust)
        }
        return [
            pose(top: 0, height: 543, hub: CGPoint(x: 361, y: 42), skidY: 534,
                 tail: CGPoint(x: 964, y: 117), muzzle: CGPoint(x: 48, y: 400),
                 exhaust: CGPoint(x: 586, y: 235)),
            pose(top: 543, height: 505, hub: CGPoint(x: 490, y: 19), skidY: 492,
                 tail: CGPoint(x: 824, y: 96), muzzle: CGPoint(x: 251, y: 350),
                 exhaust: CGPoint(x: 616, y: 187)),
            pose(top: 1048, height: 488, hub: CGPoint(x: 511, y: 17), skidY: 459,
                 tail: nil, muzzle: CGPoint(x: 511, y: 370),
                 exhaust: CGPoint(x: 511, y: 145))
        ]
    }()

    static func size(width: CGFloat) -> CGSize {
        let sourceSize = texture.size()
        return CGSize(width: width, height: width * sourceSize.height / sourceSize.width)
    }

    /// Normalized coordinates measured on the source PNG, with its origin at the top left.
    static func point(x: CGFloat, y: CGFloat, in size: CGSize) -> CGPoint {
        CGPoint(x: (x - 0.5) * size.width, y: (0.5 - y) * size.height)
    }

    static func makeNode(width: CGFloat, facing: FacingDirection) -> SKSpriteNode {
        let sprite = SKSpriteNode(texture: texture, size: size(width: width))
        sprite.userData = NSMutableDictionary()
        sprite.userData?["helicopterWidth"] = width
        let rotors = SKNode()
        rotors.name = "rotors"
        rotors.zPosition = 1
        sprite.addChild(rotors)

        let mainHub = point(x: 0.319, y: 0.122, in: sprite.size)
        let halfSpan = width * 0.35
        let bladeColor = UIColor(white: 0.30, alpha: 1)
        let outline = UIColor(white: 0.12, alpha: 1)
        let mainBlade = SKShapeNode(rectOf: CGSize(width: halfSpan * 2, height: width * 0.006), cornerRadius: 1)
        mainBlade.fillColor = bladeColor
        mainBlade.strokeColor = outline
        mainBlade.lineWidth = width * 0.0025
        mainBlade.position = mainHub
        mainBlade.name = "mainBlade"
        rotors.addChild(mainBlade)

        let hub = SKShapeNode(circleOfRadius: width * 0.007)
        hub.name = "mainHub"
        hub.position = mainHub
        hub.fillColor = bladeColor
        hub.strokeColor = outline
        hub.lineWidth = width * 0.0025
        hub.zPosition = 2
        rotors.addChild(hub)

        let tail = SKNode()
        tail.name = "tailBlades"
        tail.position = point(x: 0.972, y: 0.222, in: sprite.size)
        rotors.addChild(tail)
        let tailBlade = SKShapeNode(rectOf: CGSize(width: width * 0.12, height: width * 0.009), cornerRadius: 1)
        tailBlade.fillColor = UIColor(white: 0.47, alpha: 1)
        tailBlade.strokeColor = outline
        tailBlade.lineWidth = width * 0.0025
        tail.addChild(tailBlade)
        animate(sprite, facing: facing)
        return sprite
    }

    static func animate(_ sprite: SKSpriteNode, facing: FacingDirection, turning: Bool = false) {
        let targetFrame = facing == .left ? 0 : 6
        let startFrame = sprite.userData?["yawFrame"] as? Int ?? targetFrame
        sprite.removeAction(forKey: turnAnimationKey)
        if turning && startFrame != targetFrame {
            let turn = SKAction.customAction(withDuration: GameConfig.helicopterTurnDuration) { node, elapsed in
                guard let sprite = node as? SKSpriteNode else { return }
                let progress = min(1, CGFloat(elapsed) / CGFloat(GameConfig.helicopterTurnDuration))
                let frame = Int((CGFloat(startFrame) + CGFloat(targetFrame - startFrame) * progress).rounded())
                applyPose(frame, to: sprite)
            }
            sprite.run(.sequence([
                turn,
                .run { [weak sprite] in
                    guard let sprite else { return }
                    applyPose(targetFrame, to: sprite)
                }
            ]), withKey: turnAnimationKey)
        } else {
            applyPose(targetFrame, to: sprite)
        }
        // Turning changes facing without restarting the rotor phase.
        guard sprite.action(forKey: animationKey) == nil,
              let mainBlade = sprite.childNode(withName: "rotors/mainBlade"),
              let tail = sprite.childNode(withName: "rotors/tailBlades") else { return }
        let spin = SKAction.customAction(withDuration: 3600) { _, elapsed in
            let phase = elapsed * GameConfig.rotorSpeedFlying * 2 * .pi
            mainBlade.xScale = max(0.08, abs(cos(phase)))
            mainBlade.zRotation = sin(phase) * 0.025
            tail.zRotation = -phase * 4
        }
        sprite.run(.repeatForever(spin), withKey: animationKey)
    }

    private static func applyPose(_ frame: Int, to sprite: SKSpriteNode) {
        let width = sprite.userData?["helicopterWidth"] as? CGFloat ?? 210
        let sideSize = size(width: width)
        let sideHub = point(x: 0.319, y: 0.122, in: sideSize)
        let mirrored = frame > 3
        let angleFrame = min(frame, 6 - frame)
        sprite.userData?["yawFrame"] = frame
        // Mirroring selects the opposite views; the aircraft is never flattened.
        sprite.xScale = mirrored ? -1 : 1

        let hub: CGPoint
        let tail: CGPoint?
        let muzzle: CGPoint
        let exhaust: CGPoint
        if angleFrame == 0 {
            sprite.texture = texture
            sprite.size = sideSize
            sprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            hub = sideHub
            tail = point(x: 0.972, y: 0.222, in: sideSize)
            muzzle = point(x: 0.013, y: 0.75, in: sideSize)
            exhaust = point(x: 0.535, y: 0.407, in: sideSize)
        } else {
            let pose = turnPoses[angleFrame - 1]
            let scale = sideSize.height * (0.846 - 0.122) / (pose.skidY - pose.hub.y)
            let yaw = CGFloat(angleFrame) * .pi / 6
            hub = CGPoint(x: sideHub.x * cos(yaw), y: sideHub.y)
            let poseSize = CGSize(width: 1024 * scale, height: pose.height * scale)
            sprite.texture = pose.texture
            sprite.size = poseSize
            sprite.anchorPoint = CGPoint(x: pose.hub.x / 1024 - hub.x / poseSize.width,
                                         y: 1 - pose.hub.y / pose.height - hub.y / poseSize.height)
            func local(_ pixel: CGPoint) -> CGPoint {
                CGPoint(x: hub.x + (pixel.x - pose.hub.x) * scale,
                        y: hub.y - (pixel.y - pose.hub.y) * scale)
            }
            tail = pose.tail.map(local)
            muzzle = local(pose.muzzle)
            exhaust = local(pose.exhaust)
        }
        sprite.childNode(withName: "rotors/mainBlade")?.position = hub
        sprite.childNode(withName: "rotors/mainHub")?.position = hub
        let tailNode = sprite.childNode(withName: "rotors/tailBlades")
        tailNode?.isHidden = tail == nil
        if let tail { tailNode?.position = tail }
        sprite.childNode(withName: "muzzleFlash")?.position = muzzle
        let plume = sprite.childNode(withName: "boostFlame")
        plume?.position = exhaust
        plume?.alpha = angleFrame == 3 ? 0 : 1
    }
}

class Helicopter: SKNode {

    // MARK: - Visual nodes

    private var bodyNode: SKSpriteNode!
    private var boostFlame: SKNode!
    private var muzzleFlash: SKShapeNode!

    private let spriteSize = HelicopterSprite.size(width: 210)

    // MARK: - Properties

    var state: HeliState = .flying
    var facing: FacingDirection = .right
    var health: Int = GameConfig.helicopterHealth
    var passengers: Int = 0
    var isInvulnerable: Bool = false
    private(set) var isFiring: Bool = false

    /// Called once the full crash animation (fall, impact, burn-out) has played.
    var onCrashComplete: (() -> Void)?

    // MARK: - Boost

    private(set) var boostTimeRemaining: TimeInterval = 0
    private(set) var boostCooldownRemaining: TimeInterval = 0

    /// Direction a boost surges toward, in input units (-1...1 per axis). Zero means the boost
    /// only multiplies whatever the player is already steering.
    private(set) var boostDirection: CGVector = .zero

    var isBoosting: Bool { boostTimeRemaining > 0 }
    var canBoost: Bool { state == .flying && !isBoosting && boostCooldownRemaining <= 0 }

    /// Fraction for the HUD meter: boost left while boosting, otherwise recharge progress (1 = ready).
    var boostMeterFraction: CGFloat {
        if isBoosting {
            return CGFloat(boostTimeRemaining / GameConfig.boostDuration)
        }
        return CGFloat(1 - boostCooldownRemaining / GameConfig.boostCooldown)
    }

    /// Starts a boost if one is available. Returns whether it started.
    /// Pass a `direction` to surge that way for the whole boost, even with no steering input.
    @discardableResult
    func tryBoost(direction: CGVector = .zero) -> Bool {
        guard canBoost else { return false }
        boostTimeRemaining = GameConfig.boostDuration
        boostDirection = direction
        updateRotorSpeed()
        boostFlame.isHidden = false
        return true
    }

    /// Advances boost timers; call once per frame.
    func update(deltaTime: TimeInterval) {
        transitionCooldown = max(0, transitionCooldown - deltaTime)
        if boostTimeRemaining > 0 {
            boostTimeRemaining -= deltaTime
            if boostTimeRemaining <= 0 {
                boostTimeRemaining = 0
                boostCooldownRemaining = GameConfig.boostCooldown
                endBoostVisuals()
            }
        } else if boostCooldownRemaining > 0 {
            boostCooldownRemaining = max(0, boostCooldownRemaining - deltaTime)
        }
    }

    private func endBoostVisuals() {
        boostDirection = .zero
        boostFlame.isHidden = true
        if state != .destroyed {
            updateRotorSpeed()
        }
    }

    private func cancelBoost() {
        boostTimeRemaining = 0
        boostCooldownRemaining = 0
        endBoostVisuals()
    }

    private var transitionCooldown: TimeInterval = 0
    private var currentTiltAngle: CGFloat = 0

    // MARK: - Computed properties

    var isGrounded: Bool { state == .grounded }
    var isFull: Bool { passengers >= GameConfig.maxPassengers }
    var canBoard: Bool { isGrounded && !isFull && state != .destroyed }
    var maxHealth: Int { GameConfig.helicopterHealth }

    // MARK: - Init

    override init() {
        super.init()
        buildVisual()
        setupPhysics()
        zPosition = 5
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Visual setup

    private func buildVisual() {
        bodyNode = HelicopterSprite.makeNode(width: spriteSize.width, facing: facing)
        bodyNode.name = "heliBody"
        // Align the bottom of the skids in the padded PNG with the landing surface.
        bodyNode.position.y = spriteSize.height * (0.846 - 0.5) - 25
        addChild(bodyNode)

        boostFlame = buildBoostFlame()
        boostFlame.name = "boostFlame"
        boostFlame.isHidden = true
        bodyNode.addChild(boostFlame)

        let flashPath = CGMutablePath()
        flashPath.move(to: CGPoint(x: 0, y: 3))
        flashPath.addLine(to: CGPoint(x: 20, y: 0))
        flashPath.addLine(to: CGPoint(x: 0, y: -3))
        flashPath.closeSubpath()
        muzzleFlash = SKShapeNode(path: flashPath)
        muzzleFlash.name = "muzzleFlash"
        muzzleFlash.fillColor = .yellow
        muzzleFlash.strokeColor = .orange
        muzzleFlash.isHidden = true
        bodyNode.addChild(muzzleFlash)

        updateVisual()
    }

    /// Exhaust plume that streams back from the turbine outlet while boosting.
    private func buildBoostFlame() -> SKNode {
        let container = SKNode()
        container.position = HelicopterSprite.point(x: 0.535, y: 0.407, in: spriteSize)
        container.xScale = -1
        container.zPosition = -0.5

        func plume(length: CGFloat, thickness: CGFloat, color: UIColor) -> SKShapeNode {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: thickness / 2))
            path.addQuadCurve(to: CGPoint(x: -length, y: 0), control: CGPoint(x: -length * 0.5, y: thickness * 0.9))
            path.addQuadCurve(to: CGPoint(x: 0, y: -thickness / 2), control: CGPoint(x: -length * 0.5, y: -thickness * 0.9))
            path.closeSubpath()
            let node = SKShapeNode(path: path)
            node.fillColor = color
            node.strokeColor = .clear
            return node
        }

        let outer = plume(length: 74, thickness: 18, color: UIColor(red: 1.0, green: 0.42, blue: 0.08, alpha: 0.85))
        let inner = plume(length: 40, thickness: 8, color: UIColor(red: 1.0, green: 0.85, blue: 0.35, alpha: 0.95))
        container.addChild(outer)
        container.addChild(inner)

        // Flicker: rapid random length changes.
        let flicker = SKAction.repeatForever(SKAction.sequence([
            SKAction.run { outer.xScale = CGFloat.random(in: 0.75...1.25); inner.xScale = CGFloat.random(in: 0.7...1.2) },
            SKAction.wait(forDuration: 0.04)
        ]))
        container.run(flicker)
        return container
    }

    /// Body, rotors, muzzle, and exhaust share the same facing transform.
    private func updateVisual(turning: Bool = false) {
        guard state != .destroyed else { return }
        HelicopterSprite.animate(bodyNode, facing: facing, turning: turning)
        updateRotorSpeed()
        muzzleFlash.xScale = -1
    }

    private func updateRotorSpeed() {
        let speed = isBoosting ? GameConfig.rotorSpeedBoosting
            : (isGrounded || state == .destroyed ? GameConfig.rotorSpeedGrounded : GameConfig.rotorSpeedFlying)
        bodyNode.action(forKey: HelicopterSprite.animationKey)?.speed = speed / GameConfig.rotorSpeedFlying
    }

    private func setupPhysics() {
        let physSize = CGSize(width: 180 * 0.65, height: 88 * 0.65)
        let body = SKPhysicsBody(rectangleOf: physSize)
        body.isDynamic = true
        body.allowsRotation = false
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.helicopter
        body.contactTestBitMask = PhysicsCategory.ground | PhysicsCategory.enemyBullet | PhysicsCategory.hostage
        body.collisionBitMask = PhysicsCategory.ground
        physicsBody = body
    }

    // MARK: - Movement

    func applyMovement(dx inputX: CGFloat, dy inputY: CGFloat, deltaTime: TimeInterval) {
        guard state != .destroyed else { return }

        // A directional boost carries the chopper that way even after the finger leaves the pad.
        var dx = inputX
        var dy = inputY
        if isBoosting && (boostDirection.dx != 0 || boostDirection.dy != 0) {
            dx = max(-1, min(1, dx + boostDirection.dx))
            dy = max(-1, min(1, dy + boostDirection.dy))
        }

        if isGrounded {
            if dy > 0 {
                takeOff()
            } else {
                return
            }
        }

        if dx < -0.3 {
            setFacing(.left)
        } else if dx > 0.3 {
            setFacing(.right)
        }

        let speed = GameConfig.helicopterSpeed * (isBoosting ? GameConfig.boostSpeedMultiplier : 1)
        var newX = position.x + dx * speed * CGFloat(deltaTime)
        var newY = position.y + dy * speed * CGFloat(deltaTime)

        if dy <= 0 && !isGrounded {
            newY -= 120.0 * CGFloat(deltaTime)
        }

        let minY = GameConfig.groundLevel + 20
        let maxY = GameConfig.sceneSize.height - 50
        newX = max(0, min(newX, GameConfig.worldWidth))
        newY = max(minY, min(newY, maxY))

        position = CGPoint(x: newX, y: newY)
        updateTilt(dx: dx, deltaTime: deltaTime)
    }

    // MARK: - Directional Tilt

    private func updateTilt(dx: CGFloat, deltaTime: TimeInterval) {
        let tilt = GameConfig.helicopterTiltAngle * (isBoosting ? GameConfig.boostTiltMultiplier : 1)
        let targetAngle: CGFloat
        if dx > 0.3 {
            targetAngle = -tilt
        } else if dx < -0.3 {
            targetAngle = tilt
        } else {
            targetAngle = 0
        }

        let lerpSpeed = GameConfig.helicopterTiltLerpSpeed * CGFloat(deltaTime)
        currentTiltAngle += (targetAngle - currentTiltAngle) * min(lerpSpeed, 1.0)

        if abs(currentTiltAngle) < 0.001 && targetAngle == 0 {
            currentTiltAngle = 0
        }

        bodyNode.zRotation = currentTiltAngle
    }

    // MARK: - Facing

    func setFacing(_ direction: FacingDirection) {
        guard state != .destroyed else { return }
        guard direction != facing, transitionCooldown <= 0 else { return }
        guard direction == .left || direction == .right else { return }

        facing = direction
        updateVisual(turning: true)
        transitionCooldown = GameConfig.helicopterTurnDuration
    }

    // MARK: - Firing visuals

    func setFiring(_ active: Bool) {
        guard active != isFiring, state != .destroyed else { return }
        isFiring = active
        if !active { muzzleFlash.isHidden = true }
    }

    // MARK: - Combat

    func fire() -> Bullet? {
        guard state != .destroyed else { return nil }

        // During the first half of a turn the muzzle still points in the old direction.
        let angle = currentTiltAngle + (bodyNode.xScale > 0 ? .pi : 0)
        let bulletDirection = CGVector(dx: cos(angle), dy: sin(angle))
        let bulletOffset = bodyNode.convert(muzzleFlash.position, to: self)
        muzzleFlash.isHidden = false
        muzzleFlash.run(.sequence([
            .wait(forDuration: 0.06),
            .run { [weak self] in self?.muzzleFlash.isHidden = true }
        ]), withKey: "flash")

        let bullet = Bullet(owner: .player, direction: bulletDirection, speed: GameConfig.playerBulletSpeed)
        bullet.position = CGPoint(x: position.x + bulletOffset.x, y: position.y + bulletOffset.y)
        return bullet
    }

    func dropBomb() -> Bullet? {
        guard state != .destroyed, !isGrounded else { return nil }

        let xDrift: CGFloat
        switch facing {
        case .left:  xDrift = -0.25
        case .right: xDrift = 0.25
        case .forward: xDrift = 0
        }

        let bomb = Bullet(
            owner: .player,
            direction: CGVector(dx: xDrift, dy: -1),
            speed: GameConfig.playerBombSpeed,
            kind: .bomb
        )
        bomb.position = CGPoint(x: position.x, y: position.y - spriteSize.height / 2 - 10)
        return bomb
    }

    func takeDamage() -> Bool {
        guard !isInvulnerable, state != .destroyed else { return false }

        health -= 1
        isInvulnerable = true

        let flashRed = SKAction.sequence([
            SKAction.colorize(with: .red, colorBlendFactor: 0.8, duration: 0.05),
            SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.05)
        ])
        bodyNode.run(SKAction.repeat(flashRed, count: 5))

        run(SKAction.sequence([
            SKAction.wait(forDuration: 1.5),
            SKAction.run { [weak self] in self?.isInvulnerable = false }
        ]), withKey: "invulnerability")

        if health <= 0 {
            destroy()
            return true
        }
        return false
    }

    func repairToFull() -> Bool {
        guard state != .destroyed, health < maxHealth else { return false }
        health = maxHealth
        bodyNode.colorBlendFactor = 0
        bodyNode.alpha = 1.0
        bodyNode.removeAction(forKey: "repairFlash")
        return true
    }

    private func destroy() {
        finishTurn()
        state = .destroyed
        isFiring = false
        cancelBoost()
        updateRotorSpeed()
        muzzleFlash.isHidden = true
        physicsBody?.categoryBitMask = PhysicsCategory.none
        physicsBody?.contactTestBitMask = PhysicsCategory.none

        // Phase 1: Fall to the ground with spin
        let groundY = GameConfig.groundLevel + 30
        let fallDistance = position.y - groundY
        let fallDuration: TimeInterval = max(Double(fallDistance / 300), 0.4)

        // Smoke trail while falling
        let smokeEmit = SKAction.repeat(SKAction.sequence([
            SKAction.run { [weak self] in
                guard let self else { return }
                let puff = SKShapeNode(circleOfRadius: CGFloat.random(in: 4...8))
                puff.fillColor = UIColor(white: 0.3, alpha: 0.6)
                puff.strokeColor = .clear
                puff.position = self.position
                puff.zPosition = self.zPosition - 1
                self.parent?.addChild(puff)
                puff.run(SKAction.sequence([
                    SKAction.group([
                        SKAction.fadeOut(withDuration: 0.6),
                        SKAction.scale(to: 3.0, duration: 0.6),
                        SKAction.moveBy(x: CGFloat.random(in: -20...20), y: 30, duration: 0.6)
                    ]),
                    SKAction.removeFromParent()
                ]))
            },
            SKAction.wait(forDuration: 0.05)
        ]), count: Int(fallDuration / 0.05))

        let spinDirection: CGFloat = facing == .left ? -1 : 1
        let fall = SKAction.sequence([
            SKAction.group([
                SKAction.moveTo(y: groundY, duration: fallDuration),
                SKAction.rotate(byAngle: spinDirection * .pi * 0.4, duration: fallDuration),
                smokeEmit
            ]),
            // Phase 2: Impact — show crash sprites and explosion
            SKAction.run { [weak self] in
                guard let self else { return }
                self.showCrashSequence()
            }
        ])

        run(fall, withKey: "crash")
    }

    /// Ditches the chopper in the sea: a splash, then it rolls over and sinks with a stream of
    /// bubbles. Ends with `onCrashComplete`, like a crash on land.
    func crashIntoWater() {
        guard state != .destroyed else { return }
        finishTurn()
        state = .destroyed
        isFiring = false
        cancelBoost()
        updateRotorSpeed()
        muzzleFlash.isHidden = true
        physicsBody?.categoryBitMask = PhysicsCategory.none
        physicsBody?.contactTestBitMask = PhysicsCategory.none

        let splash = Effects.splash(width: 240, duration: 0.9)
        splash.position = CGPoint(x: position.x, y: GameConfig.groundLevel)
        splash.zPosition = zPosition + 1
        parent?.addChild(splash)

        let bubbles = SKAction.repeat(SKAction.sequence([
            SKAction.run { [weak self] in
                guard let self else { return }
                let bubble = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...5))
                bubble.fillColor = UIColor(white: 1.0, alpha: 0.55)
                bubble.strokeColor = .clear
                bubble.position = CGPoint(x: self.position.x + CGFloat.random(in: -40...40),
                                          y: self.position.y - 10)
                bubble.zPosition = self.zPosition + 0.5
                self.parent?.addChild(bubble)
                bubble.run(SKAction.sequence([
                    SKAction.group([
                        SKAction.moveBy(x: CGFloat.random(in: -8...8), y: 40, duration: 0.7),
                        SKAction.fadeOut(withDuration: 0.7)
                    ]),
                    SKAction.removeFromParent()
                ]))
            },
            SKAction.wait(forDuration: 0.08)
        ]), count: 18)

        let rollDirection: CGFloat = facing == .left ? 1 : -1
        run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: -75, duration: 1.7),
                SKAction.rotate(byAngle: rollDirection * 0.5, duration: 1.7),
                SKAction.sequence([SKAction.wait(forDuration: 0.6), SKAction.fadeOut(withDuration: 1.1)]),
                bubbles
            ]),
            SKAction.run { [weak self] in
                self?.onCrashComplete?()
            }
        ]), withKey: "crash")
    }

    private func showCrashSequence() {
        // Reset rotation on both parent node (from fall spin) and body node
        self.zRotation = 0
        bodyNode.zRotation = 0

        // Keep the same aircraft on impact, with stopped rotors and a scorched fuselage.
        bodyNode.removeAllActions()

        // Fireball on impact
        let fireball = Effects.fireball(radius: 150, duration: 0.7)
        fireball.zPosition = 2
        addChild(fireball)

        // Screen shake effect via the parent
        if let world = parent {
            let shake = SKAction.sequence([
                SKAction.moveBy(x: 8, y: -6, duration: 0.03),
                SKAction.moveBy(x: -16, y: 12, duration: 0.03),
                SKAction.moveBy(x: 12, y: -8, duration: 0.03),
                SKAction.moveBy(x: -4, y: 2, duration: 0.03),
            ])
            world.run(shake)
        }

        bodyNode.run(SKAction.sequence([
            SKAction.colorize(with: .orange, colorBlendFactor: 0.5, duration: 0),
            SKAction.wait(forDuration: 0.5),
            SKAction.colorize(with: .darkGray, colorBlendFactor: 0.65, duration: 0.1),
            SKAction.wait(forDuration: 0.6),
            SKAction.colorize(with: .black, colorBlendFactor: 0.8, duration: 0.1),
            SKAction.wait(forDuration: 0.8),
            SKAction.fadeOut(withDuration: 1.0),
            SKAction.run { [weak self] in
                self?.onCrashComplete?()
            }
        ]), withKey: "crashSprites")
    }

    // MARK: - Landing / takeoff

    private func finishTurn() {
        HelicopterSprite.animate(bodyNode, facing: facing)
        transitionCooldown = 0
    }

    func land() {
        state = .grounded
        currentTiltAngle = 0
        bodyNode.zRotation = 0
        if isBoosting {
            boostTimeRemaining = 0
            boostCooldownRemaining = GameConfig.boostCooldown
            endBoostVisuals()
        }
        updateRotorSpeed()
    }

    func takeOff() {
        state = .flying
        updateRotorSpeed()
    }

    // MARK: - Passengers

    func loadPassenger() {
        if passengers < GameConfig.maxPassengers {
            passengers += 1
        }
    }

    func unloadAll() -> Int {
        let count = passengers
        passengers = 0
        return count
    }

    // MARK: - Reset

    func reset(at newPosition: CGPoint) {
        position = newPosition
        health = GameConfig.helicopterHealth
        passengers = 0
        state = .flying
        facing = .right
        isInvulnerable = false
        isFiring = false
        transitionCooldown = 0
        alpha = 1.0

        // Stop any in-flight crash animation and undo the spin it applied to this node.
        removeAction(forKey: "crash")
        removeAction(forKey: "invulnerability")
        zRotation = 0
        for child in children where child !== bodyNode {
            child.removeFromParent()
        }

        bodyNode.removeAllActions()
        bodyNode.colorBlendFactor = 0
        bodyNode.alpha = 1.0
        bodyNode.zRotation = 0
        bodyNode.size = spriteSize
        currentTiltAngle = 0

        cancelBoost()
        muzzleFlash.removeAllActions()
        muzzleFlash.isHidden = true
        updateVisual()

        setupPhysics()
    }
}
