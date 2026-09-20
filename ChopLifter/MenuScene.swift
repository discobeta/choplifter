import SpriteKit

class MenuScene: SKScene, MenuNavigable {

    private var isTransitioning = false
    private var controls: MenuControls?

    // Backdrop pans slowly across the world so the parallax layers drift.
    private var background: BackgroundNode!
    private var panX: CGFloat = GameConfig.sceneSize.width / 2
    private var panDirection: CGFloat = 1
    private var lastUpdateTime: TimeInterval = 0

    private var chopper: SKSpriteNode!
    private var chopperShadow: SKShapeNode!
    private let nowPlayingLabel = SKLabelNode(fontNamed: "Courier-Bold")

    private let theme = LevelTheme.all[1]   // Burning Dusk
    private let gold = UIColor(red: 1.0, green: 0.80, blue: 0.30, alpha: 1.0)
    private let groundTop = GameConfig.groundLevel

    private let chopperTexture: SKTexture = {
        let texture = SKTexture(imageNamed: "chopper")
        texture.filteringMode = .nearest
        return texture
    }()

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        backgroundColor = theme.skyTop
        physicsWorld.gravity = .zero
        controls = MenuControls(scene: self)

        setupBackdrop()
        setupGround()
        setupTableau()
        setupTitle()
        setupSubtitle()
        setupChopper()
        setupPressToStart()
        setupControlsPanel()
        setupNowPlaying()
        setupPilotBadge()
    }

    // MARK: - Pilot badge

    /// Who is signed in, with their rank, so the title screen greets the returning pilot.
    private func setupPilotBadge() {
        guard let profile = ProfileStore.shared.current else { return }
        let badge = SKNode()
        badge.position = CGPoint(x: 40, y: size.height - 40)
        badge.zPosition = 10
        addChild(badge)

        let avatar = MenuStyle.label(profile.avatar, font: MenuStyle.bodyFont, size: 30, color: .white, align: .left)
        badge.addChild(avatar)
        let text = MenuStyle.label("\(profile.name.uppercased())  ·  \(profile.rank.title.uppercased())",
                                   font: MenuStyle.monoFont, size: 22, color: MenuStyle.cream, align: .left)
        text.position = CGPoint(x: 44, y: 0)
        badge.addChild(text)
    }

    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 { lastUpdateTime = currentTime }
        let deltaTime = min(currentTime - lastUpdateTime, 1.0 / 30.0)
        lastUpdateTime = currentTime

        // Gentle back-and-forth pan of the parallax layers.
        let minX = size.width / 2
        let maxX = GameConfig.worldWidth - size.width / 2
        panX += panDirection * 14 * CGFloat(deltaTime)
        if panX >= maxX { panX = maxX; panDirection = -1 }
        if panX <= minX { panX = minX; panDirection = 1 }
        background.update(cameraX: panX)

        // Ground shadow tracks the helicopter, shrinking as it climbs.
        if let chopper = chopper, let shadow = chopperShadow {
            shadow.position.x = chopper.position.x
            let altitude = max(0, chopper.position.y - groundTop)
            let scale = max(0.35, 1.0 - altitude / 900)
            shadow.xScale = scale
            shadow.yScale = scale * 0.8
            shadow.alpha = 0.18 + 0.12 * scale
        }
    }

    // MARK: - Backdrop

    private func setupBackdrop() {
        background = BackgroundNode(
            theme: theme,
            sceneSize: size,
            worldWidth: GameConfig.worldWidth,
            seed: 7
        )
        background.position = CGPoint(x: size.width / 2, y: size.height / 2)
        background.zPosition = -200
        addChild(background)

        // Darken the top of the sky so the title reads cleanly.
        let shade = SKSpriteNode(
            texture: BackgroundNode.gradientTexture(
                colors: [UIColor(white: 0, alpha: 0.0), UIColor(white: 0, alpha: 0.5)],
                locations: [0.0, 1.0],
                height: 64
            ),
            size: CGSize(width: size.width, height: size.height * 0.5)
        )
        shade.anchorPoint = CGPoint(x: 0.5, y: 1)
        shade.position = CGPoint(x: size.width / 2, y: size.height)
        shade.zPosition = -40
        addChild(shade)
    }

    // MARK: - Ground

    private func setupGround() {
        let ground = SKSpriteNode(color: theme.ground, size: CGSize(width: size.width, height: groundTop))
        ground.anchorPoint = CGPoint(x: 0, y: 0)
        ground.position = .zero
        ground.zPosition = 0
        addChild(ground)

        let dirt = SKSpriteNode(color: theme.dirt, size: CGSize(width: size.width, height: 6))
        dirt.anchorPoint = CGPoint(x: 0, y: 0)
        dirt.position = CGPoint(x: 0, y: groundTop)
        dirt.zPosition = 0.5
        addChild(dirt)

        for i in 0..<8 {
            let strip = SKSpriteNode(
                color: theme.groundDetail,
                size: CGSize(width: CGFloat.random(in: 120...320), height: CGFloat.random(in: 3...7))
            )
            strip.position = CGPoint(
                x: CGFloat(i) * 250 + CGFloat.random(in: 0...120),
                y: CGFloat.random(in: 18...groundTop - 12)
            )
            strip.zPosition = 0.1
            addChild(strip)
        }
    }

    // MARK: - Ground Tableau

    /// The real game props, dressed as a diorama: base on the left, enemy ground on the right.
    private func setupTableau() {
        let base = Base()
        base.position.x = size.width * 0.20
        stripPhysics(base)
        addChild(base)

        let tank = Tank(at: size.width * 0.52)
        stripPhysics(tank)
        tank.zPosition = 2
        addChild(tank)

        for x in [size.width * 0.72, size.width * 0.88] {
            let barracks = Barracks(positionX: x)
            stripPhysics(barracks)
            addChild(barracks)
        }

        // A handful of waiting hostages outside the barracks.
        for i in 0..<4 {
            let hostage = Hostage()
            hostage.isHidden = false
            hostage.position = CGPoint(x: size.width * 0.72 + 70 + CGFloat(i) * 22, y: groundTop + 12)
            hostage.zPosition = 2
            addChild(hostage)

            let bob = SKAction.sequence([
                SKAction.moveBy(x: 0, y: 3, duration: 0.35),
                SKAction.moveBy(x: 0, y: -3, duration: 0.35)
            ])
            hostage.run(SKAction.sequence([
                SKAction.wait(forDuration: Double(i) * 0.2),
                SKAction.repeatForever(bob)
            ]))
        }
    }

    private func stripPhysics(_ node: SKNode) {
        node.physicsBody = nil
        for child in node.children { stripPhysics(child) }
    }

    // MARK: - Title

    private func setupTitle() {
        let titleY = size.height * 0.72
        let fontName = "Futura-CondensedExtraBold"
        let fontSize: CGFloat = 176

        func makeLabel(color: UIColor, offset: CGPoint, z: CGFloat) -> SKLabelNode {
            let label = SKLabelNode(fontNamed: fontName)
            label.text = "CHOPLIFTER"
            label.fontSize = fontSize
            label.fontColor = color
            label.verticalAlignmentMode = .center
            label.position = CGPoint(x: size.width / 2 + offset.x, y: titleY + offset.y)
            label.zPosition = z
            label.alpha = 0
            addChild(label)
            return label
        }

        let glow = makeLabel(color: UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 0.45), offset: .zero, z: 8)
        glow.setScale(1.05)
        glow.blendMode = .add

        let shadow = makeLabel(color: UIColor(red: 0.22, green: 0.06, blue: 0.02, alpha: 0.9), offset: CGPoint(x: 6, y: -10), z: 9)
        let title = makeLabel(color: gold, offset: .zero, z: 10)

        // Entrance: drop in with a slight overshoot.
        title.setScale(1.35)
        shadow.setScale(1.35)
        let entrance = SKAction.group([
            SKAction.fadeIn(withDuration: 0.6),
            SKAction.sequence([
                SKAction.scale(to: 0.96, duration: 0.55),
                SKAction.scale(to: 1.0, duration: 0.15)
            ])
        ])
        entrance.timingMode = .easeOut
        title.run(entrance)
        shadow.run(entrance)

        glow.run(SKAction.sequence([
            SKAction.wait(forDuration: 0.5),
            SKAction.fadeAlpha(to: 0.6, duration: 0.8),
            SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.25, duration: 2.2),
                SKAction.fadeAlpha(to: 0.6, duration: 2.2)
            ]))
        ]))
    }

    // MARK: - Subtitle

    private func setupSubtitle() {
        let subtitleY = size.height * 0.615
        let cream = UIColor(red: 1.0, green: 0.94, blue: 0.82, alpha: 1.0)

        let subtitle = SKLabelNode()
        subtitle.attributedText = NSAttributedString(
            string: "HOSTAGE RESCUE",
            attributes: [
                .font: UIFont(name: "Futura-Medium", size: 40) ?? UIFont.systemFont(ofSize: 40, weight: .medium),
                .foregroundColor: cream,
                .kern: 14
            ]
        )
        subtitle.verticalAlignmentMode = .center
        subtitle.position = CGPoint(x: size.width / 2 + 7, y: subtitleY)
        subtitle.zPosition = 10
        subtitle.alpha = 0
        addChild(subtitle)

        // Flanking rules
        for side: CGFloat in [-1, 1] {
            let rule = SKSpriteNode(color: cream.withAlphaComponent(0.7), size: CGSize(width: 220, height: 2))
            rule.position = CGPoint(x: size.width / 2 + side * 380, y: subtitleY)
            rule.zPosition = 10
            rule.alpha = 0
            addChild(rule)
            rule.run(SKAction.sequence([
                SKAction.wait(forDuration: 0.9),
                SKAction.fadeAlpha(to: 0.7, duration: 0.8)
            ]))
        }

        subtitle.run(SKAction.sequence([
            SKAction.wait(forDuration: 0.7),
            SKAction.fadeIn(withDuration: 0.8)
        ]))
    }

    // MARK: - Animated Chopper

    private func setupChopper() {
        let flightY = size.height * 0.47

        chopperShadow = SKShapeNode(ellipseOf: CGSize(width: 220, height: 26))
        chopperShadow.fillColor = UIColor(white: 0, alpha: 1)
        chopperShadow.strokeColor = .clear
        chopperShadow.alpha = 0.25
        chopperShadow.position = CGPoint(x: -200, y: groundTop + 4)
        chopperShadow.zPosition = 1
        addChild(chopperShadow)

        chopper = SKSpriteNode(texture: chopperTexture, size: CGSize(width: 330, height: 130))
        chopper.zPosition = 12
        chopper.position = CGPoint(x: -250, y: flightY)
        addChild(chopper)

        let rotor = RotorNode(scale: 330.0 / 180.0)
        rotor.revolutionsPerSecond = GameConfig.rotorSpeedFlying
        chopper.addChild(rotor)

        let tilt: CGFloat = 0.13
        let crossTime = 9.0

        func bobSequence(count: Int) -> SKAction {
            var steps: [SKAction] = []
            for i in 0..<count {
                let amplitude = CGFloat(i % 2 == 0 ? 22 : 14)
                steps.append(SKAction.moveBy(x: 0, y: amplitude, duration: crossTime / Double(count * 2)))
                steps.append(SKAction.moveBy(x: 0, y: -amplitude, duration: crossTime / Double(count * 2)))
            }
            return SKAction.sequence(steps)
        }

        let flyRight = SKAction.group([
            SKAction.moveTo(x: size.width + 250, duration: crossTime),
            bobSequence(count: 3)
        ])
        let flyLeft = SKAction.group([
            SKAction.moveTo(x: -250, duration: crossTime),
            bobSequence(count: 3)
        ])

        let faceRight = SKAction.run { [weak self] in
            self?.chopper.xScale = 1
            rotor.facingLeft = false
        }
        let faceLeft = SKAction.run { [weak self] in
            self?.chopper.xScale = -1
            rotor.facingLeft = true
        }
        let noseDownRight = SKAction.rotate(toAngle: -tilt, duration: 0.6)
        let noseDownLeft = SKAction.rotate(toAngle: tilt, duration: 0.6)
        let level = SKAction.rotate(toAngle: 0, duration: 0.5)

        chopper.run(SKAction.repeatForever(SKAction.sequence([
            faceRight,
            SKAction.group([flyRight, SKAction.sequence([noseDownRight, SKAction.wait(forDuration: crossTime - 1.2), level])]),
            SKAction.wait(forDuration: 0.4),
            faceLeft,
            SKAction.group([flyLeft, SKAction.sequence([noseDownLeft, SKAction.wait(forDuration: crossTime - 1.2), level])]),
            SKAction.wait(forDuration: 0.4)
        ])))
    }

    // MARK: - Press To Start

    private func setupPressToStart() {
        let container = SKNode()
        container.position = CGPoint(x: size.width / 2, y: size.height * 0.355)
        container.zPosition = 10
        container.alpha = 0
        addChild(container)

        let pill = SKShapeNode(rectOf: CGSize(width: 540, height: 86), cornerRadius: 43)
        pill.fillColor = UIColor(white: 0, alpha: 0.45)
        pill.strokeColor = gold
        pill.lineWidth = 3
        container.addChild(pill)

        let label = SKLabelNode(fontNamed: "Futura-Bold")
        label.text = "PRESS TO START"
        label.fontSize = 40
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: 2)
        container.addChild(label)

        let appear = SKAction.sequence([
            SKAction.wait(forDuration: 1.6),
            SKAction.fadeIn(withDuration: 0.6)
        ])
        let pulse = SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.55, duration: 0.9),
            SKAction.fadeAlpha(to: 1.0, duration: 0.9)
        ]))
        container.run(SKAction.sequence([appear, pulse]))
    }

    // MARK: - Controls Panel

    private func setupControlsPanel() {
        let panel = SKNode()
        panel.position = CGPoint(x: size.width / 2, y: size.height * 0.235)
        panel.zPosition = 10
        panel.alpha = 0
        addChild(panel)

        let backing = SKShapeNode(rectOf: CGSize(width: 1560, height: 126), cornerRadius: 14)
        backing.fillColor = UIColor(white: 0, alpha: 0.38)
        backing.strokeColor = UIColor(white: 1, alpha: 0.12)
        backing.lineWidth = 1
        panel.addChild(backing)

        let rows: [(String, String)] = [
            ("CONTROLLER", "Stick Move  ·  A Fire  ·  B Boost  ·  LB / RB Aim  ·  X Next Track"),
            ("REMOTE", "Swipe Move  ·  Click Fire  ·  Play Next Track  ·  Double-swipe Boost  ·  Double-tap Bomb"),
            ("KEYBOARD", "WASD / Arrows Move  ·  Space Fire  ·  B / Shift Boost  ·  Q / E Aim  ·  N Next Track")
        ]

        for (index, row) in rows.enumerated() {
            let y = 36 - CGFloat(index) * 36

            let device = SKLabelNode(fontNamed: "Futura-Bold")
            device.text = row.0
            device.fontSize = 21
            device.fontColor = gold
            device.horizontalAlignmentMode = .right
            device.verticalAlignmentMode = .center
            device.position = CGPoint(x: -470, y: y)
            panel.addChild(device)

            let detail = SKLabelNode(fontNamed: "Courier-Bold")
            detail.text = row.1
            detail.fontSize = 21
            detail.fontColor = UIColor(white: 0.88, alpha: 1.0)
            detail.horizontalAlignmentMode = .left
            detail.verticalAlignmentMode = .center
            detail.position = CGPoint(x: -440, y: y)
            panel.addChild(detail)
        }

        panel.run(SKAction.sequence([
            SKAction.wait(forDuration: 2.4),
            SKAction.fadeAlpha(to: 0.95, duration: 1.0)
        ]))
    }

    // MARK: - Now Playing

    private func setupNowPlaying() {
        nowPlayingLabel.fontSize = 22
        nowPlayingLabel.fontColor = UIColor(red: 1.0, green: 0.94, blue: 0.82, alpha: 0.85)
        nowPlayingLabel.horizontalAlignmentMode = .right
        nowPlayingLabel.verticalAlignmentMode = .center
        nowPlayingLabel.position = CGPoint(x: size.width - 40, y: size.height - 40)
        nowPlayingLabel.zPosition = 10
        addChild(nowPlayingLabel)

        updateNowPlaying(MusicManager.shared.currentTrack)
        MusicManager.shared.onTrackChanged = { [weak self] track in
            self?.updateNowPlaying(track)
        }
        MusicManager.shared.onPauseChanged = { [weak self] paused in
            guard let self else { return }
            if paused {
                self.setNowPlayingText("♪ MUSIC PAUSED   (hold PLAY / X, or M: resume)")
            } else {
                self.updateNowPlaying(MusicManager.shared.currentTrack)
            }
        }
    }

    private func updateNowPlaying(_ track: MusicTrack) {
        setNowPlayingText("♪ \(track.title.uppercased())   (PLAY / N / X: next  ·  hold / M: pause)")
    }

    private func setNowPlayingText(_ text: String) {
        nowPlayingLabel.text = text
        nowPlayingLabel.removeAllActions()
        nowPlayingLabel.alpha = 0
        nowPlayingLabel.run(SKAction.fadeAlpha(to: 1, duration: 0.5))
    }

    // MARK: - Input Handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !touches.isEmpty else { return }
        startGame()
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses {
            if press.key?.charactersIgnoringModifiers.lowercased() == "n" {
                MusicManager.shared.skipToNextTrack()
                return
            }
            if press.key?.charactersIgnoringModifiers.lowercased() == "m" {
                MusicManager.shared.togglePaused()
                return
            }
            if isStartKeyPress(press) {
                startGame()
                return
            }

            switch press.type {
            case .playPause:
                MusicManager.shared.skipToNextTrack()
                return
            case .select:
                startGame()
                return
            default:
                break
            }
        }
    }


    // MARK: - Scene Transition

    func handlePrimaryAction() {
        startGame()
    }

    /// Continues to the pilot roster; the mission itself starts from the level board.
    private func startGame() {
        guard !isTransitioning else { return }
        isTransitioning = true

        let scene = ProfileScene(size: GameConfig.sceneSize)
        scene.scaleMode = .aspectFit
        view?.presentScene(scene, transition: SKTransition.push(with: .left, duration: 0.5))
    }

    // MARK: - MenuNavigable

    func menuNavigate(_ direction: MenuDirection) {}
    func menuSelect() { startGame() }
    /// Back on the title screen falls through to tvOS and leaves the app.
    func menuBack() -> Bool { false }

    override func willMove(from view: SKView) {
        controls?.detach()
    }

    private func isStartKeyPress(_ press: UIPress) -> Bool {
        guard let input = press.key?.charactersIgnoringModifiers else { return false }
        return input == " " || input == "\r"
    }
}
