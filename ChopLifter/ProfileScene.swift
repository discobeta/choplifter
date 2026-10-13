import SpriteKit

/// Pilot roster: pick who is flying, or create a new pilot with an avatar and a call sign.
class ProfileScene: SKScene, MenuNavigable {

    private enum Mode {
        case list
        case avatarPicker
        case badges
    }

    private var mode: Mode = .list
    private var selectedRow = 0
    private var avatarIndex = 0
    private var isTransitioning = false
    private var isEnteringCallSign = false
    private var controls: MenuControls?

    var menuNavigationActive: Bool { !isEnteringCallSign && !isTransitioning }

    private var listNode = SKNode()
    private var pickerNode = SKNode()
    private var badgesNode = SKNode()
    private var rowNodes: [SKNode] = []
    private var highlight: SKShapeNode!
    private var avatarLabel: SKLabelNode!
    private var footer: SKLabelNode!

    private let rowHeight: CGFloat = 96
    private let rowWidth: CGFloat = 1100

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        controls = MenuControls(scene: self)
        backgroundColor = UIColor(red: 0.02, green: 0.04, blue: 0.10, alpha: 1.0)
        addChild(MenuStyle.backdrop(theme: LevelTheme.all[4], sceneSize: size, seed: 21))

        let title = MenuStyle.label("SELECT PILOT", font: MenuStyle.titleFont, size: 84, color: MenuStyle.gold)
        title.position = CGPoint(x: size.width / 2, y: size.height - 110)
        addChild(title)

        addChild(listNode)
        addChild(pickerNode)
        addChild(badgesNode)
        badgesNode.isHidden = true
        buildList()
        buildPicker()

        footer = MenuStyle.label("", font: MenuStyle.monoFont, size: 24, color: MenuStyle.dim)
        footer.position = CGPoint(x: size.width / 2, y: 70)
        addChild(footer)

        // No pilots yet: go straight to creating one.
        if ProfileStore.shared.profiles.isEmpty {
            enterPicker()
        } else {
            let current = ProfileStore.shared.current
            selectedRow = ProfileStore.shared.profiles.firstIndex { $0.id == current?.id } ?? 0
            showList()
        }
    }

    // MARK: - List

    private func buildList() {
        listNode.removeAllChildren()
        rowNodes.removeAll()

        let profiles = ProfileStore.shared.profiles
        let rows = profiles.count + 1
        let top = size.height - 230
        let x = size.width / 2

        highlight = SKShapeNode(rectOf: CGSize(width: rowWidth + 24, height: rowHeight - 10), cornerRadius: 14)
        highlight.fillColor = UIColor(white: 1, alpha: 0.08)
        highlight.strokeColor = MenuStyle.gold
        highlight.lineWidth = 3
        highlight.zPosition = 1
        listNode.addChild(highlight)

        for index in 0..<rows {
            let row = SKNode()
            row.position = CGPoint(x: x, y: top - CGFloat(index) * rowHeight)
            let panel = SKShapeNode(rectOf: CGSize(width: rowWidth, height: rowHeight - 18), cornerRadius: 12)
            panel.fillColor = MenuStyle.panel
            panel.strokeColor = UIColor(white: 1, alpha: 0.12)
            panel.lineWidth = 1
            row.addChild(panel)

            if index < profiles.count {
                let profile = profiles[index]
                let avatar = MenuStyle.label(profile.avatar, font: MenuStyle.bodyFont, size: 46, color: .white)
                avatar.position = CGPoint(x: -rowWidth / 2 + 60, y: 0)
                row.addChild(avatar)

                let name = MenuStyle.label(profile.name.uppercased(), font: MenuStyle.titleFont, size: 40, color: .white, align: .left)
                name.position = CGPoint(x: -rowWidth / 2 + 120, y: 8)
                row.addChild(name)

                let rank = MenuStyle.label(profile.rank.title.uppercased(), font: MenuStyle.monoFont, size: 20, color: MenuStyle.gold, align: .left)
                rank.position = CGPoint(x: -rowWidth / 2 + 120, y: -22)
                row.addChild(rank)

                let insignia = RankInsigniaNode(rank: profile.rank, size: 52)
                insignia.position = CGPoint(x: rowWidth / 2 - 60, y: 0)
                row.addChild(insignia)

                let stats = MenuStyle.label(
                    "\(profile.completedLevels.count)/\(GameConfig.totalLevels) LEVELS  ·  \(profile.missionsCompleted) MISSIONS  ·  \(profile.totalRescued) RESCUED",
                    font: MenuStyle.monoFont, size: 20, color: MenuStyle.dim, align: .right
                )
                stats.position = CGPoint(x: rowWidth / 2 - 110, y: 10)
                row.addChild(stats)

                let badgeLine = MenuStyle.label(
                    "🏅 \(profile.badges.count)/\(BadgeCatalog.all.count) BADGES   ▶ VIEW",
                    font: MenuStyle.monoFont, size: 18, color: MenuStyle.gold, align: .right
                )
                badgeLine.position = CGPoint(x: rowWidth / 2 - 110, y: -16)
                row.addChild(badgeLine)
            } else {
                let plus = MenuStyle.label("+  NEW PILOT", font: MenuStyle.titleFont, size: 40, color: MenuStyle.cream)
                row.addChild(plus)
            }

            listNode.addChild(row)
            rowNodes.append(row)
        }
        updateHighlight()
    }

    private func updateHighlight() {
        guard !rowNodes.isEmpty else { return }
        selectedRow = max(0, min(selectedRow, rowNodes.count - 1))
        highlight.position = rowNodes[selectedRow].position
    }

    private func showList() {
        mode = .list
        listNode.isHidden = false
        pickerNode.isHidden = true
        badgesNode.isHidden = true
        footer.text = "SWIPE / STICK: CHOOSE   ·   CLICK / A: SELECT   ·   RIGHT: BADGES   ·   MENU / B: TITLE"
        updateHighlight()
    }

    // MARK: - Badges

    /// Every badge in the catalogue for one pilot: earned ones lit, the rest dimmed with the
    /// requirement shown so the player knows what to go for.
    private func showBadges(for profile: PilotProfile) {
        mode = .badges
        listNode.isHidden = true
        pickerNode.isHidden = true
        badgesNode.isHidden = false
        badgesNode.removeAllChildren()
        footer.text = "MENU / B: BACK"

        let heading = MenuStyle.label("\(profile.avatar)  \(profile.name.uppercased())  ·  \(profile.badges.count) OF \(BadgeCatalog.all.count) BADGES",
                                      font: MenuStyle.bodyFont, size: 34, color: MenuStyle.cream)
        heading.position = CGPoint(x: size.width / 2, y: size.height - 200)
        badgesNode.addChild(heading)

        let columns = 5
        let cellSize = CGSize(width: 330, height: 200)
        let gap: CGFloat = 18
        let gridWidth = CGFloat(columns) * cellSize.width + CGFloat(columns - 1) * gap
        let originX = (size.width - gridWidth) / 2 + cellSize.width / 2
        let originY = size.height - 300 - cellSize.height / 2

        for (index, badge) in BadgeCatalog.all.enumerated() {
            let earned = profile.badges[badge.id] != nil
            let cell = SKNode()
            cell.position = CGPoint(
                x: originX + CGFloat(index % columns) * (cellSize.width + gap),
                y: originY - CGFloat(index / columns) * (cellSize.height + gap)
            )
            badgesNode.addChild(cell)

            let panel = SKShapeNode(rectOf: cellSize, cornerRadius: 14)
            panel.fillColor = UIColor(white: 0, alpha: earned ? 0.55 : 0.35)
            panel.strokeColor = earned ? MenuStyle.gold : UIColor(white: 1, alpha: 0.15)
            panel.lineWidth = 2
            cell.addChild(panel)

            let icon = MenuStyle.label(earned ? badge.icon : "🔒", font: MenuStyle.bodyFont, size: 48, color: .white)
            icon.position = CGPoint(x: 0, y: 46)
            icon.alpha = earned ? 1 : 0.5
            cell.addChild(icon)

            let title = MenuStyle.label(badge.title.uppercased(), font: MenuStyle.titleFont, size: 28, color: earned ? .white : MenuStyle.dim)
            title.position = CGPoint(x: 0, y: -4)
            cell.addChild(title)

            let detail = MenuStyle.label(badge.detail.uppercased(), font: MenuStyle.monoFont, size: 13, color: earned ? MenuStyle.cream : MenuStyle.dim)
            detail.position = CGPoint(x: 0, y: -34)
            cell.addChild(detail)

            if earned, let date = profile.badges[badge.id] {
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                let when = MenuStyle.label(formatter.string(from: date).uppercased(), font: MenuStyle.monoFont, size: 14, color: MenuStyle.gold)
                when.position = CGPoint(x: 0, y: -66)
                cell.addChild(when)
            }
        }
    }

    // MARK: - Avatar picker

    private func buildPicker() {
        pickerNode.removeAllChildren()
        let centre = CGPoint(x: size.width / 2, y: size.height * 0.52)

        let heading = MenuStyle.label("CHOOSE YOUR AVATAR", font: MenuStyle.bodyFont, size: 40, color: MenuStyle.cream)
        heading.position = CGPoint(x: centre.x, y: centre.y + 190)
        pickerNode.addChild(heading)

        let ring = SKShapeNode(circleOfRadius: 120)
        ring.fillColor = MenuStyle.panel
        ring.strokeColor = MenuStyle.gold
        ring.lineWidth = 4
        ring.position = centre
        pickerNode.addChild(ring)

        avatarLabel = MenuStyle.label("", font: MenuStyle.bodyFont, size: 130, color: .white)
        avatarLabel.position = CGPoint(x: centre.x, y: centre.y - 6)
        pickerNode.addChild(avatarLabel)

        for (arrow, dx) in [("◀", -230.0), ("▶", 230.0)] {
            let label = MenuStyle.label(arrow, font: MenuStyle.bodyFont, size: 60, color: MenuStyle.gold)
            label.position = CGPoint(x: centre.x + CGFloat(dx), y: centre.y)
            label.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.moveBy(x: dx > 0 ? 8 : -8, y: 0, duration: 0.5),
                SKAction.moveBy(x: dx > 0 ? -8 : 8, y: 0, duration: 0.5)
            ])))
            pickerNode.addChild(label)
        }

        let hint = MenuStyle.label("CLICK TO CONFIRM, THEN ENTER YOUR CALL SIGN", font: MenuStyle.monoFont, size: 24, color: MenuStyle.dim)
        hint.position = CGPoint(x: centre.x, y: centre.y - 190)
        pickerNode.addChild(hint)
    }

    private func enterPicker() {
        mode = .avatarPicker
        listNode.isHidden = true
        pickerNode.isHidden = false
        avatarIndex = Int.random(in: 0..<ProfileStore.avatars.count)
        avatarLabel.text = ProfileStore.avatars[avatarIndex]
        footer.text = ProfileStore.shared.profiles.isEmpty
            ? "SWIPE / STICK: CHANGE   ·   CLICK / A: CONFIRM"
            : "SWIPE / STICK: CHANGE   ·   CLICK / A: CONFIRM   ·   MENU / B: BACK"
    }

    private func stepAvatar(_ delta: Int) {
        let count = ProfileStore.avatars.count
        avatarIndex = (avatarIndex + delta + count) % count
        avatarLabel.text = ProfileStore.avatars[avatarIndex]
        avatarLabel.setScale(0.7)
        avatarLabel.run(SKAction.scale(to: 1.0, duration: 0.18))
    }

    private func confirmAvatar() {
        guard !isEnteringCallSign,
              let controller = view?.window?.rootViewController as? GameViewController,
              controller.acceptsGameInput else { return }
        isEnteringCallSign = true
        let avatar = ProfileStore.avatars[avatarIndex]
        controller.promptForPilotName { [weak self] name in
            guard let self else { return }
            self.isEnteringCallSign = false
            guard let name else {
                // Cancelled: back to the roster, or stay here if there is nobody to pick.
                if ProfileStore.shared.profiles.isEmpty { self.enterPicker() } else { self.showList() }
                return
            }
            ProfileStore.shared.createProfile(name: name, avatar: avatar)
            self.goToLevelSelect()
        }
    }

    // MARK: - Navigation

    private func goToLevelSelect() {
        guard !isTransitioning else { return }
        isTransitioning = true
        let scene = LevelSelectScene(size: GameConfig.sceneSize)
        scene.scaleMode = .aspectFit
        view?.presentScene(scene, transition: SKTransition.push(with: .left, duration: 0.5))
    }

    private func goToTitle() {
        guard !isTransitioning else { return }
        isTransitioning = true
        let scene = MenuScene(size: GameConfig.sceneSize)
        scene.scaleMode = .aspectFit
        view?.presentScene(scene, transition: SKTransition.push(with: .right, duration: 0.5))
    }

    func menuNavigate(_ direction: MenuDirection) {
        guard menuNavigationActive else { return }
        switch mode {
        case .list:
            switch direction {
            case .up: selectedRow -= 1
            case .down: selectedRow += 1
            case .right:
                let profiles = ProfileStore.shared.profiles
                if selectedRow < profiles.count { showBadges(for: profiles[selectedRow]) }
                return
            default: return
            }
            updateHighlight()
        case .avatarPicker:
            switch direction {
            case .left: stepAvatar(-1)
            case .right: stepAvatar(1)
            default: return
            }
        case .badges:
            return
        }
    }

    func menuSelect() {
        guard menuNavigationActive else { return }
        switch mode {
        case .list:
            let profiles = ProfileStore.shared.profiles
            if selectedRow < profiles.count {
                ProfileStore.shared.select(profiles[selectedRow])
                goToLevelSelect()
            } else {
                enterPicker()
            }
        case .avatarPicker:
            confirmAvatar()
        case .badges:
            showList()
        }
    }

    func menuBack() -> Bool {
        guard menuNavigationActive else { return true }
        switch mode {
        case .list:
            goToTitle()
        case .avatarPicker:
            if ProfileStore.shared.profiles.isEmpty { goToTitle() } else { showList() }
        case .badges:
            showList()
        }
        return true
    }

    override func willMove(from view: SKView) {
        controls?.detach()
    }
}
