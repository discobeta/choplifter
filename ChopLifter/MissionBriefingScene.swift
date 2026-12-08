import SpriteKit

/// Reading never consumes lives or starts enemy timers. Select explicitly launches the sortie.
final class MissionBriefingScene: SKScene, MenuNavigable {
    private let level: Int
    private let score: Int
    private let lives: Int
    private let rescued: Int
    private let dead: Int
    private let jeepsDestroyed: Int
    private let previousRescued: Int?
    private var controls: MenuControls?
    private var transitioning = false

    init(size: CGSize, level: Int, score: Int = 0, lives: Int = GameConfig.playerLives,
         carriedRescued: Int = 0, carriedDead: Int = 0, jeepsDestroyed: Int = 0, previousRescued: Int? = nil) {
        self.level = max(1, min(level, GameConfig.totalLevels))
        self.score = score; self.lives = lives; self.rescued = carriedRescued; self.dead = carriedDead
        self.previousRescued = previousRescued
        self.jeepsDestroyed = jeepsDestroyed
        super.init(size: size)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func didMove(to view: SKView) {
        controls = MenuControls(scene: self)
        MusicManager.shared.beginMission(level: level)
        let mission = CampaignMission.mission(level)
        let art = CampaignStyle.art(mission.artwork, size: size); art.zPosition = -20; addChild(art)
        let shade = SKSpriteNode(color: CampaignStyle.ink.withAlphaComponent(0.88), size: CGSize(width: 1120, height: size.height))
        shade.anchorPoint = .zero; shade.zPosition = -10; addChild(shade)
        let chapter = CampaignMission.chapter(for: level)
        if chapter > 0 {
            // The Mekong Crossing panoramas are brighter than the river paintings; back the side panel.
            let panel = SKSpriteNode(color: CampaignStyle.ink.withAlphaComponent(0.62), size: CGSize(width: 660, height: 440))
            panel.position = CGPoint(x: 1530, y: 360); panel.zPosition = -5; addChild(panel)
        }
        addChild(CampaignStyle.text("CHOPLIFTER / \(CampaignMission.chapterTitle(chapter))", x: 100, y: 985, size: 22, color: CampaignStyle.amber))
        addChild(CampaignStyle.text(String(format: "FLIGHT BRIEFING    /    %02d — %02d", level, GameConfig.totalLevels), x: 100, y: 895, size: 25, color: CampaignStyle.amber))
        addChild(CampaignStyle.text(mission.title, x: 100, y: 815, size: 65, font: MenuStyle.titleFont))
        addChild(CampaignStyle.text(mission.location, x: 100, y: 752, size: 24, color: MenuStyle.dim))
        addChild(CampaignStyle.text(mission.briefing, x: 100, y: 692, size: 30, width: 920, font: MenuStyle.bodyFont))
        let narrative = previousRescued.map { "PREVIOUS LIFT: \($0) PEOPLE SAFE\n" + CampaignMission.mission(level - 1).aftermath }
            ?? (chapter == 0 ? "OPERATION LANTERN\nTen missions. One river. Every seat is a way home."
                : "OPERATION LANTERN / MEKONG CROSSING\nTen more missions, from the terraces to the sea. Nobody gets left on the road.")
        addChild(CampaignStyle.text(narrative, x: 100, y: 480, size: 24, color: CampaignStyle.amber, width: 910))
        var objectives = "01  FIRE AT CAMP DOORS TO RELEASE SURVIVORS\n02  HOLD FIRE · LAND BESIDE THEM · 16 SEATS\n03  RETURN TO BASE TO UNLOAD AND REPAIR"
        if let boss = BossEncounter.encounter(at: level) { objectives += "\n04  DEFEAT \(boss.title) TO CLEAR THIS SECTOR" }
        addChild(CampaignStyle.text(objectives, x: 100, y: 325, size: 23, width: 940))
        let launch = CampaignStyle.button("SELECT / A  ·  LAUNCH SORTIE")
        launch.position = CGPoint(x: 390, y: 135); addChild(launch)
        addChild(CampaignStyle.text("MENU / B  ·  MISSION BOARD", x: 100, y: 55, size: 20, color: MenuStyle.dim))
        if let boss = BossEncounter.encounter(at: level) {
            let portrait = BossEnemy(encounter: boss)
            portrait.physicsBody = nil
            portrait.position = CGPoint(x: 1515, y: boss == .ironclad ? 605 : 650)
            addChild(portrait)
            addChild(CampaignStyle.text("BOSS / \(boss.title)", x: 1240, y: 515, size: 38, color: CampaignStyle.amber, font: MenuStyle.titleFont))
            addChild(CampaignStyle.text(boss.tactics, x: 1240, y: 467, size: 23, width: 560, font: MenuStyle.bodyFont))
            addChild(CampaignStyle.text("RESCUE + BOSS DEFEAT REQUIRED", x: 1240, y: 365, size: 20, color: CampaignStyle.amber))
        } else {
            let badge = CampaignStyle.insignia(); badge.setScale(1.8); badge.position = CGPoint(x: 1515, y: 610); addChild(badge)
            // A fourth line (new threat) needs the card lifted clear of the record panel below.
            let lift: CGFloat = mission.newThreat == nil ? 0 : 24
            addChild(CampaignStyle.text(mission.environment.operationsTitle, x: 1260, y: 510 + lift, size: 26))
            var card = "CALLSIGN  LANTERN\nCAPACITY  16 SURVIVORS\nAIRFRAMES \(lives)"
            if let threat = mission.newThreat { card += "\nNEW THREAT  \(threat)" }
            addChild(CampaignStyle.text(card, x: 1260, y: 440 + lift, size: 23, width: 570))
        }
        if let track = MusicManager.shared.availableTracks.first(where: { $0.unlockLevel == level }) {
            addChild(CampaignStyle.text(String(format: "LEVEL %02d RECORD / IN YOUR LOOP", level), x: 1240, y: 322, size: 20, color: CampaignStyle.amber))
            let cover = SKSpriteNode(imageNamed: track.artwork)
            cover.size = CGSize(width: 136, height: 136); cover.position = CGPoint(x: 1308, y: 225)
            addChild(cover)
            addChild(CampaignStyle.text(track.title, x: 1414, y: 290, size: 26, width: 400, font: MenuStyle.titleFont))
            addChild(CampaignStyle.text(track.artist, x: 1414, y: 215, size: 19, color: MenuStyle.dim, width: 400))
        }
    }
    func menuNavigate(_ direction: MenuDirection) {}
    func menuSelect() {
        guard !transitioning else { return }; transitioning = true
        let game = GameScene(size: size, level: level, score: score, lives: lives, carriedRescued: rescued, carriedDead: dead, jeepsDestroyed: jeepsDestroyed)
        game.scaleMode = .aspectFit
        view?.presentScene(game, transition: .fade(with: .black, duration: 0.8))
    }
    func menuBack() -> Bool {
        guard !transitioning else { return true }; transitioning = true
        let scene: SKScene = ProfileStore.shared.current == nil ? MenuScene(size: size) : LevelSelectScene(size: size)
        scene.scaleMode = .aspectFit; view?.presentScene(scene, transition: .crossFade(withDuration: 0.4)); return true
    }
    override func willMove(from view: SKView) { controls?.detach() }
}
