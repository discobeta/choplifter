import SpriteKit

/// Short ceremony played when a pilot earns a new rank: the insignia rises, the title is read
/// out, and a chopper does a flyby. Any press, or a few seconds, moves on via `onContinue`.
class PromotionScene: SKScene, MenuNavigable {

    private let profile: PilotProfile
    private let rank: NavyRank
    private let onContinue: () -> Void
    private var finished = false
    private var controls: MenuControls?

    init(size: CGSize, profile: PilotProfile, rank: NavyRank, onContinue: @escaping () -> Void) {
        self.profile = profile
        self.rank = rank
        self.onContinue = onContinue
        super.init(size: size)
        scaleMode = .aspectFit
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMove(to view: SKView) {
        controls = MenuControls(scene: self)
        backgroundColor = UIColor(red: 0.02, green: 0.04, blue: 0.10, alpha: 1.0)
        addChild(MenuStyle.backdrop(theme: LevelTheme.all[2], sceneSize: size, seed: 42, dimAlpha: 0.7))

        // Spotlight behind the insignia.
        let glow = SKSpriteNode(
            texture: BackgroundNode.radialGlowTexture(color: MenuStyle.gold, diameter: 256),
            size: CGSize(width: 900, height: 900)
        )
        glow.position = CGPoint(x: size.width / 2, y: size.height * 0.60)
        glow.alpha = 0
        glow.blendMode = .add
        addChild(glow)
        glow.run(SKAction.sequence([SKAction.wait(forDuration: 0.6), SKAction.fadeAlpha(to: 0.28, duration: 1.2)]))

        let insignia = RankInsigniaNode(rank: rank, size: 260)
        insignia.position = CGPoint(x: size.width / 2, y: size.height * 0.60)
        insignia.setScale(0.2)
        insignia.alpha = 0
        addChild(insignia)
        let rise = SKAction.group([SKAction.scale(to: 1.0, duration: 0.9), SKAction.fadeIn(withDuration: 0.5)])
        rise.timingMode = .easeOut
        insignia.run(SKAction.sequence([SKAction.wait(forDuration: 0.5), rise]))

        let promoted = MenuStyle.label("PROMOTED", font: MenuStyle.titleFont, size: 110, color: MenuStyle.gold)
        promoted.position = CGPoint(x: size.width / 2, y: size.height * 0.88)
        promoted.alpha = 0
        addChild(promoted)
        promoted.run(SKAction.sequence([SKAction.wait(forDuration: 0.2), SKAction.fadeIn(withDuration: 0.5)]))

        let title = MenuStyle.label(rank.title.uppercased(), font: MenuStyle.titleFont, size: 64, color: .white)
        title.position = CGPoint(x: size.width / 2, y: size.height * 0.37)
        title.alpha = 0
        addChild(title)
        title.run(SKAction.sequence([SKAction.wait(forDuration: 1.4), SKAction.fadeIn(withDuration: 0.5)]))

        let who = MenuStyle.label("\(profile.avatar)  \(profile.name.uppercased())", font: MenuStyle.bodyFont, size: 36, color: MenuStyle.cream)
        who.position = CGPoint(x: size.width / 2, y: size.height * 0.30)
        who.alpha = 0
        addChild(who)
        who.run(SKAction.sequence([SKAction.wait(forDuration: 1.7), SKAction.fadeIn(withDuration: 0.5)]))

        let citation = MenuStyle.label(rank.citation, font: MenuStyle.monoFont, size: 26, color: MenuStyle.dim)
        citation.position = CGPoint(x: size.width / 2, y: size.height * 0.22)
        citation.alpha = 0
        addChild(citation)
        citation.run(SKAction.sequence([SKAction.wait(forDuration: 2.2), SKAction.fadeIn(withDuration: 0.6)]))

        let prompt = MenuStyle.prompt("PRESS TO CONTINUE", sceneSize: size)
        prompt.alpha = 0
        addChild(prompt)
        prompt.run(SKAction.sequence([SKAction.wait(forDuration: 3.0), SKAction.run { [weak prompt] in prompt?.alpha = 1 }]))

        // Flyby along the top of the screen.
        let texture = SKTexture(imageNamed: "chopper")
        texture.filteringMode = .nearest
        let chopper = SKSpriteNode(texture: texture, size: CGSize(width: 220, height: 108))
        chopper.position = CGPoint(x: size.width + 200, y: size.height * 0.76)
        chopper.zPosition = 5
        addChild(chopper)
        chopper.run(SKAction.sequence([
            SKAction.wait(forDuration: 0.8),
            SKAction.group([
                SKAction.moveTo(x: -240, duration: 5.5),
                SKAction.repeat(SKAction.sequence([
                    SKAction.moveBy(x: 0, y: 8, duration: 0.7),
                    SKAction.moveBy(x: 0, y: -8, duration: 0.7)
                ]), count: 4)
            ])
        ]))

        run(SKAction.sequence([SKAction.wait(forDuration: 10.0), SKAction.run { [weak self] in self?.finish() }]))
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onContinue()
    }

    // MARK: - MenuNavigable

    func menuNavigate(_ direction: MenuDirection) {}
    func menuSelect() { finish() }
    func menuBack() -> Bool { finish(); return true }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        finish()
    }

    override func willMove(from view: SKView) {
        controls?.detach()
    }
}
