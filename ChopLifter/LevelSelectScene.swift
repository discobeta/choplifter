import SpriteKit

/// Mission board for the current pilot: completed levels with best scores, the next one
/// unlocked, the rest locked. Any unlocked level can be flown or replayed.
class LevelSelectScene: SKScene, MenuNavigable {

    private let columns = 5
    private var selectedLevel = 1
    private var isTransitioning = false
    private var controls: MenuControls?
    private var cards: [Int: SKNode] = [:]
    private var highlight: SKShapeNode!
    private var profile: PilotProfile!
    private var musicSelected = false
    private var musicHighlight: SKShapeNode!

    /// One campaign chapter (ten sorties) is shown at a time.
    private let pageSize = CampaignMission.chapterLength
    private var page: Int { CampaignMission.chapter(for: selectedLevel) }
    private var pageCount: Int { CampaignMission.chapter(for: GameConfig.totalLevels) + 1 }
    private var chapterLabel: SKLabelNode!

    private let cardSize = CGSize(width: 320, height: 190)
    private let cardGap: CGFloat = 26

    override func didMove(to view: SKView) {
        controls = MenuControls(scene: self)
        backgroundColor = UIColor(red: 0.02, green: 0.04, blue: 0.10, alpha: 1.0)

        guard let current = ProfileStore.shared.current else {
            // Nobody signed in: bounce to the roster.
            let scene = ProfileScene(size: GameConfig.sceneSize)
            scene.scaleMode = .aspectFit
            view.presentScene(scene)
            return
        }
        profile = current
        MusicManager.shared.synchronizeProgress()
        selectedLevel = profile.highestUnlockedLevel

        addChild(MenuStyle.backdrop(theme: LevelTheme.theme(for: selectedLevel), sceneSize: size, seed: 33))
        buildHeader()
        buildGrid()
        chapterLabel = CampaignStyle.text("", x: 96, y: 260, size: 24, color: MenuStyle.gold)
        chapterLabel.name = "chapterLabel"
        addChild(chapterLabel)
        updateHighlight()
        addChild(CampaignStyle.text("Open the camps. Lift the survivors. Bring them home.", x: 96, y: 210, size: 26, font: MenuStyle.bodyFont))
        let musicButton = CampaignStyle.button("MUSIC COLLECTION  ·  \(MusicManager.shared.availableTracks.count) / \(MusicManager.shared.tracks.count)", width: 620)
        musicButton.name = "musicCollectionButton"
        musicButton.position = CGPoint(x: 1480, y: 230); addChild(musicButton)
        musicHighlight = SKShapeNode(rectOf: CGSize(width: 640, height: 96), cornerRadius: 7)
        musicHighlight.fillColor = .clear; musicHighlight.strokeColor = .white; musicHighlight.lineWidth = 3
        musicHighlight.position = musicButton.position; musicHighlight.isHidden = true; addChild(musicHighlight)

        let footer = MenuStyle.label("SWIPE / STICK: CHOOSE   ·   LEFT / RIGHT PAST THE EDGE: CHAPTER   ·   DOWN: MUSIC   ·   CLICK / A: OPEN   ·   MENU / B: PILOTS",
                                     font: MenuStyle.monoFont, size: 24, color: MenuStyle.dim)
        footer.position = CGPoint(x: size.width / 2, y: 60)
        addChild(footer)
    }

    // MARK: - Header

    private func buildHeader() {
        let title = MenuStyle.label("OPERATION LANTERN", font: MenuStyle.titleFont, size: 84, color: MenuStyle.gold)
        title.position = CGPoint(x: size.width / 2, y: size.height - 100)
        addChild(title)

        // Pilot card top-left.
        let card = SKNode()
        card.position = CGPoint(x: 60, y: size.height - 205)
        addChild(card)
        let avatar = MenuStyle.label(profile.avatar, font: MenuStyle.bodyFont, size: 54, color: .white, align: .left)
        avatar.position = CGPoint(x: 0, y: 0)
        card.addChild(avatar)
        let name = MenuStyle.label(profile.name.uppercased(), font: MenuStyle.titleFont, size: 40, color: .white, align: .left)
        name.position = CGPoint(x: 80, y: 12)
        card.addChild(name)
        let rank = MenuStyle.label(profile.rank.title.uppercased(), font: MenuStyle.monoFont, size: 22, color: MenuStyle.gold, align: .left)
        rank.position = CGPoint(x: 80, y: -20)
        card.addChild(rank)

        // Rank progress top-right.
        let insignia = RankInsigniaNode(rank: profile.rank, size: 84)
        insignia.position = CGPoint(x: size.width - 100, y: size.height - 205)
        addChild(insignia)
        let progressText: String
        if let toNext = NavyRank.missionsToNextRank(forMissions: profile.missionsCompleted) {
            let next = NavyRank.all[profile.rankIndex + 1]
            progressText = "\(toNext) MISSION\(toNext == 1 ? "" : "S") TO \(next.title.uppercased())"
        } else {
            progressText = "HIGHEST RANK ACHIEVED"
        }
        let progress = MenuStyle.label(progressText, font: MenuStyle.monoFont, size: 22, color: MenuStyle.cream, align: .right)
        progress.position = CGPoint(x: size.width - 160, y: size.height - 195)
        addChild(progress)
        let missions = MenuStyle.label("\(profile.missionsCompleted) MISSIONS FLOWN", font: MenuStyle.monoFont, size: 20, color: MenuStyle.dim, align: .right)
        missions.position = CGPoint(x: size.width - 160, y: size.height - 222)
        addChild(missions)
    }

    // MARK: - Grid

    private func buildGrid() {
        let rows = Int(ceil(Double(pageSize) / Double(columns)))
        let gridWidth = CGFloat(columns) * cardSize.width + CGFloat(columns - 1) * cardGap
        let gridHeight = CGFloat(rows) * cardSize.height + CGFloat(rows - 1) * cardGap
        let originX = (size.width - gridWidth) / 2 + cardSize.width / 2
        let originY = size.height * 0.50 + gridHeight / 2 - cardSize.height / 2

        highlight = SKShapeNode(rectOf: CGSize(width: cardSize.width + 18, height: cardSize.height + 18), cornerRadius: 18)
        highlight.fillColor = .clear
        highlight.strokeColor = MenuStyle.gold
        highlight.lineWidth = 4
        highlight.zPosition = 2
        highlight.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.5, duration: 0.6),
            SKAction.fadeAlpha(to: 1.0, duration: 0.6)
        ])))
        addChild(highlight)

        for level in 1...GameConfig.totalLevels {
            let index = (level - 1) % pageSize
            let column = index % columns
            let row = index / columns
            let card = buildCard(level: level)
            card.position = CGPoint(
                x: originX + CGFloat(column) * (cardSize.width + cardGap),
                y: originY - CGFloat(row) * (cardSize.height + cardGap)
            )
            addChild(card)
            cards[level] = card
        }
        updateHighlight()
    }

    private func buildCard(level: Int) -> SKNode {
        let card = SKNode()
        let theme = LevelTheme.theme(for: level)
        let completed = profile.hasCompleted(level)
        let unlocked = profile.isUnlocked(level)

        let panel = SKShapeNode(rectOf: cardSize, cornerRadius: 14)
        panel.fillColor = UIColor(white: 0, alpha: 0.5)
        panel.strokeColor = completed ? MenuStyle.gold : (unlocked ? UIColor(white: 1, alpha: 0.5) : UIColor(white: 1, alpha: 0.15))
        panel.lineWidth = 2
        card.addChild(panel)

        // Sky swatch of the level's theme along the top of the card.
        let swatch = SKSpriteNode(texture: SKTexture(imageNamed: theme.artwork), size: CGSize(width: cardSize.width - 24, height: 54))
        swatch.color = theme.tint; swatch.colorBlendFactor = theme.tintAmount
        swatch.position = CGPoint(x: 0, y: cardSize.height / 2 - 40)
        swatch.alpha = unlocked ? 1.0 : 0.35
        card.addChild(swatch)
        if let encounter = BossEncounter.encounter(at: level) {
            let badge = SKSpriteNode(color: CampaignStyle.ink, size: CGSize(width: 138, height: 24))
            badge.position = CGPoint(x: 77, y: swatch.position.y + 15)
            let text = MenuStyle.label(unlocked ? "BOSS ENCOUNTER" : "BOSS LOCKED", font: MenuStyle.monoFont, size: 13, color: CampaignStyle.amber)
            text.verticalAlignmentMode = .center; badge.addChild(text); card.addChild(badge)
            badge.name = "bossMilestone\(encounter.level)"
        }
        let ground = SKSpriteNode(color: theme.ground, size: CGSize(width: cardSize.width - 24, height: 8))
        ground.position = CGPoint(x: 0, y: swatch.position.y - 27)
        ground.alpha = swatch.alpha
        card.addChild(ground)

        let number = MenuStyle.label(String(format: "SORTIE %02d", level), font: MenuStyle.titleFont, size: 38, color: unlocked ? .white : MenuStyle.dim)
        number.position = CGPoint(x: 0, y: -4)
        card.addChild(number)

        let name = MenuStyle.label(theme.name, font: MenuStyle.monoFont, size: 19, color: unlocked ? MenuStyle.cream : MenuStyle.dim)
        name.position = CGPoint(x: 0, y: -36)
        card.addChild(name)

        let status: SKLabelNode
        if completed, let best = profile.bestScore(for: level) {
            status = MenuStyle.label("✓ BEST \(best)", font: MenuStyle.monoFont, size: 20, color: MenuStyle.gold)
        } else if unlocked {
            let ready = BossEncounter.encounter(at: level).map { "BOSS: \($0.title)" } ?? "▶ READY"
            status = MenuStyle.label(ready, font: MenuStyle.monoFont, size: 20, color: UIColor(red: 0.55, green: 0.95, blue: 0.65, alpha: 1.0))
        } else {
            status = MenuStyle.label("LOCKED", font: MenuStyle.monoFont, size: 20, color: MenuStyle.dim)
        }
        status.position = CGPoint(x: 0, y: -68)
        card.addChild(status)

        if !unlocked { card.alpha = 0.55 }
        return card
    }

    private func updateHighlight() {
        selectedLevel = max(1, min(selectedLevel, GameConfig.totalLevels))
        if let card = cards[selectedLevel] {
            highlight.position = card.position
        }
        for (level, card) in cards { card.isHidden = CampaignMission.chapter(for: level) != page }
        let first = page * pageSize + 1
        let arrows = pageCount > 1 ? (page == 0 ? "     NEXT CHAPTER ▶" : "     ◀ PREVIOUS CHAPTER") : ""
        chapterLabel?.text = String(format: "CHAPTER %d  /  %@  /  SORTIES %02d–%02d", page + 1,
                                    CampaignMission.chapterTitle(page), first, first + pageSize - 1) + arrows
    }

    // MARK: - Navigation

    func menuNavigate(_ direction: MenuDirection) {
        if musicSelected {
            if direction == .up {
                musicSelected = false
                musicHighlight.isHidden = true; highlight.isHidden = false
            }
            return
        }
        let index = selectedLevel - 1
        let local = index % pageSize
        if direction == .down && local + columns >= pageSize {
            musicSelected = true
            musicHighlight.isHidden = false; highlight.isHidden = true
            return
        }
        var next = index
        switch direction {
        // Moving past the edge of the grid turns to the neighbouring chapter, keeping the row.
        case .left: next = local % columns > 0 ? index - 1 : index - pageSize + columns - 1
        case .right: next = local % columns < columns - 1 ? index + 1 : index + pageSize - columns + 1
        case .up: next = local >= columns ? index - columns : index
        case .down: next = index + columns
        }
        guard next >= 0, next < GameConfig.totalLevels else { return }
        selectedLevel = next + 1
        updateHighlight()
    }

    func menuSelect() {
        if musicSelected {
            guard !isTransitioning else { return }; isTransitioning = true
            let scene = MusicCollectionScene(size: size)
            scene.scaleMode = .aspectFit
            view?.presentScene(scene, transition: .crossFade(withDuration: 0.4))
            return
        }
        guard profile.isUnlocked(selectedLevel), !isTransitioning else {
            cards[selectedLevel]?.run(SKAction.sequence([
                SKAction.moveBy(x: 8, y: 0, duration: 0.04),
                SKAction.moveBy(x: -16, y: 0, duration: 0.04),
                SKAction.moveBy(x: 8, y: 0, duration: 0.04)
            ]))
            return
        }
        isTransitioning = true
        let scene = MissionBriefingScene(size: GameConfig.sceneSize, level: selectedLevel)
        scene.scaleMode = .aspectFit
        view?.presentScene(scene, transition: SKTransition.fade(with: .black, duration: 1.0))
    }

    func menuBack() -> Bool {
        guard !isTransitioning else { return true }
        isTransitioning = true
        let scene = ProfileScene(size: GameConfig.sceneSize)
        scene.scaleMode = .aspectFit
        view?.presentScene(scene, transition: SKTransition.push(with: .right, duration: 0.5))
        return true
    }

    override func willMove(from view: SKView) {
        controls?.detach()
    }
}
