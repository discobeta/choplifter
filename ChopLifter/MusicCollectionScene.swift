import SpriteKit

/// A pilot's earned records, with unrevealed slots for the remaining missions.
final class MusicCollectionScene: SKScene, MenuNavigable {
    private var controls: MenuControls?
    private var transitioning = false
    private(set) var selectedIndex = 0
    private let columns = 5
    /// One chapter's records per page.
    private let pageSize = CampaignMission.chapterLength
    private var page: Int { selectedIndex / pageSize }
    private let pageLabel = CampaignStyle.text("", x: 1500, y: 936, size: 21, color: MenuStyle.dim)
    private let cardSize = CGSize(width: 190, height: 270)
    private var cards: [SKNode] = []
    private var highlight: SKShapeNode!
    private let detail = SKNode()
    private let playback = SKNode()
    private let music = MusicManager.shared

    override func didMove(to view: SKView) {
        music.synchronizeProgress()
        selectedIndex = music.currentIndex
        controls = MenuControls(scene: self)
        backgroundColor = CampaignStyle.ink
        let art = CampaignStyle.art("campaign_jungle", size: size)
        art.alpha = 0.18; art.zPosition = -20; addChild(art)
        let shade = SKSpriteNode(color: CampaignStyle.ink.withAlphaComponent(0.7), size: size)
        shade.position = CGPoint(x: size.width / 2, y: size.height / 2); shade.zPosition = -10; addChild(shade)
        addChild(CampaignStyle.text("PILOT COLLECTION / FIELD RADIO", x: 80, y: 1000, size: 21, color: CampaignStyle.amber))
        addChild(CampaignStyle.text("YOUR SOUNDTRACK", x: 76, y: 924, size: 72, font: MenuStyle.titleFont))
        let pilot = ProfileStore.shared.current?.name.uppercased() ?? "LANTERN"
        addChild(CampaignStyle.text("\(pilot)  ·  \(music.availableTracks.count) / \(music.tracks.count) RECORDS", x: 740, y: 936, size: 25, color: CampaignStyle.amber))
        addChild(CampaignStyle.text("Every new level adds a song to your loop.", x: 740, y: 890, size: 23, font: MenuStyle.bodyFont))

        pageLabel.name = "pageLabel"
        addChild(detail); addChild(playback); addChild(pageLabel)
        for (index, track) in music.tracks.enumerated() {
            let card = SKNode()
            card.name = "musicTrack\(index)"
            let slot = index % pageSize
            card.position = CGPoint(x: 835 + CGFloat(slot % columns) * 214,
                                    y: 702 - CGFloat(slot / columns) * 308)
            let panel = SKShapeNode(rectOf: cardSize, cornerRadius: 6)
            panel.fillColor = UIColor(white: 0, alpha: 0.45)
            panel.strokeColor = CampaignStyle.paper.withAlphaComponent(0.15)
            card.addChild(panel)
            let available = track.unlockLevel <= music.unlockedLevel
            let cover = makeCover(track, available: available, side: 160)
            cover.position.y = 30; card.addChild(cover)
            let caption = CampaignStyle.text(available ? track.title : "UNREVEALED", x: -82, y: -57,
                                             size: 19, color: available ? CampaignStyle.paper : MenuStyle.dim,
                                             width: 164, font: MenuStyle.bodyFont)
            caption.name = "trackTitle"; card.addChild(caption)
            let level = MenuStyle.label(String(format: available ? "LEVEL %02d · UNLOCKED" : "REACH LEVEL %02d", track.unlockLevel),
                                        font: MenuStyle.monoFont, size: 14,
                                        color: available ? CampaignStyle.amber : MenuStyle.dim)
            level.position.y = -118; card.addChild(level)
            addChild(card); cards.append(card)
        }
        highlight = SKShapeNode(rectOf: CGSize(width: cardSize.width + 12, height: cardSize.height + 12), cornerRadius: 8)
        highlight.strokeColor = CampaignStyle.amber; highlight.lineWidth = 3; highlight.fillColor = .clear
        addChild(highlight)
        addChild(CampaignStyle.text("SWIPE / STICK: BROWSE   ·   SELECT / A: PLAY   ·   MENU / B: MISSION BOARD", x: 160, y: 52, size: 23))
        music.onTrackChanged = { [weak self] _ in self?.updatePlayback() }
        music.onPauseChanged = { [weak self] _ in self?.updatePlayback() }
        updateSelection()
        updatePlayback()
    }

    private func makeCover(_ track: MusicTrack, available: Bool, side: CGFloat) -> SKNode {
        let cover = SKNode()
        if available {
            let image = SKSpriteNode(imageNamed: track.artwork)
            image.size = CGSize(width: side, height: side)
            cover.addChild(image)
        } else {
            let sleeve = SKShapeNode(rectOf: CGSize(width: side, height: side), cornerRadius: 3)
            sleeve.fillColor = CampaignStyle.olive.withAlphaComponent(0.3)
            sleeve.strokeColor = CampaignStyle.paper.withAlphaComponent(0.08)
            cover.addChild(sleeve)
            for fraction: CGFloat in [0.39, 0.34, 0.29, 0.13] {
                let groove = SKShapeNode(circleOfRadius: side * fraction)
                groove.strokeColor = CampaignStyle.paper.withAlphaComponent(0.12)
                groove.lineWidth = 1; cover.addChild(groove)
            }
            let mystery = MenuStyle.label("?", font: MenuStyle.titleFont, size: side * 0.16, color: MenuStyle.dim)
            mystery.verticalAlignmentMode = .center; cover.addChild(mystery)
        }
        return cover
    }

    private func updateSelection() {
        let track = music.tracks[selectedIndex]
        let available = track.unlockLevel <= music.unlockedLevel
        highlight.position = cards[selectedIndex].position
        for (index, card) in cards.enumerated() { card.isHidden = index / pageSize != page }
        let pages = (cards.count + pageSize - 1) / pageSize
        pageLabel.text = pages > 1 ? "\(page == 0 ? "" : "◀ ")\(CampaignMission.chapterTitle(page))  ·  \(page + 1) / \(pages)\(page == pages - 1 ? "" : " ▶")" : ""
        detail.removeAllChildren()
        let cover = makeCover(track, available: available, side: 400)
        cover.position = CGPoint(x: 350, y: 641); detail.addChild(cover)
        detail.addChild(CampaignStyle.text(available ? track.title : "A RECORD AWAITS", x: 80, y: 406,
                                           size: 39, width: 560, font: MenuStyle.titleFont))
        detail.addChild(CampaignStyle.text(available ? track.artist : "Reach level \(track.unlockLevel) to reveal this song.",
                                           x: 80, y: 295, size: 23, width: 560, font: MenuStyle.bodyFont))
        detail.addChild(CampaignStyle.text(available ? track.album : "Keep flying. Grow your collection.",
                                           x: 80, y: 247, size: 21, color: MenuStyle.dim, width: 560))
        let edition = available ? (track.version.isEmpty ? "LEVEL \(track.unlockLevel) RECORD" : track.version.uppercased()) : "LOCKED / LEVEL \(track.unlockLevel)"
        detail.addChild(CampaignStyle.text(edition, x: 80, y: 205, size: 17, color: CampaignStyle.amber, width: 560))
    }

    private func updatePlayback() {
        playback.removeAllChildren()
        let bar = SKShapeNode(rectOf: CGSize(width: 1100, height: 70), cornerRadius: 4)
        bar.position = CGPoint(x: 1263, y: 146)
        bar.fillColor = CampaignStyle.olive.withAlphaComponent(0.65); bar.strokeColor = .clear
        playback.addChild(bar)
        let state = music.playbackError ?? (music.isPausedByUser ? "PAUSED" : "NOW PLAYING")
        let label = CampaignStyle.text("\(state)  /  \(music.currentTrack.title)", x: 735, y: 145, size: 21)
        label.name = "nowPlaying"; playback.addChild(label)
        for (index, card) in cards.enumerated() {
            card.childNode(withName: "playingIndicator")?.removeFromParent()
            guard index == music.currentIndex else { continue }
            let badge = SKSpriteNode(color: CampaignStyle.amber, size: CGSize(width: 60, height: 25))
            badge.name = "playingIndicator"; badge.position = CGPoint(x: 50, y: 96)
            let title = MenuStyle.label(music.isPausedByUser ? "PAUSE" : "PLAY", font: MenuStyle.monoFont, size: 13, color: CampaignStyle.ink)
            title.verticalAlignmentMode = .center; badge.addChild(title); card.addChild(badge)
        }
    }

    func menuNavigate(_ direction: MenuDirection) {
        guard !transitioning else { return }
        var next = selectedIndex
        let local = selectedIndex % pageSize
        switch direction {
        // Moving past the edge turns to the neighbouring chapter's page, keeping the row.
        case .left: next = local % columns > 0 ? next - 1 : next - pageSize + columns - 1
        case .right: next = local % columns < columns - 1 ? next + 1 : next + pageSize - columns + 1
        case .up: if local >= columns { next -= columns }
        case .down: if local + columns < pageSize { next += columns }
        }
        guard music.tracks.indices.contains(next) else { return }
        selectedIndex = next
        updateSelection()
    }

    func menuSelect() {
        guard !transitioning else { return }
        if !music.selectTrack(at: selectedIndex) {
            highlight.run(.sequence([.fadeAlpha(to: 0.25, duration: 0.1), .fadeIn(withDuration: 0.15)]))
        }
    }

    func menuBack() -> Bool {
        guard !transitioning else { return true }; transitioning = true
        let scene: SKScene = ProfileStore.shared.current == nil ? MenuScene(size: size) : LevelSelectScene(size: size)
        scene.scaleMode = .aspectFit
        view?.presentScene(scene, transition: .crossFade(withDuration: 0.4))
        return true
    }

    override func willMove(from view: SKView) {
        controls?.detach()
        music.onTrackChanged = nil
        music.onPauseChanged = nil
    }
}
