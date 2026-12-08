import SpriteKit

class GameOverScene: SKScene, MenuNavigable {

    private var isTransitioning = false
    private var controls: MenuControls?

    // MARK: - Game Result Properties

    var finalScore: Int = 0
    var jeepsDestroyed: Int = 0
    var rescued: Int = 0
    var totalHostages: Int = 64
    var dead: Int = 0
    var won: Bool = false
    var level: Int = 1
    /// Badges earned during the game that just ended.
    var earnedBadges: [Badge] = []

    // MARK: - Convenience Init

    convenience init(size: CGSize, score: Int, rescued: Int, totalHostages: Int, dead: Int, won: Bool) {
        self.init(size: size)
        self.finalScore = score
        self.rescued = rescued
        self.totalHostages = totalHostages
        self.dead = dead
        self.won = won
    }

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        controls = MenuControls(scene: self)
        backgroundColor = UIColor(red: 0.02, green: 0.02, blue: 0.08, alpha: 1.0)
        setupBackdrop()
        setupTitle()
        setupStats()
        setupBadges()
        setupActions()
        let epilogue = won ? CampaignMission.mission(GameConfig.totalLevels).aftermath : "The rescue corridor is still open. Regroup at Haven and fly again."
        let story = CampaignStyle.text(epilogue, x: 220, y: size.height * 0.76, size: 26, width: 1480, font: MenuStyle.bodyFont)
        story.zPosition = 15; addChild(story)
    }

    // MARK: - Badges

    /// Row of the badges picked up this game, between the stats and the prompts.
    private func setupBadges() {
        guard !earnedBadges.isEmpty else { return }
        let appearDelay = 1.0 + 6 * 0.5
        let rowY = size.height * 0.29
        let spacing: CGFloat = 230
        let startX = size.width / 2 - CGFloat(earnedBadges.count - 1) * spacing / 2

        let heading = MenuStyle.label("BADGES EARNED", font: MenuStyle.monoFont, size: 24, color: MenuStyle.gold)
        heading.position = CGPoint(x: size.width / 2, y: rowY + 62)
        heading.zPosition = 10
        heading.alpha = 0
        addChild(heading)
        heading.run(SKAction.sequence([SKAction.wait(forDuration: appearDelay), SKAction.fadeIn(withDuration: 0.4)]))

        for (index, badge) in earnedBadges.enumerated() {
            let card = SKNode()
            card.position = CGPoint(x: startX + CGFloat(index) * spacing, y: rowY)
            card.zPosition = 10
            card.alpha = 0
            card.setScale(0.6)
            addChild(card)

            let ring = SKShapeNode(circleOfRadius: 40)
            ring.fillColor = UIColor(red: 0.05, green: 0.06, blue: 0.14, alpha: 0.9)
            ring.strokeColor = MenuStyle.gold
            ring.lineWidth = 3
            card.addChild(ring)
            let icon = MenuStyle.label(badge.icon, font: MenuStyle.bodyFont, size: 44, color: .white)
            icon.position = CGPoint(x: 0, y: -2)
            card.addChild(icon)
            let title = MenuStyle.label(badge.title.uppercased(), font: MenuStyle.monoFont, size: 18, color: .white)
            title.position = CGPoint(x: 0, y: -62)
            card.addChild(title)

            let pop = SKAction.group([SKAction.fadeIn(withDuration: 0.3), SKAction.scale(to: 1.0, duration: 0.35)])
            pop.timingMode = .easeOut
            card.run(SKAction.sequence([SKAction.wait(forDuration: appearDelay + 0.2 + Double(index) * 0.25), pop]))
        }
    }

    // MARK: - Backdrop

    /// The backdrop of the level the player ended on, dimmed so the stats stay readable.
    private func setupBackdrop() {
        let backdrop = BackgroundNode(
            theme: LevelTheme.theme(for: level),
            sceneSize: size,
            worldWidth: GameConfig.worldWidth,
            seed: UInt64(level) &+ 99
        )
        backdrop.position = CGPoint(x: size.width / 2, y: size.height / 2)
        backdrop.zPosition = -200
        addChild(backdrop)

        let dim = SKSpriteNode(color: UIColor(red: 0.01, green: 0.01, blue: 0.04, alpha: 0.72), size: size)
        dim.position = backdrop.position
        dim.zPosition = -50
        addChild(dim)
    }

    // MARK: - Title

    private func setupTitle() {
        let titleText = won ? "CAMPAIGN COMPLETE" : "LANTERN DOWN"
        let titleColor = won
            ? UIColor(red: 0.3, green: 1.0, blue: 0.3, alpha: 1.0)
            : UIColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 1.0)

        let title = SKLabelNode(fontNamed: "Helvetica-Bold")
        title.text = titleText
        title.fontSize = 72
        title.fontColor = titleColor
        title.position = CGPoint(x: size.width / 2, y: size.height * 0.82)
        title.zPosition = 10
        title.alpha = 0
        addChild(title)

        // Glow
        let glow = SKLabelNode(fontNamed: "Helvetica-Bold")
        glow.text = titleText
        glow.fontSize = 72
        glow.fontColor = titleColor.withAlphaComponent(0.3)
        glow.position = title.position
        glow.zPosition = 9
        glow.alpha = 0
        glow.setScale(1.05)
        addChild(glow)

        title.run(SKAction.fadeIn(withDuration: 0.8))
        glow.run(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.4, duration: 0.8),
            SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.15, duration: 2.0),
                SKAction.fadeAlpha(to: 0.4, duration: 2.0)
            ]))
        ]))
    }

    // MARK: - Stats Display

    private func setupStats() {
        let rating = calculateRating()
        let ratingColor = colorForRating(rating)

        let levelText = won
            ? "Final Sector Secured:  \(GameConfig.totalLevels) / \(GameConfig.totalLevels)"
            : "Sector Reached:  \(level) / \(GameConfig.totalLevels)"

        let statLines: [(String, UIColor)] = [
            ("Score:  \(String(format: "%05d", finalScore))", .white),
            (levelText, UIColor(red: 0.85, green: 0.85, blue: 1.0, alpha: 1.0)),
            ("Hostages Rescued:  \(rescued) / \(totalHostages)", UIColor(red: 0.3, green: 1.0, blue: 0.3, alpha: 1.0)),
            ("Hostages Lost:  \(dead)", dead > 0 ? UIColor(red: 1.0, green: 0.4, blue: 0.4, alpha: 1.0) : UIColor(white: 0.7, alpha: 1.0)),
            ("Jeeps Destroyed:  \(jeepsDestroyed)", MenuStyle.gold),
            ("Rating:  \(rating)", ratingColor)
        ]

        let startY = size.height * 0.66
        let lineSpacing: CGFloat = 50

        for (index, stat) in statLines.enumerated() {
            let label = SKLabelNode(fontNamed: "Courier-Bold")
            label.text = stat.0
            label.fontSize = 36
            label.fontColor = stat.1
            label.horizontalAlignmentMode = .center
            label.position = CGPoint(x: size.width / 2, y: startY - CGFloat(index) * lineSpacing)
            label.zPosition = 10
            label.alpha = 0
            addChild(label)

            // Staggered appearance
            let delay = 1.0 + Double(index) * 0.5
            label.run(SKAction.sequence([
                SKAction.wait(forDuration: delay),
                SKAction.group([
                    SKAction.fadeIn(withDuration: 0.4),
                    SKAction.moveBy(x: 0, y: 10, duration: 0.0),
                    SKAction.moveBy(x: 0, y: -10, duration: 0.4)
                ])
            ]))
        }

        // Decorative divider line below stats
        let divider = SKShapeNode(rectOf: CGSize(width: 500, height: 2), cornerRadius: 1)
        divider.fillColor = UIColor(white: 0.3, alpha: 1.0)
        divider.strokeColor = .clear
        divider.position = CGPoint(x: size.width / 2, y: startY - CGFloat(statLines.count) * lineSpacing + 10)
        divider.zPosition = 10
        divider.alpha = 0
        addChild(divider)

        let dividerDelay = 1.0 + Double(statLines.count) * 0.5
        divider.run(SKAction.sequence([
            SKAction.wait(forDuration: dividerDelay),
            SKAction.fadeAlpha(to: 0.5, duration: 0.4)
        ]))
    }

    // MARK: - Action Prompts

    private func setupActions() {
        let appearDelay = 3.5

        // Play Again
        let playAgain = SKLabelNode(fontNamed: "Helvetica-Bold")
        playAgain.text = "SELECT / A  ·  MISSION BOARD"
        playAgain.fontSize = 36
        playAgain.fontColor = .white
        playAgain.position = CGPoint(x: size.width / 2, y: size.height * (earnedBadges.isEmpty ? 0.22 : 0.17))
        playAgain.zPosition = 10
        playAgain.alpha = 0
        addChild(playAgain)

        let pulse = SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.3, duration: 1.0),
            SKAction.fadeAlpha(to: 1.0, duration: 1.0)
        ]))

        playAgain.run(SKAction.sequence([
            SKAction.wait(forDuration: appearDelay),
            SKAction.fadeIn(withDuration: 0.6),
            pulse
        ]))

        // Menu hint
        let menuHint = SKLabelNode(fontNamed: "Helvetica")
        menuHint.text = "MENU to return to title"
        menuHint.fontSize = 24
        menuHint.fontColor = UIColor(white: 0.5, alpha: 1.0)
        menuHint.position = CGPoint(x: size.width / 2, y: size.height * (earnedBadges.isEmpty ? 0.14 : 0.10))
        menuHint.zPosition = 10
        menuHint.alpha = 0
        addChild(menuHint)

        menuHint.run(SKAction.sequence([
            SKAction.wait(forDuration: appearDelay + 0.5),
            SKAction.fadeAlpha(to: 0.6, duration: 0.6)
        ]))
    }

    // MARK: - Rating Calculation

    private func calculateRating() -> String {
        guard totalHostages > 0 else { return "F" }
        let percentage = Double(rescued) / Double(totalHostages)
        switch percentage {
        case 0.95...1.0: return "S"
        case 0.85..<0.95: return "A"
        case 0.70..<0.85: return "B"
        case 0.50..<0.70: return "C"
        case 0.25..<0.50: return "D"
        default: return "F"
        }
    }

    private func colorForRating(_ rating: String) -> UIColor {
        switch rating {
        case "S": return UIColor(red: 1.0, green: 0.85, blue: 0.0, alpha: 1.0)   // Gold
        case "A": return UIColor(red: 0.3, green: 1.0, blue: 0.3, alpha: 1.0)     // Green
        case "B": return UIColor(red: 0.3, green: 0.7, blue: 1.0, alpha: 1.0)     // Blue
        case "C": return UIColor(white: 0.8, alpha: 1.0)                           // Light gray
        case "D": return UIColor(red: 1.0, green: 0.6, blue: 0.2, alpha: 1.0)     // Orange
        default:  return UIColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 1.0)     // Red
        }
    }

    // MARK: - Input Handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !touches.isEmpty else { return }
        restartGame()
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses {
            if isRestartKeyPress(press) {
                restartGame()
                return
            }

            switch press.type {
            case .select, .playPause:
                restartGame()
                return
            case .menu:
                goToMenu()
                return
            default:
                break
            }
        }
    }

    // MARK: - Scene Transitions

    func handlePrimaryAction() {
        restartGame()
    }

    func handleMenuAction() {
        goToMenu()
    }

    /// Back to the mission board when a pilot is signed in, otherwise straight into level 1.
    private func restartGame() {
        guard !isTransitioning else { return }
        isTransitioning = true

        let scene: SKScene = ProfileStore.shared.current != nil
            ? LevelSelectScene(size: GameConfig.sceneSize)
            : MissionBriefingScene(size: GameConfig.sceneSize, level: 1)
        scene.scaleMode = .aspectFit
        view?.presentScene(scene, transition: SKTransition.crossFade(withDuration: 1.0))
    }

    // MARK: - MenuNavigable

    func menuNavigate(_ direction: MenuDirection) {}
    func menuSelect() { restartGame() }
    func menuBack() -> Bool { goToMenu(); return true }

    override func willMove(from view: SKView) {
        controls?.detach()
    }

    private func goToMenu() {
        guard !isTransitioning else { return }
        isTransitioning = true

        let menuScene = MenuScene(size: GameConfig.sceneSize)
        menuScene.scaleMode = .aspectFit
        view?.presentScene(menuScene, transition: SKTransition.crossFade(withDuration: 1.0))
    }

    private func isRestartKeyPress(_ press: UIPress) -> Bool {
        guard let input = press.key?.charactersIgnoringModifiers else { return false }
        return input == " " || input == "\r"
    }
}
