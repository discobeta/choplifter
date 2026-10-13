import SpriteKit

final class MenuScene: SKScene, MenuNavigable {
    private var controls: MenuControls?
    private var transitioning = false
    override func didMove(to view: SKView) {
        controls = MenuControls(scene: self)
        let hero = CampaignStyle.art("campaign_hero", size: size)
        hero.zPosition = -20; addChild(hero)
        hero.run(.repeatForever(.sequence([.scale(to: 1.035, duration: 14), .scale(to: 1, duration: 14)])))
        let shade = SKSpriteNode(texture: BackgroundNode.gradientTexture(colors: [CampaignStyle.ink.withAlphaComponent(0.9), .clear], locations: [0, 1], height: 128), size: size)
        shade.position = CGPoint(x: size.width / 2, y: size.height / 2); shade.zPosition = -10; addChild(shade)
        let badge = CampaignStyle.insignia(); badge.position = CGPoint(x: 192, y: 907); addChild(badge)
        addChild(CampaignStyle.text("A JUNGLE RESCUE CAMPAIGN", x: 100, y: 837, size: 22, color: CampaignStyle.amber))
        addChild(CampaignStyle.text("CHOPLIFTER", x: 92, y: 734, size: 126, font: MenuStyle.titleFont))
        addChild(CampaignStyle.text("RIVER OF HOPE", x: 100, y: 650, size: 51, color: CampaignStyle.amber, font: MenuStyle.titleFont))
        let line = SKSpriteNode(color: CampaignStyle.amber, size: CGSize(width: 88, height: 3)); line.position = CGPoint(x: 144, y: 590); addChild(line)
        addChild(CampaignStyle.text("The river is their only way out.\nYou are their ride home.", x: 100, y: 545, size: 32, width: 680, font: MenuStyle.bodyFont))
        let start = CampaignStyle.button("SELECT / A  ·  ENTER CAMPAIGN", width: 650)
        start.position = CGPoint(x: 425, y: 348); addChild(start)
        let pilot = ProfileStore.shared.current.map { "PILOT  \($0.name.uppercased())  /  MISSION \($0.highestUnlockedLevel)" } ?? "TEN MISSIONS  /  ONE CONTINUOUS EVACUATION"
        addChild(CampaignStyle.text(pilot, x: 100, y: 278, size: 20, color: MenuStyle.cream))
        addChild(CampaignStyle.text("CONTROLLER   STICK Fly · A Fire · B Boost · LB/RB Aim", x: 100, y: 140, size: 21))
        addChild(CampaignStyle.text("REMOTE       Swipe Fly · Click Fire · Double-down Bomb · Double-up/side Boost", x: 100, y: 103, size: 21))
        addChild(CampaignStyle.text("KEYBOARD     WASD / Arrows Fly · Space Fire · B Boost · P Pause", x: 100, y: 66, size: 20, color: MenuStyle.dim))
        let stamp = CampaignStyle.text("OPERATION LANTERN  /  01", x: 1390, y: 70, size: 20, color: CampaignStyle.paper)
        addChild(stamp)
    }
    func menuNavigate(_ direction: MenuDirection) {}
    func menuSelect() { handlePrimaryAction() }
    func handlePrimaryAction() {
        guard !transitioning else { return }; transitioning = true
        let scene: SKScene = ProfileStore.shared.current == nil ? ProfileScene(size: size) : LevelSelectScene(size: size)
        scene.scaleMode = .aspectFit; view?.presentScene(scene, transition: .crossFade(withDuration: 0.6))
    }
    func menuBack() -> Bool { false }
    override func willMove(from view: SKView) { controls?.detach() }
}
