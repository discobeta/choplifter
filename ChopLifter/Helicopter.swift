import SpriteKit

class Helicopter: SKNode {

    // MARK: - Sprite textures
    // All textures are LEFT-facing. Right-facing is achieved via xScale = -1.

    private static func loadTexture(_ name: String) -> SKTexture {
        let t = SKTexture(imageNamed: name)
        t.filteringMode = .nearest
        return t
    }

    private lazy var texIdle    = Helicopter.loadTexture("chopper")
    private lazy var texFire    = Helicopter.loadTexture("chopper_fire")
    private lazy var texDamaged = (0..<3).map { Helicopter.loadTexture("chopper_damaged_\($0)") }

    // MARK: - Visual nodes

    private var bodyNode: SKSpriteNode!
    private var rotor: RotorNode!
    private var boostFlame: SKNode!

    private let spriteSize = CGSize(width: 180, height: 88)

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
        rotor.revolutionsPerSecond = GameConfig.rotorSpeedBoosting
        boostFlame.isHidden = false
        return true
    }

    /// Advances boost timers; call once per frame.
    func update(deltaTime: TimeInterval) {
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
            rotor.revolutionsPerSecond = isGrounded ? GameConfig.rotorSpeedGrounded : GameConfig.rotorSpeedFlying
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
        bodyNode = SKSpriteNode(texture: texIdle, size: spriteSize)
        bodyNode.name = "heliBody"
        addChild(bodyNode)

        // Rotors ride on the body so they tilt and mirror with it.
        rotor = RotorNode(scale: 1.0)
        rotor.revolutionsPerSecond = GameConfig.rotorSpeedFlying
        bodyNode.addChild(rotor)

        boostFlame = buildBoostFlame()
        boostFlame.isHidden = true
        bodyNode.addChild(boostFlame)

        updateVisual()
    }

    /// Exhaust plume that streams back from the turbine outlet while boosting.
    private func buildBoostFlame() -> SKNode {
        let container = SKNode()
        container.position = CGPoint(x: -22, y: 22)   // turbine exhaust, top rear of the cabin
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

    /// Single method that sets both texture and facing direction on the sprite.
    private func updateVisual() {
        guard state != .destroyed else { return }
        bodyNode.texture = isFiring ? texFire : texIdle
        // Textures are drawn RIGHT-facing. Flip for left.
        bodyNode.xScale = facing == .left ? -1 : 1
        rotor.facingLeft = facing == .left
    }

    private func setupPhysics() {
        let physSize = CGSize(width: spriteSize.width * 0.65, height: spriteSize.height * 0.65)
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

        if transitionCooldown > 0 {
            transitionCooldown -= deltaTime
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
        guard direction != facing, transitionCooldown <= 0 else { return }
        guard direction == .left || direction == .right else { return }

        facing = direction
        updateVisual()
        transitionCooldown = 0.2
    }

    // MARK: - Firing visuals

    func setFiring(_ active: Bool) {
        guard active != isFiring, state != .destroyed else { return }
        isFiring = active
        updateVisual()
    }

    // MARK: - Combat

    func fire() -> Bullet? {
        guard state != .destroyed else { return nil }

        let halfW = bodyNode.size.width / 2
        let bulletOffset: CGPoint
        let bulletDirection: CGVector

        switch facing {
        case .right:
            let angle = currentTiltAngle
            bulletOffset = CGPoint(x: halfW + 5, y: 0)
            bulletDirection = CGVector(dx: cos(angle), dy: sin(angle))
        case .left:
            let angle = CGFloat.pi + currentTiltAngle
            bulletOffset = CGPoint(x: -(halfW + 5), y: 0)
            bulletDirection = CGVector(dx: cos(angle), dy: sin(angle))
        case .forward:
            bulletOffset = CGPoint(x: halfW + 5, y: 0)
            bulletDirection = CGVector(dx: 1, dy: 0)
        }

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
        bomb.position = CGPoint(x: position.x, y: position.y - bodyNode.size.height / 2 - 10)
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
        state = .destroyed
        isFiring = false
        cancelBoost()
        rotor.revolutionsPerSecond = GameConfig.rotorSpeedGrounded   // winding down as it falls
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
        state = .destroyed
        isFiring = false
        cancelBoost()
        rotor.revolutionsPerSecond = GameConfig.rotorSpeedGrounded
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
        let crashSize = CGSize(width: spriteSize.width * 1.3, height: spriteSize.height * 1.6)

        // Reset rotation on both parent node (from fall spin) and body node
        self.zRotation = 0
        bodyNode.zRotation = 0
        bodyNode.xScale = 1

        // The wreck textures carry their own broken blades.
        rotor.revolutionsPerSecond = 0
        rotor.isHidden = true

        let showDamage0 = SKAction.run { [weak self] in
            guard let self else { return }
            self.bodyNode.texture = self.texDamaged[0]
            self.bodyNode.size = crashSize
        }
        let showDamage1 = SKAction.run { [weak self] in
            guard let self else { return }
            self.bodyNode.texture = self.texDamaged[1]
        }
        let showDamage2 = SKAction.run { [weak self] in
            guard let self else { return }
            self.bodyNode.texture = self.texDamaged[2]
        }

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
            showDamage0,
            SKAction.wait(forDuration: 0.5),
            showDamage1,
            SKAction.wait(forDuration: 0.6),
            showDamage2,
            SKAction.wait(forDuration: 0.8),
            SKAction.fadeOut(withDuration: 1.0),
            SKAction.run { [weak self] in
                self?.onCrashComplete?()
            }
        ]), withKey: "crashSprites")
    }

    // MARK: - Landing / takeoff

    func land() {
        state = .grounded
        currentTiltAngle = 0
        bodyNode.zRotation = 0
        if isBoosting {
            boostTimeRemaining = 0
            boostCooldownRemaining = GameConfig.boostCooldown
            endBoostVisuals()
        }
        rotor.revolutionsPerSecond = GameConfig.rotorSpeedGrounded
    }

    func takeOff() {
        state = .flying
        rotor.revolutionsPerSecond = GameConfig.rotorSpeedFlying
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
        rotor.isHidden = false
        rotor.revolutionsPerSecond = GameConfig.rotorSpeedFlying
        updateVisual()

        setupPhysics()
    }
}
