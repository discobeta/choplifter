import SpriteKit
import GameController

class GameScene: SKScene, SKPhysicsContactDelegate, InputDelegate, MenuNavigable {

    // MARK: - Game Object References

    var worldNode = SKNode()
    var helicopter: Helicopter!
    var base: Base!
    var barracksArray: [Barracks] = []
    var hostages: [Hostage] = []
    var tanks: [Tank] = []
    var jets: [Jet] = []
    private(set) var boss: BossEnemy?
    var bossEncounter: BossEncounter? { BossEncounter.encounter(at: level) }
    private var bossAnnounced = false
    private var bossObjectiveAnnounced = false
    var hud: HUDNode!
    var background: BackgroundNode!
    var difficultyManager = DifficultyManager()
    var inputManager = InputManager()
    var cameraNode = SKCameraNode()

    // MARK: - Level

    /// 1-based level number. Each level is a full mission with its own backdrop.
    var level = 1
    var theme: LevelTheme { LevelTheme.theme(for: level) }
    var isSeaLevel: Bool { theme.terrain == .sea }

    /// The cheat pilot takes no damage from enemy fire and cannot ditch in the sea.
    var godMode: Bool { ProfileStore.shared.current?.isCheatPilot == true }

    // MARK: - Sea Level

    var islands: [Island] = []
    /// Horizontal spans the chopper can land on (carrier deck and island tops). Empty on land levels.
    var landSurfaces: [ClosedRange<CGFloat>] = []
    var lastWaterWarningTime: TimeInterval = 0

    /// Hostage totals accumulated over previous levels, for the final tally.
    var carriedRescued = 0
    var carriedDead = 0

    // MARK: - Game State

    var lives = GameConfig.playerLives
    var score = 0
    /// Player jeep kills across this run, retained through respawns and mission briefings.
    var jeepsDestroyed = 0
    /// Lives when this level began; finishing with the same number is a flawless run.
    var livesAtStart = GameConfig.playerLives
    /// Badges earned during this level, shown again on the results screen.
    var earnedBadgesThisGame: [Badge] = []
    var totalRescued = 0
    var totalDead = 0
    var gameOver = false
    var missionWon = false

    // MARK: - Init

    convenience init(size: CGSize, level: Int, score: Int = 0, lives: Int = GameConfig.playerLives,
                     carriedRescued: Int = 0, carriedDead: Int = 0, jeepsDestroyed: Int = 0) {
        self.init(size: size)
        self.level = max(1, min(GameConfig.totalLevels, level))
        self.score = score
        self.lives = lives
        self.livesAtStart = lives
        self.carriedRescued = carriedRescued
        self.carriedDead = carriedDead
        self.jeepsDestroyed = jeepsDestroyed
    }

    // MARK: - Input State

    var moveInputX: CGFloat = 0
    var moveInputY: CGFloat = 0
    var keyboardInputX: CGFloat = 0
    var keyboardInputY: CGFloat = 0
    var isFiring = false
    var lastFireTime: TimeInterval = 0
    var lastBombTime: TimeInterval = 0

    // MARK: - Timing

    private var boostEffectElapsed: TimeInterval = 0
    var lastUpdateTime: TimeInterval = 0
    var lastTankSpawnTime: TimeInterval = 0
    var lastJetSpawnTime: TimeInterval = 0
    var lastMissileLaunchTime: TimeInterval = 0
    var lastAirMissileLaunchTime: TimeInterval = 0

    /// Tanks currently being targeted by a base missile (don't double-target).
    var missileTargets: Set<ObjectIdentifier> = []
    var airMissileTargets: Set<ObjectIdentifier> = []

    // MARK: - Computed Properties

    var totalHostages: Int { GameConfig.hostagesPerBarracks * GameConfig.totalBarracks }
    var remainingHostages: Int { totalHostages - totalRescued - totalDead }

    // MARK: - Scene Lifecycle

    override func didMove(to view: SKView) {
        Hostage.prepareVisuals(in: view)
        backgroundColor = theme.skyTop
        difficultyManager = DifficultyManager(level: level)

        // Physics world
        physicsWorld.gravity = CGVector(dx: 0, dy: -5)
        physicsWorld.contactDelegate = self

        // World node
        addChild(worldNode)

        // Camera
        addChild(cameraNode)
        camera = cameraNode
        cameraNode.position = CGPoint(x: size.width / 2, y: size.height / 2)

        // Build world
        if isSeaLevel {
            buildSea()
        } else {
            buildGround()
        }
        buildBackground()
        buildBase()
        buildBarracks()

        // Helicopter
        helicopter = Helicopter()
        helicopter.position = CGPoint(x: GameConfig.baseX, y: GameConfig.groundLevel + 60)
        helicopter.onCrashComplete = { [weak self] in
            self?.respawnHelicopter()
        }
        worldNode.addChild(helicopter)


        // HUD (child of camera so it stays on screen)
        hud = HUDNode(sceneSize: size)
        cameraNode.addChild(hud)

        // Input
        inputManager.delegate = self
        inputManager.setupControllers()
        installSwipeRecognizers(on: view)

        // Initial HUD values
        hud.updateLives(lives)
        hud.updateHealth(helicopter.health, maxHealth: helicopter.maxHealth)
        hud.updatePassengers(0)
        hud.updateRescued(0)
        hud.updateRemaining(totalHostages)
        hud.updateScore(score)
        hud.updateLevel(level)
        hud.updateDangerLevel(difficultyManager.dangerLevel)
        if let encounter = bossEncounter {
            let enemy = BossEnemy(encounter: encounter)
            boss = enemy
            worldNode.addChild(enemy)
            hud.updateBoss(enemy)
        }

        MusicManager.shared.onTrackChanged = { [weak self] track in
            self?.hud.showNowPlaying(track.displayTitle)
        }
        MusicManager.shared.onPauseChanged = { [weak self] paused in
            self?.hud.showMusicNotice(paused ? "♪ MUSIC PAUSED" : "♪ MUSIC RESUMED")
        }
        MusicManager.shared.beginMission(level: level)

        showLevelIntro()
        if godMode {
            run(.sequence([.wait(forDuration: 4.4), .run { [weak self] in self?.hud.showMessage("GOD MODE", duration: 2.0) }]))
        }
        run(.sequence([.wait(forDuration: 5), .run { [weak self] in
            guard let self, !self.gameOver else { return }
            self.hud.showRadio(CampaignMission.mission(self.level).radio)
        }]))
    }

    // MARK: - Level Intro

    /// Large title card naming the level, shown over the HUD for a few seconds.
    private func showLevelIntro() {
        let card = SKNode()
        card.zPosition = 1500
        cameraNode.addChild(card)

        let banner = SKSpriteNode(color: UIColor(white: 0, alpha: 0.55), size: CGSize(width: size.width, height: 220))
        banner.position = CGPoint(x: 0, y: 60)
        card.addChild(banner)

        let levelLabel = SKLabelNode(fontNamed: "Futura-CondensedExtraBold")
        levelLabel.text = "SORTIE \(level)"
        levelLabel.fontSize = 96
        levelLabel.fontColor = UIColor(red: 1.0, green: 0.78, blue: 0.30, alpha: 1.0)
        levelLabel.verticalAlignmentMode = .center
        levelLabel.position = CGPoint(x: 0, y: 100)
        card.addChild(levelLabel)

        let nameLabel = SKLabelNode(fontNamed: "Futura-Medium")
        nameLabel.text = theme.name
        nameLabel.fontSize = 44
        nameLabel.fontColor = .white
        nameLabel.verticalAlignmentMode = .center
        nameLabel.position = CGPoint(x: 0, y: 30)
        card.addChild(nameLabel)

        let objective = SKLabelNode(fontNamed: "Courier-Bold")
        objective.text = isSeaLevel ? "RESCUE THE HOSTAGES FROM THE ISLANDS" : "RESCUE THE HOSTAGES"
        if let bossEncounter { objective.text = "RESCUE THE HOSTAGES · DEFEAT \(bossEncounter.title)" }
        objective.fontSize = 28
        objective.fontColor = UIColor(white: 0.85, alpha: 1.0)
        objective.verticalAlignmentMode = .center
        objective.position = CGPoint(x: 0, y: -20)
        card.addChild(objective)

        card.alpha = 0
        card.run(SKAction.sequence([
            SKAction.fadeIn(withDuration: 0.4),
            SKAction.wait(forDuration: 3.2),
            SKAction.fadeOut(withDuration: 0.6),
            SKAction.removeFromParent()
        ]))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)

        guard !gameOver, !isGamePaused else { return }
        guard touches.contains(where: { $0.tapCount >= 2 }) else { return }
        dropPlayerBomb()
    }

    // MARK: - Siri Remote Double-Swipe Actions
    //
    // Two downward swipes drop a bomb; other matching swipe pairs boost that way.
    // UIKit swipe recognizers run alongside the GameController touch-pad steering.

    private var swipeRecognizers: [UISwipeGestureRecognizer] = []
    private var lastSwipeDirection: UISwipeGestureRecognizer.Direction?
    private var lastSwipeTime: TimeInterval = 0
    private let doubleSwipeWindow: TimeInterval = 0.6

    private func installSwipeRecognizers(on view: SKView) {
        let directions: [UISwipeGestureRecognizer.Direction] = [.up, .down, .left, .right]
        swipeRecognizers = directions.map { direction in
            let recognizer = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
            recognizer.direction = direction
            recognizer.cancelsTouchesInView = false   // keep the double-tap bomb working
            view.addGestureRecognizer(recognizer)
            return recognizer
        }
    }

    override func willMove(from view: SKView) {
        swipeRecognizers.forEach { view.removeGestureRecognizer($0) }
        swipeRecognizers.removeAll()
    }

    @objc private func handleSwipe(_ recognizer: UISwipeGestureRecognizer) {
        guard recognizer.state == .ended else { return }
        handleSwipe(direction: recognizer.direction, at: CACurrentMediaTime())
    }

    func handleSwipe(direction: UISwipeGestureRecognizer.Direction, at now: TimeInterval) {
        guard !gameOver, !isGamePaused, helicopter.state != .destroyed else {
            lastSwipeDirection = nil
            return
        }
        if direction == lastSwipeDirection, now - lastSwipeTime <= doubleSwipeWindow {
            lastSwipeDirection = nil
            if direction == .down {
                dropPlayerBomb()
            } else {
                boostToward(direction)
            }
        } else {
            lastSwipeDirection = direction
            lastSwipeTime = now
        }
    }

    private func boostToward(_ direction: UISwipeGestureRecognizer.Direction) {
        let vector: CGVector
        switch direction {
        case .up:    vector = CGVector(dx: 0, dy: 1)
        case .down:  vector = CGVector(dx: 0, dy: -1)
        case .left:  vector = CGVector(dx: -1, dy: 0)
        default:     vector = CGVector(dx: 1, dy: 0)
        }
        helicopter.tryBoost(direction: vector)
    }

    // MARK: - World Building

    private func buildGround() {
        // Main ground
        let ground = SKSpriteNode(
            color: theme.ground,
            size: CGSize(width: GameConfig.worldWidth, height: GameConfig.groundLevel)
        )
        ground.position = CGPoint(x: GameConfig.worldWidth / 2, y: GameConfig.groundLevel / 2)
        ground.zPosition = 0

        let groundBody = SKPhysicsBody(rectangleOf: ground.size)
        groundBody.isDynamic = false
        groundBody.categoryBitMask = PhysicsCategory.ground
        groundBody.contactTestBitMask = PhysicsCategory.none
        groundBody.collisionBitMask = PhysicsCategory.helicopter | PhysicsCategory.hostage | PhysicsCategory.tank
        ground.physicsBody = groundBody
        worldNode.addChild(ground)

        // Dirt layer on top of ground
        let dirt = SKSpriteNode(
            color: theme.dirt,
            size: CGSize(width: GameConfig.worldWidth, height: 6)
        )
        dirt.position = CGPoint(x: GameConfig.worldWidth / 2, y: GameConfig.groundLevel + 3)
        dirt.zPosition = 0.5
        worldNode.addChild(dirt)

        // Ground variation strips
        for i in 0..<16 {
            let stripWidth = CGFloat.random(in: 200...600)
            let strip = SKSpriteNode(
                color: theme.groundDetail,
                size: CGSize(width: stripWidth, height: CGFloat.random(in: 3...8))
            )
            strip.position = CGPoint(
                x: CGFloat(i) * 500 + CGFloat.random(in: 0...200),
                y: CGFloat.random(in: 20...GameConfig.groundLevel - 10)
            )
            strip.zPosition = 0.1
            worldNode.addChild(strip)
        }
    }

    // MARK: - Sea World

    /// Open water spanning the world, with the carrier and the islands as the only land.
    /// The water keeps the ground physics body so bombs still detonate and hostages stand on it
    /// if they ever wander off; whether the chopper may land is decided by `isOverLand`.
    private func buildSea() {
        let water = SKSpriteNode(
            texture: BackgroundNode.gradientTexture(
                colors: [theme.dirt, theme.ground, theme.ground],
                locations: [0.0, 0.7, 1.0],
                height: 128
            ),
            size: CGSize(width: GameConfig.worldWidth, height: GameConfig.groundLevel)
        )
        water.position = CGPoint(x: GameConfig.worldWidth / 2, y: GameConfig.groundLevel / 2)
        water.zPosition = 0

        let waterBody = SKPhysicsBody(rectangleOf: water.size)
        waterBody.isDynamic = false
        waterBody.categoryBitMask = PhysicsCategory.ground
        waterBody.contactTestBitMask = PhysicsCategory.none
        waterBody.collisionBitMask = PhysicsCategory.helicopter | PhysicsCategory.hostage | PhysicsCategory.tank
        water.physicsBody = waterBody
        worldNode.addChild(water)

        // Bright surface line.
        let surface = SKSpriteNode(color: theme.groundDetail.withAlphaComponent(0.85),
                                   size: CGSize(width: GameConfig.worldWidth, height: 2.5))
        surface.position = CGPoint(x: GameConfig.worldWidth / 2, y: GameConfig.groundLevel - 1)
        surface.zPosition = 0.62
        worldNode.addChild(surface)

        // Wave crests drifting across the surface. Drawn above island slopes so beaches look wet.
        for i in 0..<110 {
            let crest = SKSpriteNode(
                color: theme.groundDetail.withAlphaComponent(CGFloat.random(in: 0.35...0.7)),
                size: CGSize(width: CGFloat.random(in: 30...110), height: CGFloat.random(in: 1.5...2.5))
            )
            crest.position = CGPoint(
                x: CGFloat(i) * (GameConfig.worldWidth / 110) + CGFloat.random(in: 0...60),
                y: CGFloat.random(in: 14...GameConfig.groundLevel - 4)
            )
            crest.zPosition = 0.6
            worldNode.addChild(crest)
            let drift = CGFloat.random(in: 18...50)
            let period = Double.random(in: 1.6...3.2)
            crest.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: drift, y: 0, duration: period),
                    SKAction.fadeAlpha(to: 0.25, duration: period)
                ]),
                SKAction.group([
                    SKAction.moveBy(x: -drift, y: 0, duration: period),
                    SKAction.fadeAlpha(to: 1.0, duration: period)
                ])
            ])))
        }

        // Islands under each hostage hut.
        for posX in GameConfig.barracksPositions {
            let island = Island(centerX: posX, width: GameConfig.islandWidth, seed: UInt64(posX))
            if let view { island.prepareArtwork(in: view) }
            if theme.environment == .coast {
                // Night bay: sink the bright sand into the moonlight.
                island.restyle(tint: UIColor(red: 0.05, green: 0.10, blue: 0.20, alpha: 1), amount: 0.55, showPalms: true)
            } else if theme.environment == .delta {
                island.restyle(tint: UIColor(red: 0.36, green: 0.33, blue: 0.22, alpha: 1), amount: 0.4, showPalms: true)
            }
            island.zPosition = 0.55
            worldNode.addChild(island)
            islands.append(island)
            landSurfaces.append(island.landRange)
        }

        // The carrier deck.
        let halfDeck = GameConfig.carrierLandingWidth / 2
        landSurfaces.append((GameConfig.baseX - halfDeck)...(GameConfig.baseX + halfDeck))
        landSurfaces.sort { $0.lowerBound < $1.lowerBound }
    }

    /// Whether the chopper can set down at this x. Always true on land levels.
    private func isOverLand(_ x: CGFloat) -> Bool {
        guard isSeaLevel else { return true }
        return landSurfaces.contains { $0.contains(x) }
    }

    private func warnLowOverWater(currentTime: TimeInterval) {
        guard currentTime - lastWaterWarningTime > 0.9 else { return }
        lastWaterWarningTime = currentTime
        hud.showMessage("LOW OVER WATER - PULL UP!", duration: 0.8)
    }

    /// Parallax sky, mountains and foliage for this level's theme. Lives on the camera so it
    /// stays on screen; `update` slides each layer by the camera's travel.
    private func buildBackground() {
        background = BackgroundNode(
            theme: theme,
            sceneSize: size,
            worldWidth: GameConfig.worldWidth,
            seed: UInt64(level)
        )
        cameraNode.addChild(background)
    }

    private func buildBase() {
        base = Base(style: isSeaLevel ? .carrier : .airfield)
        worldNode.addChild(base)
        let signal = Effects.signalSmoke(color: CampaignStyle.amber)
        signal.position = CGPoint(x: GameConfig.baseX - 150, y: GameConfig.groundLevel + 40)
        signal.zPosition = 0.8; worldNode.addChild(signal)
    }

    private func buildBarracks() {
        for posX in GameConfig.barracksPositions {
            let barracks = Barracks(positionX: posX, style: isSeaLevel ? .hut : .barracks)
            barracksArray.append(barracks)
            worldNode.addChild(barracks)
            if level == 2 || level == 7 {
                let smoke = Effects.signalSmoke(color: UIColor(white: 0.1, alpha: 1), scale: 2)
                smoke.position = CGPoint(x: posX + 180, y: GameConfig.groundLevel + 40)
                smoke.zPosition = -0.5; worldNode.addChild(smoke)
                let fire = Effects.fireball(radius: 18, duration: 1.8)
                fire.position = CGPoint(x: posX + 180, y: GameConfig.groundLevel + 15)
                fire.zPosition = -0.4; worldNode.addChild(fire)
            }
        }
    }

    // MARK: - Update Loop

    override func update(_ currentTime: TimeInterval) {
        guard !gameOver else { return }

        // Calculate delta time
        if lastUpdateTime == 0 { lastUpdateTime = currentTime }
        if isGamePaused {
            // The world is frozen; only the pause menu listens to the stick / touch surface.
            lastUpdateTime = currentTime
            updatePauseMenuInput()
            return
        }
        let deltaTime = min(currentTime - lastUpdateTime, 1.0 / 30.0) // Cap at ~30fps worth
        lastUpdateTime = currentTime

        // Poll input
        let (controllerX, controllerY) = inputManager.pollMovement()
        moveInputX = keyboardInputX != 0 ? keyboardInputX : controllerX
        moveInputY = keyboardInputY != 0 ? keyboardInputY : controllerY

        // Move helicopter
        helicopter.update(deltaTime: deltaTime)
        if helicopter.state != .destroyed {
            helicopter.applyMovement(
                dx: moveInputX,
                dy: moveInputY,
                deltaTime: deltaTime
            )

            if helicopter.state == .flying {
                let overWater = isSeaLevel && !isOverLand(helicopter.position.x)
                if overWater {
                    // Skids in the water: the chopper goes down. Warn on the way there.
                    if helicopter.position.y <= GameConfig.groundLevel + 22 && !godMode {
                        ditchHelicopter()
                    } else if helicopter.position.y < GameConfig.groundLevel + GameConfig.waterWarningHeight {
                        warnLowOverWater(currentTime: currentTime)
                    }
                } else if helicopter.position.y <= GameConfig.groundLevel + 25 && moveInputY <= 0 {
                    // Landing: touch ground while not thrusting up
                    helicopter.land()
                }
            }
        }

        // Firing
        if isFiring && helicopter.state != .destroyed {
            if currentTime - lastFireTime > GameConfig.playerFireRate {
                if let bullet = helicopter.fire() {
                    worldNode.addChild(bullet)
                    lastFireTime = currentTime
                }
            }
        }

        // Update camera
        let minCamX = size.width / 2
        let maxCamX = GameConfig.worldWidth - size.width / 2
        cameraNode.position.x = max(minCamX, min(helicopter.position.x, maxCamX))
        cameraNode.position.y = size.height / 2
        background.update(cameraX: cameraNode.position.x)

        if helicopter.isBoosting {
            boostEffectElapsed += deltaTime
            if boostEffectElapsed >= 1.0 / 20 {
                boostEffectElapsed.formTruncatingRemainder(dividingBy: 1.0 / 20)
                spawnBoostStreaks()
            }
        } else {
            boostEffectElapsed = 0
        }

        // Update hostages
        updateHostages(deltaTime: deltaTime)

        // Check base support actions
        checkBaseSupport()

        // Update enemies
        updateBoss(deltaTime: deltaTime)
        updateTanks(currentTime: currentTime, deltaTime: deltaTime)
        updateJets(currentTime: currentTime, deltaTime: deltaTime)

        // Spawn enemies
        spawnEnemies(currentTime: currentTime)

        // Base defense - launch missiles at tanks that get too close
        updateBaseDefense(currentTime: currentTime)

        // Clean up dead entities
        cleanupEntities()

        // Check mission status
        checkMissionStatus()

        // Update HUD
        hud.updateLives(lives)
        hud.updateHealth(helicopter.health, maxHealth: helicopter.maxHealth)
        hud.updatePassengers(helicopter.passengers)
        hud.updateRescued(totalRescued)
        hud.updateRemaining(remainingHostages)
        hud.updateScore(score)
        hud.updateDangerLevel(difficultyManager.dangerLevel)
        let nextCamp = barracksArray.filter { $0.state == .closed }.min { abs($0.position.x - helicopter.position.x) < abs($1.position.x - helicopter.position.x) }
        let nextPerson = hostages.filter { $0.state == .released || $0.state == .walking }.min { abs($0.position.x - helicopter.position.x) < abs($1.position.x - helicopter.position.x) }
        let goHome = helicopter.isFull || (helicopter.passengers > 0 && nextPerson == nil)
        let targetX = goHome ? GameConfig.baseX : (nextPerson?.position.x ?? nextCamp?.position.x ?? GameConfig.baseX)
        let task = goHome ? "RETURN TO HAVEN" : (nextPerson != nil ? "LAND BESIDE SURVIVORS" : "OPEN THE NEXT CAMP")
        if let boss, !boss.isDefeated, rescueObjectiveComplete || boss.isEngaged {
            hud.updateNavigation(task: "DEFEAT \(boss.encounter.title)", delta: boss.position.x - helicopter.position.x, worldX: helicopter.position.x)
        } else {
            hud.updateNavigation(task: task, delta: targetX - helicopter.position.x, worldX: helicopter.position.x)
        }
        hud.updateBoost(fraction: helicopter.boostMeterFraction, isBoosting: helicopter.isBoosting)
    }

    // MARK: - Boost Effects

    /// Wind streaks that whip past the chopper while boosting.
    private func spawnBoostStreaks() {
        let direction: CGFloat = helicopter.facing == .left ? 1 : -1   // streaks fly opposite to travel
        for _ in 0..<2 {
            let length = CGFloat.random(in: 60...160)
            let streak = SKSpriteNode(color: UIColor(white: 1.0, alpha: 0.55), size: CGSize(width: length, height: 2))
            streak.position = CGPoint(
                x: helicopter.position.x - direction * CGFloat.random(in: 60...220),
                y: helicopter.position.y + CGFloat.random(in: -70...70)
            )
            streak.zPosition = helicopter.zPosition - 0.5
            worldNode.addChild(streak)
            streak.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: direction * 700, y: 0, duration: 0.35),
                    SKAction.fadeOut(withDuration: 0.35)
                ]),
                SKAction.removeFromParent()
            ]))
        }
    }

    // MARK: - Hostage Management

    private func updateHostages(deltaTime: TimeInterval) {
        for hostage in hostages {
            guard hostage.state == .released || hostage.state == .walking else { continue }

            let heliPos: CGPoint? = (helicopter.state != .destroyed) ? helicopter.position : nil

            // Install once; rebuilding this closure for every survivor every frame adds churn.
            if hostage.onBoard == nil {
                hostage.onBoard = { [weak self, weak hostage] in
                    guard let self, hostage != nil, !self.helicopter.isFull else { return }
                    self.helicopter.loadPassenger()
                    self.score += GameConfig.scorePerHostageLoaded
                    self.hud.updatePassengers(self.helicopter.passengers)
                }
            }

            hostage.update(
                deltaTime: deltaTime,
                helicopterPosition: heliPos,
                helicopterCanBoard: helicopter.canBoard
            )
        }
    }

    private func checkBaseSupport() {
        guard helicopter.isGrounded,
              base.isHelicopterInZone(helicopter.position) else { return }

        let repaired = helicopter.repairToFull()

        if helicopter.passengers > 0 {
            let count = helicopter.unloadAll()
            totalRescued += count
            score += count * GameConfig.scorePerHostageRescued
            difficultyManager.onHostagesDelivered()
            report(.hostagesDelivered(count))

            // Mark hostages as rescued
            for hostage in hostages where hostage.state == .onboard {
                hostage.rescue()
            }

            let message = repaired ? "DELIVERED \(count) HOSTAGES! CHOPPER REPAIRED!" : "DELIVERED \(count) HOSTAGES!"
            hud.showMessage(message, duration: 2.0)
            hud.updatePassengers(0)
            hud.updateRescued(totalRescued)
            hud.updateRemaining(remainingHostages)
        } else if repaired {
            hud.showMessage("CHOPPER REPAIRED!", duration: 1.5)
        }
    }

    // MARK: - Enemy Updates

    private func updateBoss(deltaTime: TimeInterval) {
        guard let boss else { return }
        let target = helicopter.state != .destroyed && !helicopter.isGrounded ? helicopter.position : nil
        for shot in boss.update(deltaTime: deltaTime, target: target) { worldNode.addChild(shot) }
        if boss.isEngaged && !bossAnnounced {
            bossAnnounced = true
            hud.showMessage("BOSS CONTACT · \(boss.encounter.title)", duration: 3)
        }
        hud.updateBoss(boss)
    }

    func damageBoss(byBomb: Bool) {
        guard !gameOver, let boss, boss.parent != nil else { return }
        if boss.takeDamage(byBomb ? 6 : 1) {
            score += boss.encounter.reward
            hud.showMessage("\(boss.encounter.title) DESTROYED! +\(boss.encounter.reward)", duration: 3)
        }
        hud.updateBoss(boss)
    }

    private func updateTanks(currentTime: TimeInterval, deltaTime: TimeInterval) {
        for tank in tanks {
            guard tank.parent != nil, tank.health > 0 else { continue }
            tank.update(deltaTime: deltaTime, helicopterPosition: helicopter.position)
            if boss?.isEngaged == true { continue }

            if let bullet = tank.fire(at: currentTime, toward: helicopter.position) {
                if let missile = bullet as? HomingMissile {
                    missile.targetProvider = { [weak self] in
                        guard let self, self.helicopter.state != .destroyed else { return nil }
                        return self.helicopter.position
                    }
                    announceThreat("MISSILE LAUNCH · BREAK AWAY")
                }
                worldNode.addChild(bullet)
            }
        }
    }

    private func updateJets(currentTime: TimeInterval, deltaTime: TimeInterval) {
        for jet in jets {
            guard jet.parent != nil else { continue }
            jet.targetPosition = helicopter.state != .destroyed ? helicopter.position : nil
            jet.update(deltaTime: deltaTime)
            if boss?.isEngaged == true || helicopter.state == .destroyed { continue }
            for shot in jet.attack(target: helicopter.position) {
                worldNode.addChild(shot)
            }
        }
    }

    /// One-line radio warning the first time each new threat shows up in a mission.
    private var announcedThreats: Set<String> = []
    private func announceThreat(_ text: String) {
        guard announcedThreats.insert(text).inserted else { return }
        hud.showMessage(text, duration: 2.5)
    }

    // MARK: - Enemy Spawning

    private func spawnEnemies(currentTime: TimeInterval) {
        guard boss?.isEngaged != true else { return }
        // Initialize spawn timers on first frame
        if lastTankSpawnTime == 0 { lastTankSpawnTime = currentTime }
        if lastJetSpawnTime == 0 { lastJetSpawnTime = currentTime }

        // Each mission caps its surface units by type; sea patrols keep their own difficulty.
        let mix = theme.enemies
        let activeTanks = tanks.filter { $0.parent != nil && $0.health > 0 }
        if currentTime - lastTankSpawnTime > difficultyManager.tankSpawnInterval {
            if isSeaLevel {
                if activeTanks.count < difficultyManager.maxActiveTanks {
                    spawnBoat()
                    lastTankSpawnTime = currentTime
                }
            } else {
                func active(_ unit: EnemyUnit) -> Int { activeTanks.filter { $0.unit == unit }.count }
                var open: [EnemyUnit] = []
                if active(.jeep) < (mix.jeeps ?? difficultyManager.maxActiveJeeps) { open.append(.jeep) }
                if active(.flakGun) < mix.flakGuns { open.append(.flakGun) }
                if active(.missileTruck) < mix.missileTrucks { open.append(.missileTruck) }
                if let unit = open.randomElement() {
                    spawnGroundUnit(unit)
                    lastTankSpawnTime = currentTime
                }
            }
        }

        // Aircraft: jets, plus whichever drones and bombers this mission fields.
        let activeJets = jets.filter { $0.parent != nil }
        if currentTime - lastJetSpawnTime > difficultyManager.jetSpawnInterval {
            let drones = activeJets.filter { $0 is Drone }.count
            let bombers = activeJets.filter { $0 is Bomber }.count
            var open: [() -> Void] = []
            if activeJets.count - drones - bombers < (mix.jets ?? difficultyManager.maxActiveJets) { open.append(spawnJet) }
            if drones < mix.drones { open.append(spawnDrone) }
            if bombers < mix.bombers { open.append(spawnBomber) }
            if let spawn = open.randomElement() {
                spawn()
                lastJetSpawnTime = currentTime
            }
        }
    }

    private func spawnGroundUnit(_ unit: EnemyUnit) {
        switch unit {
        case .jeep, .boat: spawnTank()
        case .flakGun: spawnFlakGun()
        case .missileTruck: spawnMissileTruck()
        }
    }

    /// Outside the base defences and clear of the camp doors, so survivors can still board.
    private func emplacementX() -> CGFloat? {
        let minSafeX = GameConfig.baseX + GameConfig.baseDefenseRadius + 100
        let taken = tanks.filter { $0.unit == .flakGun && $0.parent != nil }.map(\.position.x)
        for _ in 0..<12 {
            guard let camp = GameConfig.barracksPositions.randomElement() else { return nil }
            let x = camp + (Bool.random() ? 1 : -1) * CGFloat.random(in: 330...620)
            if x >= minSafeX, x <= GameConfig.worldWidth - 200, !taken.contains(where: { abs($0 - x) < 260 }) { return x }
        }
        return nil
    }

    private func spawnFlakGun() {
        guard let x = emplacementX() else { return }
        let gun = FlakGun(at: x)
        worldNode.addChild(gun)
        tanks.append(gun)
        announceThreat("FLAK BATTERY AHEAD · KEEP MOVING")
    }

    private func spawnMissileTruck() {
        let minSafeX = GameConfig.baseX + GameConfig.baseDefenseRadius + 100
        let x = CGFloat.random(in: (minSafeX + 300)...(GameConfig.worldWidth - 300))
        let truck = MissileTruck(at: x)
        truck.patrolMinX = max(minSafeX, x - 600)
        truck.patrolMaxX = min(GameConfig.worldWidth - 100, x + 600)
        worldNode.addChild(truck)
        tanks.append(truck)
    }

    /// Drones arrive from just off screen, on the side away from the base's air defences.
    private func spawnDrone() {
        let safeX = GameConfig.baseX + GameConfig.baseAirDefenseRadius + 150
        var x = helicopter.position.x + (Bool.random() ? 1 : -1) * 1250
        if x < safeX { x = max(safeX, helicopter.position.x + 1250) }
        x = min(x, GameConfig.worldWidth + 100)
        let drone = Drone(at: CGPoint(x: x, y: CGFloat.random(in: 450...780)))
        worldNode.addChild(drone)
        jets.append(drone)
        announceThreat("DRONE INBOUND · TURN AND FIRE")
    }

    private func spawnBomber() {
        let bomber = Bomber(flyingRight: Bool.random(), atY: CGFloat.random(in: 740...860))
        worldNode.addChild(bomber)
        jets.append(bomber)
        announceThreat("BOMBER OVERHEAD · STAY CLEAR")
    }

    private func spawnTank() {
        // Spawn near a barracks — keep tanks out of the base defense zone
        let minSafeX = GameConfig.baseX + GameConfig.baseDefenseRadius + 100
        let spawnPositions = GameConfig.barracksPositions.filter { $0 >= minSafeX }
        guard let spawnX = spawnPositions.randomElement() else { return }
        let offset = CGFloat.random(in: -300...300)
        let finalX = max(minSafeX, min(spawnX + offset, GameConfig.worldWidth - 200))

        let tank = Tank(at: finalX)
        tank.patrolMinX = max(minSafeX, finalX - 500)
        tank.patrolMaxX = min(GameConfig.worldWidth - 100, finalX + 500)
        worldNode.addChild(tank)
        tanks.append(tank)
    }

    /// Gunboats patrol the open water between islands, never crossing a beach, and stay
    /// outside the carrier's defense umbrella like tanks do.
    private func spawnBoat() {
        let minSafeX = GameConfig.baseX + GameConfig.baseDefenseRadius + 100
        let shoreMargin: CGFloat = 150
        var channels: [ClosedRange<CGFloat>] = []

        for (near, far) in zip(landSurfaces, landSurfaces.dropFirst()) {
            let lower = max(near.upperBound + shoreMargin, minSafeX)
            let upper = far.lowerBound - shoreMargin
            if upper - lower > 300 { channels.append(lower...upper) }
        }
        if let last = landSurfaces.last {
            let lower = max(last.upperBound + shoreMargin, minSafeX)
            let upper = GameConfig.worldWidth - 120
            if upper - lower > 300 { channels.append(lower...upper) }
        }

        guard let channel = channels.randomElement() else { return }

        // Heavy-ship levels field warships most of the time, up to a cap, with gunboats filling in.
        let activeWarships = tanks.filter { $0 is Warship && $0.parent != nil }.count
        let wantWarship = theme.heavyShips && activeWarships < GameConfig.maxActiveWarships && Int.random(in: 0..<10) < 7
        let boat: Boat = wantWarship ? Warship(at: CGFloat.random(in: channel)) : Boat(at: CGFloat.random(in: channel))

        // Keep the whole hull in open water at the ends of the patrol.
        let inset = boat.hullLength / 2
        if channel.upperBound - channel.lowerBound > inset * 2 + 60 {
            boat.patrolMinX = channel.lowerBound + inset
            boat.patrolMaxX = channel.upperBound - inset
        } else {
            boat.patrolMinX = channel.lowerBound
            boat.patrolMaxX = channel.upperBound
        }
        boat.position.x = max(boat.patrolMinX, min(boat.position.x, boat.patrolMaxX))
        worldNode.addChild(boat)
        tanks.append(boat)
    }

    private func spawnJet() {
        let flyRight = Bool.random()
        let altitude = CGFloat.random(in: 300...800)
        let jet = Jet(flyingRight: flyRight, atY: altitude)
        jet.flySpeed = difficultyManager.jetSpeed
        worldNode.addChild(jet)
        jets.append(jet)
    }

    // MARK: - Base Defense System

    private func updateBaseDefense(currentTime: TimeInterval) {
        updateBaseGroundDefense(currentTime: currentTime)
        updateBaseAirDefense(currentTime: currentTime)
    }

    private func updateBaseGroundDefense(currentTime: TimeInterval) {
        if lastMissileLaunchTime == 0 { lastMissileLaunchTime = currentTime - GameConfig.baseMissileInterval }

        guard currentTime - lastMissileLaunchTime >= GameConfig.baseMissileInterval else { return }

        // Find the closest tank inside the defense radius
        let defenseLimit = GameConfig.baseX + GameConfig.baseDefenseRadius
        var closestTank: Tank?
        var closestDist: CGFloat = .greatestFiniteMagnitude

        for tank in tanks {
            guard tank.parent != nil, tank.health > 0 else { continue }
            guard !missileTargets.contains(ObjectIdentifier(tank)) else { continue }
            let dist = abs(tank.position.x - GameConfig.baseX)
            if dist < GameConfig.baseDefenseRadius && tank.position.x < defenseLimit && dist < closestDist {
                closestDist = dist
                closestTank = tank
            }
        }

        guard let target = closestTank else { return }

        missileTargets.insert(ObjectIdentifier(target))
        lastMissileLaunchTime = currentTime
        launchBaseMissile(at: target)
    }

    private func updateBaseAirDefense(currentTime: TimeInterval) {
        if lastAirMissileLaunchTime == 0 { lastAirMissileLaunchTime = currentTime - GameConfig.baseAirMissileInterval }
        guard currentTime - lastAirMissileLaunchTime >= GameConfig.baseAirMissileInterval else { return }

        let defenseLimit = GameConfig.baseX + GameConfig.baseAirDefenseRadius
        var closestJet: Jet?
        var closestDist: CGFloat = .greatestFiniteMagnitude

        for jet in jets {
            guard jet.parent != nil, !jet.isCrashing, !jet.isDestroyed else { continue }
            guard !airMissileTargets.contains(ObjectIdentifier(jet)) else { continue }
            let dist = abs(jet.position.x - GameConfig.baseX)
            if dist < GameConfig.baseAirDefenseRadius && jet.position.x < defenseLimit && dist < closestDist {
                closestDist = dist
                closestJet = jet
            }
        }

        guard let target = closestJet else { return }

        airMissileTargets.insert(ObjectIdentifier(target))
        lastAirMissileLaunchTime = currentTime
        launchBaseAirMissile(at: target)
    }

    private func launchBaseMissile(at tank: Tank) {
        let missile = SKNode()
        missile.zPosition = 8

        // Missile body — small white rocket shape
        let body = SKSpriteNode(color: .white, size: CGSize(width: 16, height: 6))
        missile.addChild(body)

        // Nose cone
        let nose = SKSpriteNode(color: UIColor(red: 0.8, green: 0.1, blue: 0.1, alpha: 1.0), size: CGSize(width: 5, height: 6))
        nose.position = CGPoint(x: 10, y: 0)
        missile.addChild(nose)

        // Engine flame
        let flame = SKSpriteNode(color: .orange, size: CGSize(width: 10, height: 5))
        flame.position = CGPoint(x: -12, y: 0)
        missile.addChild(flame)
        let flicker = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.4, duration: 0.04),
            SKAction.fadeAlpha(to: 1.0, duration: 0.04)
        ])
        flame.run(SKAction.repeatForever(flicker))

        // Start at the base missile silo
        let startPos = base.missileLaunchPoint
        missile.position = startPos
        worldNode.addChild(missile)

        // Arc path: launch up then curve down to the tank
        let endPos = tank.position
        let controlY = max(startPos.y, endPos.y) + 400
        let controlX = (startPos.x + endPos.x) / 2

        let path = CGMutablePath()
        path.move(to: .zero)
        path.addQuadCurve(
            to: CGPoint(x: endPos.x - startPos.x, y: endPos.y - startPos.y),
            control: CGPoint(x: controlX - startPos.x, y: controlY - startPos.y)
        )

        // Smoke trail — spawn puffs along the flight path
        let smokeAction = SKAction.repeatForever(SKAction.sequence([
            SKAction.run { [weak self, weak missile] in
                guard let self = self, let missile = missile, missile.parent != nil else { return }
                self.spawnMissileSmoke(at: missile.position)
            },
            SKAction.wait(forDuration: 0.04)
        ]))
        missile.run(smokeAction, withKey: "smoke")

        // Fly along the arc
        let follow = SKAction.follow(path, asOffset: true, orientToPath: true,
                                     duration: GameConfig.baseMissileFlightTime)

        let tankId = ObjectIdentifier(tank)
        missile.run(SKAction.sequence([follow, SKAction.run { [weak self, weak tank] in
            guard let self = self else { return }
            missile.removeAction(forKey: "smoke")
            missile.removeFromParent()

            self.missileTargets.remove(tankId)

            // Impact — big explosion and destroy the tank
            let impactPos = tank?.parent != nil ? tank!.position : endPos
            self.spawnBaseExplosion(at: impactPos)

            if let tank = tank, tank.parent != nil, tank.health > 0 {
                tank.health = 0
                // Disable physics immediately so it stops interacting
                tank.physicsBody?.categoryBitMask = PhysicsCategory.none
                tank.physicsBody?.contactTestBitMask = PhysicsCategory.none
                // Visual: flash white then disintegrate
                tank.run(SKAction.sequence([
                    SKAction.fadeOut(withDuration: 0.3),
                    SKAction.removeFromParent()
                ]))
                self.score += GameConfig.scorePerTankKill
            }
        }]))
    }

    private func launchBaseAirMissile(at jet: Jet) {
        let missile = SKNode()
        missile.zPosition = 8.5

        let body = SKSpriteNode(color: .white, size: CGSize(width: 20, height: 6))
        missile.addChild(body)

        let nose = SKSpriteNode(color: UIColor(red: 0.9, green: 0.15, blue: 0.15, alpha: 1.0), size: CGSize(width: 6, height: 6))
        nose.position = CGPoint(x: 12, y: 0)
        missile.addChild(nose)

        let flame = SKSpriteNode(color: .orange, size: CGSize(width: 12, height: 5))
        flame.position = CGPoint(x: -14, y: 0)
        missile.addChild(flame)
        flame.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.35, duration: 0.03),
            SKAction.fadeAlpha(to: 1.0, duration: 0.03)
        ])))

        missile.position = base.missileLaunchPoint
        worldNode.addChild(missile)

        let jetId = ObjectIdentifier(jet)
        var lastElapsed: CGFloat = 0
        var impacted = false

        let home = SKAction.customAction(withDuration: GameConfig.baseAirMissileMaxFlightTime) { [weak self, weak jet] node, elapsedTime in
            guard let self = self, let missileNode = node as? SKNode, missileNode.parent != nil, !impacted else { return }

            let dt = max(CGFloat(elapsedTime) - lastElapsed, 1.0 / 120.0)
            lastElapsed = CGFloat(elapsedTime)

            guard let jet = jet, jet.parent != nil, !jet.isCrashing, !jet.isDestroyed else {
                impacted = true
                self.airMissileTargets.remove(jetId)
                missileNode.removeFromParent()
                return
            }

            self.spawnMissileSmoke(at: missileNode.position)

            let dx = jet.position.x - missileNode.position.x
            let dy = jet.position.y - missileNode.position.y
            let distance = hypot(dx, dy)
            if distance <= 26 {
                impacted = true
                self.airMissileTargets.remove(jetId)
                missileNode.removeFromParent()
                self.spawnBaseExplosion(at: jet.position)
                if jet.shootDown() {
                    self.score += GameConfig.scorePerJetKill
                }
                return
            }

            let vx = dx / max(distance, 1) * GameConfig.baseAirMissileSpeed
            let vy = dy / max(distance, 1) * GameConfig.baseAirMissileSpeed
            missileNode.position = CGPoint(
                x: missileNode.position.x + vx * dt,
                y: missileNode.position.y + vy * dt
            )
            missileNode.zRotation = atan2(vy, vx)
        }

        missile.run(SKAction.sequence([
            home,
            SKAction.run { [weak self, weak missile] in
                guard let self = self else { return }
                self.airMissileTargets.remove(jetId)
                if !impacted {
                    missile?.removeFromParent()
                }
            }
        ]))
    }

    private func spawnMissileSmoke(at pos: CGPoint) {
        let diameter = CGFloat.random(in: 10...18)
        let smoke = SKSpriteNode(texture: BackgroundNode.radialGlowTexture(color: UIColor(white: 0.65, alpha: 0.5), diameter: 32), size: CGSize(width: diameter, height: diameter))
        smoke.position = pos
        smoke.zPosition = 7
        worldNode.addChild(smoke)

        smoke.run(SKAction.sequence([
            SKAction.group([
                SKAction.fadeOut(withDuration: 0.6),
                SKAction.scale(to: 2.5, duration: 0.6)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    private func spawnBaseExplosion(at point: CGPoint) {
        let explosion = Effects.fireball(radius: 105, duration: 0.7)
        explosion.position = point; explosion.zPosition = 10
        worldNode.addChild(explosion)
    }

    // MARK: - Entity Cleanup

    private func cleanupEntities() {
        tanks.removeAll { $0.parent == nil }
        jets.removeAll { $0.parent == nil }
        hostages.removeAll { $0.state == .dead && $0.parent == nil }
    }

    // MARK: - Mission Status

    var rescueObjectiveComplete: Bool {
        let allBarracksOpened = barracksArray.allSatisfy { $0.state != .closed }
        let livingHostagesInField = hostages.contains {
            $0.state == .released || $0.state == .walking || $0.state == .boarding
        }
        return totalRescued == totalHostages ||
            (totalRescued > 0 && allBarracksOpened && !livingHostagesInField &&
             helicopter.passengers == 0 && remainingHostages <= 0)
    }

    private func checkMissionStatus() {
        let allBarracksOpened = barracksArray.allSatisfy { $0.state != .closed }
        let livingHostagesInField = hostages.filter {
            $0.state == .released || $0.state == .walking || $0.state == .boarding
        }
        if rescueObjectiveComplete {
            if let boss, !boss.isDefeated {
                if !bossObjectiveAnnounced {
                    bossObjectiveAnnounced = true
                    hud.showMessage("SURVIVORS SAFE · DEFEAT \(boss.encounter.title)", duration: 4)
                }
                return
            }
            endGame(won: true)
            return
        }

        // Lose condition: no lives left (handled in helicopterDestroyed)
        // Lose condition: all hostages dead
        if totalDead >= totalHostages {
            endGame(won: false)
            return
        }

        // Lose condition: no remaining rescuable hostages and none onboard and none in field
        if allBarracksOpened && remainingHostages <= 0 && livingHostagesInField.isEmpty &&
           helicopter.passengers == 0 && totalRescued == 0 {
            endGame(won: false)
            return
        }
    }

    // MARK: - Helicopter Destruction

    private func helicopterDestroyed() {
        lives -= 1

        // Kill any passengers onboard
        hostagesLost(helicopter.passengers)

        // Explosion effect
        spawnExplosion(at: helicopter.position)

        if lives > 0 {
            // The helicopter's crash animation calls back into `respawnHelicopter` when it ends.
            hud.showMessage("HELICOPTER DESTROYED! LIVES: \(lives)", duration: 3.0)
        } else {
            hud.showMessage("GAME OVER", duration: 2.0)
            endGame(won: false)
        }
    }

    /// The chopper touched the sea away from any land: it is lost along with anyone aboard.
    private func ditchHelicopter() {
        guard helicopter.state != .destroyed else { return }
        lives -= 1
        hostagesLost(helicopter.passengers)
        helicopter.crashIntoWater()
        report(.ditched)

        if lives > 0 {
            hud.showMessage("DITCHED IN THE SEA! LIVES: \(lives)", duration: 3.0)
        } else {
            hud.showMessage("GAME OVER", duration: 2.0)
            endGame(won: false)
        }
    }

    /// Puts a fresh helicopter back on the pad once the crash sequence has finished.
    private func respawnHelicopter() {
        guard !gameOver, lives > 0 else { return }
        helicopter.reset(at: CGPoint(x: GameConfig.baseX, y: GameConfig.groundLevel + 60))
        hud.showMessage("BACK IN THE AIR", duration: 1.5)
    }

    private func spawnExplosion(at point: CGPoint) {
        let explosion = Effects.fireball(radius: 65, duration: 0.65)
        explosion.position = point; explosion.zPosition = 10
        worldNode.addChild(explosion)
    }

    // MARK: - Game End

    /// Rank the pilot held before this mission and after it, when they differ.
    private var pendingPromotion: NavyRank?

    func endGame(won: Bool) {
        guard !gameOver else { return }
        // Milestone missions cannot be cleared while their required boss is still alive.
        if won && bossEncounter != nil && boss?.isDefeated != true { return }
        gameOver = true
        missionWon = won

        if won {
            recordMissionComplete()
        }

        if won && level < GameConfig.totalLevels {
            advanceToNextLevel()
            return
        }

        let message = won ? "CAMPAIGN COMPLETE!" : "MISSION FAILED"
        hud.showMessage(message, duration: 3.0)

        run(SKAction.sequence([
            SKAction.wait(forDuration: 2.5),
            SKAction.run { [weak self] in
                guard let self = self else { return }
                self.presentAfterMission(transition: SKTransition.crossFade(withDuration: 1.5)) {
                    let scene = GameOverScene(size: GameConfig.sceneSize)
                    scene.finalScore = self.score
                    scene.jeepsDestroyed = self.jeepsDestroyed
                    scene.rescued = self.carriedRescued + self.totalRescued
                    scene.totalHostages = self.carriedRescued + self.carriedDead + self.totalHostages
                    scene.dead = self.carriedDead + self.totalDead
                    scene.won = won
                    scene.level = self.level
                    scene.earnedBadges = self.earnedBadgesThisGame
                    return scene
                }
            }
        ]))
    }

    /// Saves the win to the signed-in pilot and notes a promotion for the hand-off screen.
    private func recordMissionComplete() {
        guard let change = ProfileStore.shared.recordMissionComplete(level: level, score: score, rescued: totalRescued) else { return }
        report(.levelCompleted(level: level, cleanSweep: totalDead == 0, flawless: lives == livesAtStart))
        if change.after > change.before {
            pendingPromotion = NavyRank.all[change.after]
        }
    }

    // MARK: - Badges

    /// Forwards a notable event to the pilot's record and announces any badge it earned.
    private func report(_ event: GameEvent) {
        for badge in ProfileStore.shared.record(event) {
            earnedBadgesThisGame.append(badge)
            hud.showBadge(badge)
        }
    }

    /// Bookkeeping for a hostage death, whatever caused it.
    private func hostagesLost(_ count: Int) {
        guard count > 0 else { return }
        totalDead += count
        report(.hostagesKilled(count))
    }

    /// Applies one player hit and records the vehicle only when that hit destroys it.
    func damageEnemyVehicle(_ tank: Tank, byBomb: Bool) {
        guard tank.parent != nil, tank.takeDamage() else { return }
        score += GameConfig.scorePerTankKill
        if tank.unit == .jeep { jeepsDestroyed += 1 }
        report(tank.unit == .boat ? .shipSunk : .tankDestroyed)
        if byBomb { report(.bombKill) }
    }

    /// Shows the promotion ceremony first when one is due, then whatever comes next.
    private func presentAfterMission(transition: SKTransition, next: @escaping () -> SKScene) {
        guard let view else { return }
        let present = { [weak view] in
            guard let view else { return }
            let scene = next()
            scene.scaleMode = .aspectFit
            view.presentScene(scene, transition: transition)
        }
        if let rank = pendingPromotion, let profile = ProfileStore.shared.current {
            let ceremony = PromotionScene(size: GameConfig.sceneSize, profile: profile, rank: rank, onContinue: present)
            view.presentScene(ceremony, transition: SKTransition.fade(with: .black, duration: 1.0))
        } else {
            present()
        }
    }

    /// Mission cleared with levels remaining: carry score and lives into the next backdrop.
    private func advanceToNextLevel() {
        let nextLevel = level + 1
        let nextTheme = LevelTheme.theme(for: nextLevel)
        hud.showMessage("MISSION COMPLETE!  NEXT: \(nextTheme.name)", duration: 3.0)

        run(SKAction.sequence([
            SKAction.wait(forDuration: 3.0),
            SKAction.run { [weak self] in
                guard let self = self else { return }
                self.presentAfterMission(transition: SKTransition.fade(with: .black, duration: 1.5)) {
                    MissionBriefingScene(
                        size: GameConfig.sceneSize,
                        level: nextLevel,
                        score: self.score,
                        lives: self.lives,
                        carriedRescued: self.carriedRescued + self.totalRescued,
                        carriedDead: self.carriedDead + self.totalDead,
                        jeepsDestroyed: self.jeepsDestroyed,
                        previousRescued: self.totalRescued
                    )
                }
            }
        ]))
    }

    // MARK: - Physics Contact

    func didBegin(_ contact: SKPhysicsContact) {
        guard !gameOver else { return }

        let catA = contact.bodyA.categoryBitMask
        let catB = contact.bodyB.categoryBitMask

        // Helper to find which body matches a given category
        func node(for category: UInt32) -> SKNode? {
            if catA == category { return contact.bodyA.node }
            if catB == category { return contact.bodyB.node }
            return nil
        }

        let combined = catA | catB

        if combined == PhysicsCategory.playerBullet | PhysicsCategory.boss {
            guard let bullet = node(for: PhysicsCategory.playerBullet), bullet.parent != nil else { return }
            bullet.removeFromParent()
            damageBoss(byBomb: false)
            return
        }
        if combined == PhysicsCategory.playerBomb | PhysicsCategory.boss {
            handlePlayerBombImpact(bomb: node(for: PhysicsCategory.playerBomb), contactPoint: contact.contactPoint)
            return
        }

        // Player bullet + barracks
        if combined == PhysicsCategory.playerBullet | PhysicsCategory.barracks {
            handleBulletHitBarracks(bullet: node(for: PhysicsCategory.playerBullet),
                                    barracks: node(for: PhysicsCategory.barracks))
            return
        }

        // Player bullet + tank
        if combined == PhysicsCategory.playerBullet | PhysicsCategory.tank {
            handleBulletHitTank(bullet: node(for: PhysicsCategory.playerBullet),
                                tank: node(for: PhysicsCategory.tank))
            return
        }

        // Player bullet + jet
        if combined == PhysicsCategory.playerBullet | PhysicsCategory.jet {
            handleBulletHitJet(bullet: node(for: PhysicsCategory.playerBullet),
                               jet: node(for: PhysicsCategory.jet))
            return
        }

        // Player bullet + hostage (friendly fire)
        if combined == PhysicsCategory.playerBullet | PhysicsCategory.hostage {
            handleBulletHitHostage(bullet: node(for: PhysicsCategory.playerBullet),
                                   hostage: node(for: PhysicsCategory.hostage))
            return
        }

        // Enemy bullet + helicopter
        if combined == PhysicsCategory.enemyBullet | PhysicsCategory.helicopter {
            handleEnemyBulletHitHelicopter(bullet: node(for: PhysicsCategory.enemyBullet))
            return
        }

        // Player bomb + ground (or the sea)
        if combined == PhysicsCategory.playerBomb | PhysicsCategory.ground {
            handlePlayerBombImpact(bomb: node(for: PhysicsCategory.playerBomb), contactPoint: contact.contactPoint,
                                   hitWater: !isOverLand(contact.contactPoint.x))
            return
        }

        // Player bomb + tank
        if combined == PhysicsCategory.playerBomb | PhysicsCategory.tank {
            handlePlayerBombImpact(bomb: node(for: PhysicsCategory.playerBomb), contactPoint: contact.contactPoint)
            return
        }

        // Player bomb + barracks
        if combined == PhysicsCategory.playerBomb | PhysicsCategory.barracks {
            handlePlayerBombImpact(bomb: node(for: PhysicsCategory.playerBomb), contactPoint: contact.contactPoint)
            return
        }

        // Player bomb + hostage
        if combined == PhysicsCategory.playerBomb | PhysicsCategory.hostage {
            handlePlayerBombImpact(bomb: node(for: PhysicsCategory.playerBomb), contactPoint: contact.contactPoint)
            return
        }

        // Enemy bullet + hostage
        if combined == PhysicsCategory.enemyBullet | PhysicsCategory.hostage {
            handleEnemyBulletHitHostage(bullet: node(for: PhysicsCategory.enemyBullet),
                                        hostage: node(for: PhysicsCategory.hostage))
            return
        }
    }

    // MARK: - Contact Handlers

    private func handleBulletHitBarracks(bullet: SKNode?, barracks: SKNode?) {
        bullet?.removeFromParent()
        guard let barracksNode = barracks as? Barracks else { return }

        if barracksNode.hit() {
            let released = barracksNode.releaseHostages()
            for hostage in released {
                worldNode.addChild(hostage)
                hostages.append(hostage)
            }
            score += GameConfig.scorePerBarracksOpened
            difficultyManager.onBarracksOpened()
            hud.showMessage("BARRACKS OPENED! \(released.count) HOSTAGES!", duration: 2.0)
        }
    }

    private func handleBulletHitTank(bullet: SKNode?, tank: SKNode?) {
        bullet?.removeFromParent()
        guard let tankNode = tank as? Tank else { return }

        damageEnemyVehicle(tankNode, byBomb: false)
    }

    private func handleBulletHitJet(bullet: SKNode?, jet: SKNode?) {
        bullet?.removeFromParent()
        guard let jetNode = jet as? Jet else { return }

        if jetNode.takeDamage() {
            score += GameConfig.scorePerJetKill
            report(.jetDowned)
        }
    }

    private func handleBulletHitHostage(bullet: SKNode?, hostage: SKNode?) {
        bullet?.removeFromParent()
        guard let hostageNode = hostage as? Hostage else { return }
        guard hostageNode.state != .dead && hostageNode.state != .onboard && hostageNode.state != .rescued else { return }

        hostageNode.kill()
        hostagesLost(1)
        hud.showMessage("HOSTAGE KILLED!", duration: 2.0)
    }

    func handleEnemyBulletHitHelicopter(bullet: SKNode?) {
        bullet?.removeFromParent()
        guard !godMode, !helicopter.isInvulnerable, helicopter.state != .destroyed else { return }

        if helicopter.takeDamage() {
            helicopterDestroyed()
        }
    }

    private func handleEnemyBulletHitHostage(bullet: SKNode?, hostage: SKNode?) {
        bullet?.removeFromParent()
        guard let hostageNode = hostage as? Hostage else { return }
        guard hostageNode.state != .dead && hostageNode.state != .onboard && hostageNode.state != .rescued else { return }

        hostageNode.kill()
        hostagesLost(1)
    }

    private func handlePlayerBombImpact(bomb: SKNode?, contactPoint: CGPoint, hitWater: Bool = false) {
        guard let bombNode = bomb as? Bullet, bombNode.parent != nil else { return }

        bombNode.physicsBody?.categoryBitMask = PhysicsCategory.none
        bombNode.physicsBody?.contactTestBitMask = PhysicsCategory.none
        bombNode.removeFromParent()

        if hitWater {
            let splash = Effects.splash(width: 160, duration: 0.8)
            splash.position = CGPoint(x: contactPoint.x, y: GameConfig.groundLevel)
            splash.zPosition = 9
            worldNode.addChild(splash)
        } else {
            spawnExplosion(at: contactPoint)
        }
        applyBombBlast(at: contactPoint)
    }

    func applyBombBlast(at point: CGPoint) {
        let blastRadius = GameConfig.playerBombBlastRadius
        if let boss, boss.intersectsBlast(at: point, radius: blastRadius) { damageBoss(byBomb: true) }

        for tank in tanks {
            guard tank.parent != nil else { continue }
            if hypot(tank.position.x - point.x, tank.position.y - point.y) <= blastRadius {
                damageEnemyVehicle(tank, byBomb: true)
            }
        }

        for barracks in barracksArray {
            guard barracks.parent != nil else { continue }
            if hypot(barracks.position.x - point.x, barracks.position.y - point.y) <= blastRadius, barracks.hit() {
                let released = barracks.releaseHostages()
                for hostage in released {
                    worldNode.addChild(hostage)
                    hostages.append(hostage)
                }
                score += GameConfig.scorePerBarracksOpened
                difficultyManager.onBarracksOpened()
                hud.showMessage("BARRACKS OPENED! \(released.count) HOSTAGES!", duration: 2.0)
            }
        }

        for hostage in hostages {
            guard hostage.parent != nil else { continue }
            guard hostage.state != .dead && hostage.state != .onboard && hostage.state != .rescued else { continue }
            if hypot(hostage.position.x - point.x, hostage.position.y - point.y) <= blastRadius {
                hostage.kill()
                hostagesLost(1)
            }
        }
    }

    // MARK: - InputDelegate

    func inputMovement(dx: CGFloat, dy: CGFloat) {
        moveInputX = dx
        moveInputY = dy
    }

    func inputFire() {
        guard !isGamePaused else { return }
        isFiring = true
        helicopter.setFiring(true)
    }

    func inputStopFire() {
        isFiring = false
        helicopter.setFiring(false)
    }

    func inputFacingChanged(_ direction: FacingDirection) {
        guard !isGamePaused else { return }
        helicopter.setFacing(direction)
    }

    func inputPause() {
        guard !gameOver else { return }
        setPaused(!isGamePaused)
    }

    // MARK: - Pause Menu

    private(set) var isGamePaused = false
    private var pauseOverlay: SKNode?
    private var pauseOptionLabels: [SKLabelNode] = []
    private var pauseHighlight: SKShapeNode?
    private var pauseSelection = 0
    private var pauseStartedAt: TimeInterval = 0
    private var pauseStickLatched = false

    var menuNavigationActive: Bool { isGamePaused }

    /// Freezes the world (actions and physics) under a menu, or thaws it and shifts every
    /// timestamp forward by the time spent paused so nothing fires the instant play resumes.
    private func setPaused(_ paused: Bool) {
        guard paused != isGamePaused else { return }
        lastSwipeDirection = nil
        isGamePaused = paused
        worldNode.isPaused = paused
        physicsWorld.speed = paused ? 0 : 1

        if paused {
            pauseStartedAt = lastUpdateTime
            isFiring = false
            helicopter.setFiring(false)
            showPauseOverlay()
        } else {
            shiftTimers(by: lastUpdateTime - pauseStartedAt)
            hidePauseOverlay()
        }
    }

    private func shiftTimers(by interval: TimeInterval) {
        guard interval > 0 else { return }
        func shift(_ stamp: inout TimeInterval) { if stamp != 0 { stamp += interval } }
        shift(&lastTankSpawnTime)
        shift(&lastJetSpawnTime)
        shift(&lastMissileLaunchTime)
        shift(&lastAirMissileLaunchTime)
        shift(&lastFireTime)
        shift(&lastBombTime)
        shift(&lastWaterWarningTime)
        for tank in tanks { shift(&tank.lastFireTime) }
    }

    private var pauseQuitTitle: String {
        ProfileStore.shared.current != nil ? "QUIT TO MISSION BOARD" : "QUIT TO TITLE"
    }

    private func showPauseOverlay() {
        let overlay = SKNode()
        overlay.zPosition = 1400
        cameraNode.addChild(overlay)
        pauseOverlay = overlay

        let dim = SKSpriteNode(color: CampaignStyle.ink.withAlphaComponent(0.82), size: size)
        overlay.addChild(dim)

        let title = MenuStyle.label("HOLDING PATTERN", font: MenuStyle.titleFont, size: 110, color: MenuStyle.gold)
        title.position = CGPoint(x: 0, y: 150)
        overlay.addChild(title)

        pauseOptionLabels = []
        for (index, text) in ["RESUME", pauseQuitTitle].enumerated() {
            let label = MenuStyle.label(text, font: MenuStyle.titleFont, size: 48, color: .white)
            label.position = CGPoint(x: 0, y: 10 - CGFloat(index) * 84)
            overlay.addChild(label)
            pauseOptionLabels.append(label)
        }

        let highlight = SKShapeNode(rectOf: CGSize(width: 640, height: 68), cornerRadius: 14)
        highlight.fillColor = UIColor(white: 1, alpha: 0.08)
        highlight.strokeColor = MenuStyle.gold
        highlight.lineWidth = 3
        highlight.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.55, duration: 0.6),
            SKAction.fadeAlpha(to: 1.0, duration: 0.6)
        ])))
        overlay.addChild(highlight)
        pauseHighlight = highlight

        let hint = MenuStyle.label("SWIPE / STICK: CHOOSE   ·   CLICK / A: SELECT   ·   MENU / P: RESUME",
                                   font: MenuStyle.monoFont, size: 24, color: MenuStyle.dim)
        hint.position = CGPoint(x: 0, y: -190)
        overlay.addChild(hint)

        pauseSelection = 0
        pauseStickLatched = true   // ignore whatever the stick / finger is doing at the moment of pausing
        updatePauseHighlight()
    }

    private func hidePauseOverlay() {
        pauseOverlay?.removeFromParent()
        pauseOverlay = nil
        pauseOptionLabels = []
        pauseHighlight = nil
    }

    private func updatePauseHighlight() {
        guard !pauseOptionLabels.isEmpty else { return }
        pauseSelection = max(0, min(pauseSelection, pauseOptionLabels.count - 1))
        pauseHighlight?.position = pauseOptionLabels[pauseSelection].position
        for (index, label) in pauseOptionLabels.enumerated() {
            label.fontColor = index == pauseSelection ? MenuStyle.gold : .white
        }
    }

    /// Thumbstick or touch-surface position steps the selection once per deflection.
    private func updatePauseMenuInput() {
        let (_, y) = inputManager.pollMovement()
        if abs(y) < 0.3 {
            pauseStickLatched = false
            return
        }
        guard abs(y) > 0.6, !pauseStickLatched else { return }
        pauseStickLatched = true
        menuNavigate(y > 0 ? .up : .down)
    }

    /// Abandons the mission: nothing is recorded for the pilot.
    private func quitToMenu() {
        gameOver = true
        setPaused(false)
        let scene: SKScene = ProfileStore.shared.current != nil
            ? LevelSelectScene(size: GameConfig.sceneSize)
            : MenuScene(size: GameConfig.sceneSize)
        scene.scaleMode = .aspectFit
        view?.presentScene(scene, transition: SKTransition.fade(with: .black, duration: 0.8))
    }

    // MARK: MenuNavigable (only while paused)

    func menuNavigate(_ direction: MenuDirection) {
        guard isGamePaused else { return }
        switch direction {
        case .up: pauseSelection -= 1
        case .down: pauseSelection += 1
        default: return
        }
        updatePauseHighlight()
    }

    func menuSelect() {
        guard isGamePaused else { return }
        if pauseSelection == 0 {
            setPaused(false)
        } else {
            quitToMenu()
        }
    }

    /// The Menu button toggles pause through the GameController path; the matching UIPress is
    /// swallowed here so it does not toggle a second time.
    func menuBack() -> Bool { true }

    func inputBoost() {
        guard !gameOver, !isGamePaused else { return }
        helicopter.tryBoost()
    }

    func inputNextTrack() {
        MusicManager.shared.skipToNextTrack()
    }

    func inputToggleMusic() {
        MusicManager.shared.togglePaused()
    }

    private func dropPlayerBomb() {
        guard helicopter.state != .destroyed else { return }

        let currentTime = CACurrentMediaTime()
        guard currentTime - lastBombTime >= GameConfig.playerBombCooldown else { return }
        guard let bomb = helicopter.dropBomb() else { return }

        worldNode.addChild(bomb)
        lastBombTime = currentTime
    }

    func keyboardMove(x: CGFloat, y: CGFloat) {
        keyboardInputX = x
        keyboardInputY = y
        moveInputX = keyboardInputX
        moveInputY = keyboardInputY
    }

    func keyboardSetFire(_ active: Bool) {
        isFiring = active
        helicopter.setFiring(active)
    }

    func keyboardFaceLeft() {
        helicopter.setFacing(.left)
    }

    func keyboardFaceRight() {
        helicopter.setFacing(.right)
    }

    func keyboardFaceForward() {
        helicopter.setFacing(.forward)
    }

    // MARK: - Keyboard / Remote Presses (Fallback)

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses {
            if handleKeyboardPressBegan(press) {
                continue
            }

            switch press.type {
            case .select:
                isFiring = true
                helicopter.setFiring(true)
            case .playPause:
                inputNextTrack()
            case .upArrow:
                moveInputY = 1.0
            case .downArrow:
                moveInputY = -1.0
            case .leftArrow:
                moveInputX = -1.0
            case .rightArrow:
                moveInputX = 1.0
            case .menu:
                inputPause()
            default:
                break
            }
        }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses {
            if handleKeyboardPressEnded(press) {
                continue
            }

            switch press.type {
            case .select:
                isFiring = false
                helicopter.setFiring(false)
            case .upArrow:
                if moveInputY > 0 { moveInputY = 0 }
            case .downArrow:
                if moveInputY < 0 { moveInputY = 0 }
            case .leftArrow:
                if moveInputX < 0 { moveInputX = 0 }
            case .rightArrow:
                if moveInputX > 0 { moveInputX = 0 }
            default:
                break
            }
        }
    }

    private func handleKeyboardPressBegan(_ press: UIPress) -> Bool {
        if let code = press.key?.keyCode, code == .keyboardLeftShift || code == .keyboardRightShift {
            inputBoost()
            return true
        }

        guard let input = press.key?.charactersIgnoringModifiers.lowercased() else { return false }

        switch input {
        case " ":
            isFiring = true
            helicopter.setFiring(true)
            return true
        case "b":
            inputBoost()
            return true
        case "n":
            inputNextTrack()
            return true
        case "w":
            moveInputY = 1.0
            return true
        case "s":
            moveInputY = -1.0
            return true
        case "a":
            moveInputX = -1.0
            return true
        case "d":
            moveInputX = 1.0
            return true
        case "q":
            helicopter.setFacing(.left)
            return true
        case "e":
            helicopter.setFacing(.right)
            return true
        case "f":
            helicopter.setFacing(.forward)
            return true
        case "p":
            inputPause()
            return true
        default:
            return false
        }
    }

    private func handleKeyboardPressEnded(_ press: UIPress) -> Bool {
        guard let input = press.key?.charactersIgnoringModifiers.lowercased() else { return false }

        switch input {
        case " ":
            isFiring = false
            helicopter.setFiring(false)
            return true
        case "w":
            if moveInputY > 0 { moveInputY = 0 }
            return true
        case "s":
            if moveInputY < 0 { moveInputY = 0 }
            return true
        case "a":
            if moveInputX < 0 { moveInputX = 0 }
            return true
        case "d":
            if moveInputX > 0 { moveInputX = 0 }
            return true
        default:
            return false
        }
    }
}
