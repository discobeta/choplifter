import SpriteKit

class HUDNode: SKNode {

    // MARK: - Label References

    private let navigationLabel = SKLabelNode()
    private let radioLabel = SKLabelNode()
    private let mapDot = SKShapeNode(circleOfRadius: 5)
    private let bossPanel = SKNode()
    private let bossTitle = SKLabelNode()
    private let bossStatus = SKLabelNode()
    private let bossHealthFill = SKSpriteNode(color: CampaignStyle.amber, size: CGSize(width: 600, height: 12))
    private let livesLabel = SKLabelNode()
    private let livesShadow = SKLabelNode()

    private let healthLabel = SKLabelNode()
    private let healthShadow = SKLabelNode()
    private let healthBarFrame = SKShapeNode()
    private let healthBarFill = SKSpriteNode(color: .systemGreen, size: CGSize(width: 220, height: 18))

    private let scoreLabel = SKLabelNode()
    private let scoreShadow = SKLabelNode()

    private let dangerLabel = SKLabelNode()
    private let dangerShadow = SKLabelNode()

    private let passengersLabel = SKLabelNode()
    private let passengersShadow = SKLabelNode()

    private let messageLabel = SKLabelNode()
    private let messageShadow = SKLabelNode()

    private let rescuedLabel = SKLabelNode()
    private let rescuedShadow = SKLabelNode()

    private let boostLabel = SKLabelNode()
    private let boostShadow = SKLabelNode()

    private let nowPlayingLabel = SKLabelNode()
    private let nowPlayingShadow = SKLabelNode()
    private let boostBarFrame = SKShapeNode()
    private let boostBarFill = SKSpriteNode(color: CampaignStyle.amber, size: CGSize(width: 180, height: 12))
    private static let boostBarSize = CGSize(width: 180, height: 12)

    // MARK: - State

    private var currentRescued: Int = 0
    private var currentRemaining: Int = GameConfig.hostagesPerBarracks * GameConfig.totalBarracks
    private var currentLevel: Int = 1
    private var currentDanger: Int = 0

    // MARK: - Constants

    private static let fontName = "Courier-Bold"
    private static let fontSize: CGFloat = 28
    private static let shadowOffset: CGFloat = 2
    private static let healthBarSize = CGSize(width: 220, height: 18)

    // MARK: - Init

    private let sceneSize: CGSize

    init(sceneSize: CGSize) {
        self.sceneSize = sceneSize
        super.init()

        let halfWidth = sceneSize.width / 2
        let halfHeight = sceneSize.height / 2
        let topY = halfHeight - 40
        let bottomY = -halfHeight + 40
        for (height, y) in [(CGFloat(146), halfHeight - 73), (CGFloat(76), -halfHeight + 38)] {
            let backing = SKSpriteNode(color: CampaignStyle.ink.withAlphaComponent(0.88), size: CGSize(width: sceneSize.width, height: height))
            backing.position.y = y; backing.zPosition = -2; addChild(backing)
        }
        let rule = SKSpriteNode(color: CampaignStyle.amber.withAlphaComponent(0.7), size: CGSize(width: sceneSize.width, height: 2))
        rule.position.y = halfHeight - 146; rule.zPosition = -1; addChild(rule)
        navigationLabel.fontName = MenuStyle.monoFont; navigationLabel.fontSize = 21
        navigationLabel.fontColor = CampaignStyle.amber; navigationLabel.horizontalAlignmentMode = .right
        navigationLabel.position = CGPoint(x: halfWidth - 45, y: topY - 50); addChild(navigationLabel)
        radioLabel.fontName = MenuStyle.monoFont; radioLabel.fontSize = 24
        radioLabel.fontColor = CampaignStyle.paper; radioLabel.position.y = -halfHeight + 180
        radioLabel.alpha = 0; addChild(radioLabel)
        let route = SKSpriteNode(color: MenuStyle.dim.withAlphaComponent(0.5), size: CGSize(width: 320, height: 2))
        route.position = CGPoint(x: halfWidth - 205, y: topY - 91); addChild(route)
        for x in [GameConfig.baseX] + GameConfig.barracksPositions {
            let point = SKShapeNode(circleOfRadius: 3)
            point.fillColor = x == GameConfig.baseX ? .green : CampaignStyle.amber; point.strokeColor = .clear
            point.position = CGPoint(x: halfWidth - 365 + x / GameConfig.worldWidth * 320, y: topY - 91); addChild(point)
        }
        mapDot.fillColor = CampaignStyle.paper; mapDot.strokeColor = CampaignStyle.amber
        mapDot.position.y = topY - 91; addChild(mapDot)

        // Top-left: Lives
        configureLabelPair(
            label: livesLabel, shadow: livesShadow,
            text: "LIVES: \(GameConfig.playerLives)",
            position: CGPoint(x: -halfWidth + 40, y: topY),
            alignment: .left
        )

        configureLabelPair(
            label: healthLabel, shadow: healthShadow,
            text: "AIRFRAME",
            position: CGPoint(x: -110, y: topY),
            alignment: .center
        )

        configureHealthBar(position: CGPoint(x: 0, y: topY - 34))

        // Under lives: boost meter
        configureLabelPair(
            label: boostLabel, shadow: boostShadow,
            text: "BOOST",
            position: CGPoint(x: -halfWidth + 40, y: topY - 40),
            alignment: .left
        )
        boostLabel.fontSize = 22
        boostShadow.fontSize = 22
        configureBoostBar(position: CGPoint(x: -halfWidth + 40 + HUDNode.boostBarSize.width / 2, y: topY - 62))

        // Top-center: Score
        configureLabelPair(
            label: scoreLabel, shadow: scoreShadow,
            text: "SCORE: 0",
            position: CGPoint(x: 0, y: topY - 72),
            alignment: .center
        )

        // Under score: now-playing toast (hidden until a track changes)
        configureLabelPair(
            label: nowPlayingLabel, shadow: nowPlayingShadow,
            text: "",
            position: CGPoint(x: 0, y: topY - 106),
            alignment: .center
        )
        nowPlayingLabel.fontSize = 20
        nowPlayingShadow.fontSize = 20
        nowPlayingLabel.fontColor = UIColor(red: 0.85, green: 0.95, blue: 1.0, alpha: 1.0)
        nowPlayingLabel.alpha = 0
        nowPlayingShadow.alpha = 0

        // Top-right: Danger Level
        configureLabelPair(
            label: dangerLabel, shadow: dangerShadow,
            text: "LEVEL 1   DANGER: 0",
            position: CGPoint(x: halfWidth - 40, y: topY),
            alignment: .left
        )
        dangerLabel.horizontalAlignmentMode = .right
        dangerShadow.horizontalAlignmentMode = .right

        // Bottom-left: Passengers onboard
        configureLabelPair(
            label: passengersLabel, shadow: passengersShadow,
            text: "ONBOARD: 0/\(GameConfig.maxPassengers)",
            position: CGPoint(x: -halfWidth + 40, y: bottomY),
            alignment: .left
        )

        // Bottom-center: Message area
        configureLabelPair(
            label: messageLabel, shadow: messageShadow,
            text: "",
            position: CGPoint(x: 0, y: bottomY + 85),
            alignment: .center
        )
        messageLabel.fontSize = 32
        messageShadow.fontSize = 32
        messageLabel.alpha = 0
        messageShadow.alpha = 0

        // Bottom-right: Rescued / Remaining
        let totalHostages = GameConfig.hostagesPerBarracks * GameConfig.totalBarracks
        configureLabelPair(
            label: rescuedLabel, shadow: rescuedShadow,
            text: "RESCUED: 0 / REMAINING: \(totalHostages)",
            position: CGPoint(x: halfWidth - 40, y: bottomY),
            alignment: .right
        )

        zPosition = 1000
        bossPanel.name = "bossHUD"
        bossPanel.position.y = halfHeight - 200
        bossPanel.isHidden = true
        let bossBacking = SKShapeNode(rectOf: CGSize(width: 680, height: 88), cornerRadius: 6)
        bossBacking.fillColor = CampaignStyle.ink.withAlphaComponent(0.9)
        bossBacking.strokeColor = CampaignStyle.amber.withAlphaComponent(0.5)
        bossPanel.addChild(bossBacking)
        bossTitle.fontName = MenuStyle.titleFont; bossTitle.fontSize = 28
        bossTitle.fontColor = CampaignStyle.paper; bossTitle.position.y = 19; bossPanel.addChild(bossTitle)
        let rail = SKSpriteNode(color: UIColor(white: 0.2, alpha: 1), size: CGSize(width: 600, height: 12))
        rail.position.y = -2; bossPanel.addChild(rail)
        bossHealthFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        bossHealthFill.position = CGPoint(x: -300, y: -2); bossPanel.addChild(bossHealthFill)
        bossStatus.fontName = MenuStyle.monoFont; bossStatus.fontSize = 16
        bossStatus.fontColor = CampaignStyle.amber; bossStatus.position.y = -29; bossPanel.addChild(bossStatus)
        addChild(bossPanel)
    }

    func updateBoss(_ boss: BossEnemy) {
        bossPanel.isHidden = false
        let title = "\(boss.encounter.title)  ·  \(boss.health) / \(boss.encounter.maxHealth)"
        if bossTitle.text != title { bossTitle.text = title }
        bossHealthFill.xScale = CGFloat(boss.health) / CGFloat(boss.encounter.maxHealth)
        bossHealthFill.color = boss.isEnraged ? .systemRed : CampaignStyle.amber
        if bossStatus.text != boss.status { bossStatus.text = boss.status }
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Update Methods

    func updateLives(_ lives: Int) {
        let text = "LIVES: \(lives)"
        if livesLabel.text != text { livesLabel.text = text }
        if livesShadow.text != text { livesShadow.text = text }
    }

    func updateHealth(_ health: Int, maxHealth: Int) {
        let text = "AIRFRAME \(health)/\(maxHealth)"
        if healthLabel.text != text { healthLabel.text = text }
        if healthShadow.text != text { healthShadow.text = text }

        let clampedMax = max(maxHealth, 1)
        let ratio = max(0, min(CGFloat(health) / CGFloat(clampedMax), 1))
        healthBarFill.xScale = ratio
        healthBarFill.color = ratio > 0.6 ? .systemGreen : (ratio > 0.3 ? .systemYellow : .systemRed)
    }

    func updatePassengers(_ count: Int) {
        let text = "ONBOARD: \(count)/\(GameConfig.maxPassengers)"
        if passengersLabel.text != text { passengersLabel.text = text }
        if passengersShadow.text != text { passengersShadow.text = text }
    }

    func updateRescued(_ count: Int) {
        currentRescued = count
        updateRescuedRemainingText()
    }

    func updateRemaining(_ count: Int) {
        currentRemaining = count
        updateRescuedRemainingText()
    }

    func updateScore(_ score: Int) {
        let text = "SCORE: \(score)"
        if scoreLabel.text != text { scoreLabel.text = text }
        if scoreShadow.text != text { scoreShadow.text = text }
    }

    func updateDangerLevel(_ level: Int) {
        currentDanger = level
        refreshDangerText()
    }

    func updateLevel(_ level: Int) {
        currentLevel = level
        refreshDangerText()
    }

    private func refreshDangerText() {
        let text = "SORTIE \(currentLevel)   DANGER: \(currentDanger)"
        if dangerLabel.text != text { dangerLabel.text = text }
        if dangerShadow.text != text { dangerShadow.text = text }
    }

    func showMessage(_ text: String, duration: TimeInterval = 2.0) {
        if messageLabel.text != text { messageLabel.text = text }
        if messageShadow.text != text { messageShadow.text = text }

        messageLabel.removeAllActions()
        messageShadow.removeAllActions()

        messageLabel.alpha = 1.0
        messageShadow.alpha = 1.0

        let wait = SKAction.wait(forDuration: duration)
        let fadeOut = SKAction.fadeOut(withDuration: 0.5)
        let sequence = SKAction.sequence([wait, fadeOut])

        messageLabel.run(sequence)
        messageShadow.run(sequence)
    }

    // MARK: - Badge toasts

    private var badgeQueue: [Badge] = []
    private var isShowingBadge = false

    /// Slides a "badge earned" card in from the right edge; several queue up one after another.
    func showBadge(_ badge: Badge) {
        badgeQueue.append(badge)
        showNextBadgeIfIdle()
    }

    private func showNextBadgeIfIdle() {
        guard !isShowingBadge, !badgeQueue.isEmpty else { return }
        isShowingBadge = true
        let badge = badgeQueue.removeFirst()

        let cardSize = CGSize(width: 560, height: 116)
        let card = SKNode()
        card.zPosition = 60
        let restingX = sceneSize.width / 2 - cardSize.width / 2 - 30
        card.position = CGPoint(x: sceneSize.width / 2 + cardSize.width, y: sceneSize.height / 2 - 250)
        addChild(card)

        let panel = SKShapeNode(rectOf: cardSize, cornerRadius: 18)
        panel.fillColor = UIColor(red: 0.05, green: 0.06, blue: 0.14, alpha: 0.92)
        panel.strokeColor = UIColor(red: 1.0, green: 0.80, blue: 0.30, alpha: 1.0)
        panel.lineWidth = 3
        card.addChild(panel)

        let icon = SKLabelNode(fontNamed: "Helvetica")
        icon.text = badge.icon
        icon.fontSize = 60
        icon.verticalAlignmentMode = .center
        icon.position = CGPoint(x: -cardSize.width / 2 + 62, y: 0)
        card.addChild(icon)

        let heading = SKLabelNode(fontNamed: "Courier-Bold")
        heading.text = "BADGE EARNED"
        heading.fontSize = 20
        heading.fontColor = UIColor(red: 1.0, green: 0.80, blue: 0.30, alpha: 1.0)
        heading.horizontalAlignmentMode = .left
        heading.verticalAlignmentMode = .center
        heading.position = CGPoint(x: -cardSize.width / 2 + 120, y: 26)
        card.addChild(heading)

        let title = SKLabelNode(fontNamed: "Futura-CondensedExtraBold")
        title.text = badge.title.uppercased()
        title.fontSize = 36
        title.fontColor = .white
        title.horizontalAlignmentMode = .left
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: -cardSize.width / 2 + 120, y: -6)
        card.addChild(title)

        let detail = SKLabelNode(fontNamed: "Courier-Bold")
        detail.text = badge.detail.uppercased()
        detail.fontSize = 16
        detail.fontColor = UIColor(white: 0.75, alpha: 1.0)
        detail.horizontalAlignmentMode = .left
        detail.verticalAlignmentMode = .center
        detail.position = CGPoint(x: -cardSize.width / 2 + 120, y: -36)
        card.addChild(detail)

        let slideIn = SKAction.moveTo(x: restingX, duration: 0.45)
        slideIn.timingMode = .easeOut
        let slideOut = SKAction.moveTo(x: sceneSize.width / 2 + cardSize.width, duration: 0.4)
        slideOut.timingMode = .easeIn
        card.run(SKAction.sequence([
            slideIn,
            SKAction.wait(forDuration: 3.2),
            slideOut,
            SKAction.removeFromParent(),
            SKAction.run { [weak self] in
                self?.isShowingBadge = false
                self?.showNextBadgeIfIdle()
            }
        ]))
    }

    /// Brief toast naming the track that just started.
    func showNowPlaying(_ title: String) {
        showMusicNotice("♪ NOW PLAYING: \(title.uppercased())")
    }

    /// Brief toast in the music slot, e.g. when the player pauses the soundtrack.
    func showMusicNotice(_ text: String) {
        if nowPlayingLabel.text != text { nowPlayingLabel.text = text }
        if nowPlayingShadow.text != text { nowPlayingShadow.text = text }

        let sequence = SKAction.sequence([
            SKAction.fadeIn(withDuration: 0.3),
            SKAction.wait(forDuration: 3.5),
            SKAction.fadeOut(withDuration: 0.8)
        ])
        for node in [nowPlayingLabel, nowPlayingShadow] {
            node.removeAllActions()
            node.run(sequence)
        }
    }

    /// Boost meter: draining orange while active, grey while recharging, cyan when ready.
    func updateBoost(fraction: CGFloat, isBoosting: Bool) {
        let ratio = max(0, min(fraction, 1))
        boostBarFill.xScale = ratio

        let ready = !isBoosting && ratio >= 1
        let text = isBoosting ? "BOOST!" : (ready ? "BOOST READY" : "BOOST")
        if boostLabel.text != text { boostLabel.text = text }
        if boostShadow.text != text { boostShadow.text = text }
        if isBoosting {
            boostBarFill.color = UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 1.0)
        } else if ready {
            boostBarFill.color = CampaignStyle.amber
        } else {
            boostBarFill.color = UIColor(white: 0.6, alpha: 1.0)
        }
        boostLabel.fontColor = ready || isBoosting ? boostBarFill.color : .white
    }

    func showRadio(_ text: String) {
        if radioLabel.text != text { radioLabel.text = text }
        radioLabel.removeAllActions()
        radioLabel.run(.sequence([.fadeIn(withDuration: 0.3), .wait(forDuration: 6), .fadeOut(withDuration: 0.5)]))
    }

    func updateNavigation(task: String, delta: CGFloat, worldX: CGFloat) {
        let arrow = abs(delta) < 90 ? "▼" : (delta < 0 ? "◀" : "▶")
        let text = "\(task)  \(arrow) \(Int(abs(delta) / 10))m"
        if navigationLabel.text != text { navigationLabel.text = text }
        mapDot.position.x = sceneSize.width / 2 - 365 + max(0, min(GameConfig.worldWidth, worldX)) / GameConfig.worldWidth * 320
    }

    // MARK: - Private Helpers

    private func configureBoostBar(position: CGPoint) {
        let frameRect = CGRect(
            x: -HUDNode.boostBarSize.width / 2,
            y: -HUDNode.boostBarSize.height / 2,
            width: HUDNode.boostBarSize.width,
            height: HUDNode.boostBarSize.height
        )
        boostBarFrame.path = CGPath(rect: frameRect, transform: nil)
        boostBarFrame.fillColor = UIColor(white: 0.08, alpha: 0.8)
        boostBarFrame.strokeColor = UIColor.white.withAlphaComponent(0.9)
        boostBarFrame.lineWidth = 2
        boostBarFrame.position = position
        addChild(boostBarFrame)

        boostBarFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        boostBarFill.position = CGPoint(x: position.x - HUDNode.boostBarSize.width / 2, y: position.y)
        boostBarFill.zPosition = 1
        addChild(boostBarFill)

        updateBoost(fraction: 1, isBoosting: false)
    }

    private func updateRescuedRemainingText() {
        let text = "RESCUED: \(currentRescued) / REMAINING: \(currentRemaining)"
        if rescuedLabel.text != text { rescuedLabel.text = text }
        if rescuedShadow.text != text { rescuedShadow.text = text }
    }

    private func configureHealthBar(position: CGPoint) {
        let frameRect = CGRect(
            x: -HUDNode.healthBarSize.width / 2,
            y: -HUDNode.healthBarSize.height / 2,
            width: HUDNode.healthBarSize.width,
            height: HUDNode.healthBarSize.height
        )

        healthBarFrame.path = CGPath(rect: frameRect, transform: nil)
        healthBarFrame.fillColor = UIColor(white: 0.08, alpha: 0.8)
        healthBarFrame.strokeColor = UIColor.white.withAlphaComponent(0.9)
        healthBarFrame.lineWidth = 2
        healthBarFrame.position = position
        healthBarFrame.zPosition = 0
        addChild(healthBarFrame)

        healthBarFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        healthBarFill.position = CGPoint(x: position.x - HUDNode.healthBarSize.width / 2, y: position.y)
        healthBarFill.zPosition = 1
        addChild(healthBarFill)

        updateHealth(GameConfig.helicopterHealth, maxHealth: GameConfig.helicopterHealth)
    }

    private func configureLabelPair(
        label: SKLabelNode,
        shadow: SKLabelNode,
        text: String,
        position: CGPoint,
        alignment: SKLabelHorizontalAlignmentMode
    ) {
        // Shadow
        shadow.fontName = HUDNode.fontName
        shadow.fontSize = HUDNode.fontSize
        shadow.fontColor = .black
        shadow.horizontalAlignmentMode = alignment
        shadow.verticalAlignmentMode = .center
        if shadow.text != text { shadow.text = text }
        shadow.position = CGPoint(
            x: position.x + HUDNode.shadowOffset,
            y: position.y - HUDNode.shadowOffset
        )
        shadow.zPosition = 0
        addChild(shadow)

        // Foreground
        label.fontName = HUDNode.fontName
        label.fontSize = HUDNode.fontSize
        label.fontColor = CampaignStyle.paper
        label.horizontalAlignmentMode = alignment
        label.verticalAlignmentMode = .center
        if label.text != text { label.text = text }
        label.position = position
        label.zPosition = 1
        addChild(label)
    }
}
