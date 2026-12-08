import XCTest
import SpriteKit
import AVFoundation
@testable import ChopLifter

@MainActor
final class CampaignTests: XCTestCase {
    private var testView: SKView!
    private var window: UIWindow!
    override func setUp() {
        super.setUp()
        window = (UIApplication.shared.delegate as? AppDelegate)?.window
        testView = window.rootViewController?.view as? SKView
        XCTAssertNotNil(testView)
        testView.isPaused = false
    }
    override func tearDown() {
        testView.isPaused = false
        testView.presentScene(MenuScene(size: GameConfig.sceneSize))
        window = nil; testView = nil
        super.tearDown()
    }

    private func game(_ level: Int) -> GameScene {
        let scene = GameScene(size: GameConfig.sceneSize, level: level)
        testView.presentScene(scene)
        return scene
    }
    private func wait(_ seconds: Double) async { try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000)) }
    func testJetFireRateIsBoundedAtDifferentFrameRates() {
        for fps in [30, 60, 120] {
            let jet = Jet(flyingRight: true, atY: 600)
            jet.flySpeed = 0
            var shots = 0
            for _ in 0..<(fps * 2) {
                jet.update(deltaTime: 1 / Double(fps))
                if jet.fire(toward: CGPoint(x: 300, y: 500)) != nil { shots += 1 }
            }
            XCTAssertEqual(shots, 4, "Jet firing must follow elapsed time, not frame rate")
            XCTAssertNil(jet.fire(toward: CGPoint(x: 300, y: 500)))
            jet.update(deltaTime: GameConfig.jetFireInterval)
            XCTAssertNotNil(jet.fire(toward: CGPoint(x: 300, y: 500)))
            _ = jet.shootDown()
            jet.update(deltaTime: 2)
            XCTAssertNil(jet.fire(toward: CGPoint(x: 300, y: 500)))
        }
    }

    func testCrowdedMissionsStayWithinRenderingBudget() {
        for level in [1, 10, 19, 20] {
            let scene = game(level)
            testView.isPaused = true
            for camp in scene.barracksArray {
                _ = camp.hit()
                let people = camp.releaseHostages()
                scene.hostages += people
                people.forEach { scene.worldNode.addChild($0) }
            }
            scene.helicopter.position = CGPoint(x: 2200, y: 600)
            let jet = Jet(flyingRight: true, atY: 650)
            jet.position.x = 2400; jet.flySpeed = 0
            scene.jets.append(jet); scene.worldNode.addChild(jet)
            for frame in 0..<120 {
                let time = 100 + Double(frame) / 60
                scene.lastTankSpawnTime = time; scene.lastJetSpawnTime = time
                scene.update(time)
            }
            var nodes = 0, shapes = 0
            func count(_ node: SKNode) {
                nodes += 1
                if node is SKShapeNode { shapes += 1 }
                node.children.forEach(count)
            }
            count(scene)
            XCTAssertLessThan(nodes, 1500, "64 survivors and storm scenery should use shared sprite artwork")
            XCTAssertLessThan(shapes, 200)
            XCTAssertEqual(scene.worldNode.children.compactMap { $0 as? Bullet }.count, 4)
            XCTAssertEqual(scene.hostages.count, 64)
        }
    }

    func testCachedPrisonerRigsKeepIndependentAnimations() async {
        let scene = game(1)
        let first = Hostage(), second = Hostage()
        first.release(at: CGPoint(x: 2000, y: 120))
        second.release(at: CGPoint(x: 2050, y: 120))
        scene.worldNode.addChild(first); scene.worldNode.addChild(second)
        first.update(deltaTime: 1 / 60, helicopterPosition: CGPoint(x: 2100, y: 300), helicopterCanBoard: false)
        second.update(deltaTime: 1 / 60, helicopterPosition: nil, helicopterCanBoard: false)
        await wait(0.25)
        let firstArm = first.childNode(withName: "prisonerVisual/torso/rightArm")
        let secondArm = second.childNode(withName: "prisonerVisual/torso/rightArm")
        XCTAssertNotNil(firstArm); XCTAssertNotNil(secondArm)
        XCTAssertGreaterThan(firstArm?.zRotation ?? 0, 1)
        XCTAssertEqual(secondArm?.zRotation ?? -1, 0, accuracy: 0.01)
        first.kill()
        XCTAssertEqual(second.state, .released)
        XCTAssertEqual(second.alpha, 1)
    }

    func testEveryMissionLoadsAndHasReachableRescueSites() {
        XCTAssertEqual(CampaignMission.all.count, GameConfig.totalLevels)
        for level in 1...GameConfig.totalLevels {
            let scene = game(level)
            XCTAssertEqual(scene.barracksArray.count, 4)
            XCTAssertEqual(scene.totalHostages, 64)
            XCTAssertEqual(scene.theme.name, CampaignMission.mission(level).title)
            XCTAssertNotNil(scene.helicopter.physicsBody)
            XCTAssertEqual(scene.boss?.encounter.level, [5, 10].contains(level) ? level : nil)
            XCTAssertNotNil(UIImage(named: scene.theme.artwork))
            if scene.isSeaLevel {
                for camp in scene.barracksArray { XCTAssertTrue(scene.landSurfaces.contains { $0.contains(camp.position.x) }) }
                XCTAssertTrue(scene.landSurfaces.contains { $0.contains(GameConfig.baseX) })
            }
        }
    }

    func testUniqueBackgroundsHaveTwoOfEachEnvironment() throws {
        XCTAssertEqual(Set(CampaignMission.all.map(\.artwork)).count, GameConfig.totalLevels)
        for environment in CampaignMission.Environment.allCases {
            let pair = CampaignMission.all.filter { $0.environment == environment }
            XCTAssertEqual(pair.count, 2)
            XCTAssertEqual(Set(pair.map(\.backgroundVariant)), Set([1, 2]))
        }
        for mission in CampaignMission.all {
            let art = try XCTUnwrap(UIImage(named: mission.artwork)?.cgImage)
            XCTAssertGreaterThan(art.width, 1200)
            XCTAssertLessThanOrEqual(art.width, 2048)
            XCTAssertLessThanOrEqual(art.height, 1152)
            XCTAssertEqual(Double(art.width) / Double(art.height), 16 / 9, accuracy: 0.03)
        }
    }

    func testEnvironmentSceneryKeepsSmallRenderingBudget() {
        for level in 1...GameConfig.totalLevels {
            let theme = LevelTheme.theme(for: level)
            let background = BackgroundNode(theme: theme, sceneSize: GameConfig.sceneSize,
                                            worldWidth: GameConfig.worldWidth, seed: UInt64(level))
            var nodes = 0
            func count(_ node: SKNode) { nodes += 1; node.children.forEach(count) }
            count(background)
            XCTAssertLessThan(nodes, 50)
            let tiles = background.childNode(withName: "landscape")?.children.compactMap { $0 as? SKSpriteNode } ?? []
            XCTAssertFalse(tiles.isEmpty)
            XCTAssertTrue(tiles.allSatisfy { $0.texture === tiles.first?.texture })
            if theme.environment == .desert || theme.environment == .city || theme.environment == .beach {
                XCTAssertTrue(background.childNode(withName: "foregroundFoliage")?.children.isEmpty == true)
            }
            if theme.environment == .desert {
                XCTAssertNotNil(background.childNode(withName: "sandstorm"))
                XCTAssertNil(background.childNode(withName: "rain"))
            }
            if theme.hasStars && (theme.environment == .paddy || theme.environment == .delta) {
                XCTAssertNotNil(background.childNode(withName: "fireflies"))
            }
            if let sprite = theme.foregroundSprite {
                XCTAssertNotNil(UIImage(named: sprite), sprite)
                XCTAssertFalse(background.childNode(withName: "foregroundFoliage")?.children.isEmpty ?? true)
            }
            background.update(cameraX: GameConfig.worldWidth - GameConfig.sceneSize.width / 2)
            XCTAssertTrue(tiles.allSatisfy { $0.position.x.isFinite })
        }
    }
    func testBriefingLaunchPreservesCampaignState() async {
        let briefing = MissionBriefingScene(size: GameConfig.sceneSize, level: 5, score: 12345, lives: 2, carriedRescued: 190, carriedDead: 66, jeepsDestroyed: 7, previousRescued: 40)
        testView.presentScene(briefing)
        await wait(0.2)
        XCTAssertTrue(testView.scene is MissionBriefingScene)
        briefing.menuSelect()
        await wait(1.2)
        let scene = testView.scene as? GameScene
        XCTAssertEqual(scene?.level, 5); XCTAssertEqual(scene?.score, 12345)
        XCTAssertEqual(scene?.lives, 2); XCTAssertEqual(scene?.carriedRescued, 190); XCTAssertEqual(scene?.carriedDead, 66)
        XCTAssertEqual(scene?.jeepsDestroyed, 7)
    }
    func testWalkingSurvivorWaitsWhenHelicopterLeavesOrFills() {
        let hostage = Hostage(); hostage.release(at: CGPoint(x: 100, y: 112))
        let target = CGPoint(x: 110, y: 125)
        var boarded = false; hostage.onBoard = { boarded = true }
        hostage.update(deltaTime: 0.03, helicopterPosition: target, helicopterCanBoard: true)
        XCTAssertEqual(hostage.state, .walking)
        hostage.update(deltaTime: 0.03, helicopterPosition: target, helicopterCanBoard: false)
        XCTAssertFalse(boarded); XCTAssertEqual(hostage.state, .released)
    }
    func testFourRescueTripsUnlockNextMissionAndShowStory() async {
        let pilot = ProfileStore.shared.createProfile(name: "CAMPAIGN TEST", avatar: "🚁")
        defer { ProfileStore.shared.delete(pilot) }
        let scene = game(1)
        // Drive real boarding/unloading logic; teleport only between sites to keep the test deterministic.
        scene.jeepsDestroyed = 3
        testView.isPaused = true
        var time = 100.0
        for camp in scene.barracksArray {
            XCTAssertTrue(camp.hit()); XCTAssertFalse(camp.hit())
            let survivors = camp.releaseHostages()
            XCTAssertEqual(survivors.count, 16)
            scene.hostages.append(contentsOf: survivors)
            for survivor in survivors { scene.worldNode.addChild(survivor) }
            scene.helicopter.position = CGPoint(x: camp.position.x + 60, y: 125)
            scene.helicopter.land()
            for _ in 0..<240 {
                time += 1.0 / 60
                scene.lastTankSpawnTime = time; scene.lastJetSpawnTime = time
                scene.update(time)
            }
            XCTAssertEqual(scene.helicopter.passengers, 16)
            scene.helicopter.position = CGPoint(x: GameConfig.baseX, y: 125)
            scene.helicopter.land(); time += 1.0 / 60; scene.update(time)
            XCTAssertEqual(scene.helicopter.passengers, 0)
        }
        XCTAssertEqual(scene.totalRescued, 64); XCTAssertEqual(scene.totalDead, 0)
        XCTAssertTrue(scene.missionWon); XCTAssertTrue(ProfileStore.shared.current!.isUnlocked(2))
        testView.isPaused = false
        await wait(5)
        XCTAssertTrue(testView.scene is MissionBriefingScene)
        (testView.scene as? MissionBriefingScene)?.menuSelect()
        await wait(1.1)
        XCTAssertEqual((testView.scene as? GameScene)?.carriedRescued, 64)
        XCTAssertEqual((testView.scene as? GameScene)?.level, 2)
        XCTAssertEqual((testView.scene as? GameScene)?.jeepsDestroyed, 3)
    }
    func testRiverVehiclesAimFireAndSink() {
        for boat in [Boat(at: 2000), Warship(at: 3000)] {
            let scene = game(10)
            scene.worldNode.addChild(boat)
            boat.aim(at: CGPoint(x: 3400, y: 600))
            let muzzle = boat.muzzlePoint(toward: CGPoint(x: 3400, y: 600))
            XCTAssertTrue(muzzle.x.isFinite && muzzle.y.isFinite)
            boat.applyFacing(movingRight: false, elevated: true)
            XCTAssertEqual(boat.hullRoot.xScale, -1)
            XCTAssertNotNil(boat.physicsBody)
            boat.flashDamage(); boat.explode()
        }
    }

    func testPauseAndResumePreserveFlight() {
        let scene = game(1)
        scene.inputPause(); XCTAssertTrue(scene.isGamePaused); XCTAssertEqual(scene.physicsWorld.speed, 0)
        scene.menuSelect(); XCTAssertFalse(scene.isGamePaused); XCTAssertEqual(scene.physicsWorld.speed, 1)
    }

    func testDoubleDownSwipeDropsBombWithoutBoosting() {
        let scene = game(1)
        testView.isPaused = true
        scene.helicopter.position.y = 500
        scene.moveInputY = -0.8
        func bombs() -> Int {
            scene.worldNode.children.compactMap { $0 as? Bullet }.filter { $0.owner == .player && $0.kind == .bomb }.count
        }
        scene.handleSwipe(direction: .down, at: 1)
        XCTAssertEqual(bombs(), 0, "A single downward drag only steers")
        XCTAssertEqual(scene.moveInputY, -0.8)
        scene.handleSwipe(direction: .down, at: 1.7)
        XCTAssertEqual(bombs(), 0, "Swipes outside the pairing window must not drop a bomb")
        scene.handleSwipe(direction: .left, at: 1.8)
        scene.handleSwipe(direction: .down, at: 1.9)
        XCTAssertEqual(bombs(), 0, "Mixed directions must not form a pair")
        scene.handleSwipe(direction: .down, at: 2.1)
        XCTAssertEqual(bombs(), 1)
        XCTAssertFalse(scene.helicopter.isBoosting)
        scene.handleSwipe(direction: .down, at: 2.2)
        scene.handleSwipe(direction: .down, at: 2.4)
        XCTAssertEqual(bombs(), 1, "The bomb cooldown still applies")
        scene.lastBombTime = 0
        scene.handleSwipe(direction: .down, at: 2.5)
        XCTAssertEqual(bombs(), 1, "Each pair is consumed, including a pair during cooldown")
        scene.handleSwipe(direction: .down, at: 2.6)
        XCTAssertEqual(bombs(), 2)
    }

    func testDoubleDownSwipeRespectsPauseGroundingAndGameOver() {
        let scene = game(1)
        testView.isPaused = true
        func bombs() -> Int {
            scene.worldNode.children.compactMap { $0 as? Bullet }.filter { $0.kind == .bomb }.count
        }
        scene.handleSwipe(direction: .down, at: 1)
        scene.inputPause()
        scene.handleSwipe(direction: .down, at: 1.1)
        scene.handleSwipe(direction: .down, at: 1.2)
        XCTAssertEqual(bombs(), 0)
        scene.menuSelect()
        scene.handleSwipe(direction: .down, at: 1.3)
        XCTAssertEqual(bombs(), 0, "A swipe before or during pause must not carry over")
        scene.handleSwipe(direction: .down, at: 1.4)
        XCTAssertEqual(bombs(), 1)
        scene.lastBombTime = 0
        for state: HeliState in [.grounded, .destroyed] {
            scene.helicopter.state = state
            scene.handleSwipe(direction: .down, at: 2)
            scene.handleSwipe(direction: .down, at: 2.2)
            XCTAssertEqual(bombs(), 1)
        }
        scene.helicopter.state = .flying
        scene.gameOver = true
        scene.handleSwipe(direction: .down, at: 3)
        scene.handleSwipe(direction: .down, at: 3.2)
        XCTAssertEqual(bombs(), 1)
    }

    func testOtherDoubleSwipesStillBoost() {
        let directions: [(UISwipeGestureRecognizer.Direction, CGVector)] = [
            (.up, CGVector(dx: 0, dy: 1)), (.left, CGVector(dx: -1, dy: 0)), (.right, CGVector(dx: 1, dy: 0))
        ]
        for (direction, vector) in directions {
            let scene = game(1)
            testView.isPaused = true
            scene.handleSwipe(direction: direction, at: 1)
            XCTAssertFalse(scene.helicopter.isBoosting)
            scene.handleSwipe(direction: direction, at: 1.3)
            XCTAssertTrue(scene.helicopter.isBoosting)
            XCTAssertEqual(scene.helicopter.boostDirection, vector)
            XCTAssertFalse(scene.worldNode.children.contains { ($0 as? Bullet)?.kind == .bomb })
        }
    }
    func testFinalMissionPresentsCampaignEpilogue() async {
        let scene = game(GameConfig.totalLevels)
        scene.totalRescued = 64; scene.carriedRescued = 500
        scene.endGame(won: true)
        await wait(5)
        let result = testView.scene as? GameOverScene
        XCTAssertTrue(result?.won == true); XCTAssertEqual(result?.rescued, 564)
        XCTAssertEqual(result?.level, GameConfig.totalLevels)
    }

    func testRiverFinaleLeadsIntoNorthPassage() async {
        let scene = game(10)
        scene.totalRescued = 64
        for _ in 0..<15 { scene.damageBoss(byBomb: true) }
        scene.endGame(won: true)
        await wait(5)
        XCTAssertTrue(testView.scene is MissionBriefingScene, "Mission 10 now hands off to mission 11")
        (testView.scene as? MissionBriefingScene)?.menuSelect()
        await wait(1.1)
        let next = testView.scene as? GameScene
        XCTAssertEqual(next?.level, 11)
        XCTAssertEqual(next?.theme.environment, .paddy)
        XCTAssertNil(next?.boss)
    }
    func testAllGeneratedAssetsResolve() {
        for asset in ["campaign_hero", "campaign_jungle", "campaign_river", "campaign_outpost", "campaign_palms", "campaign_helicopter", "campaign_brand", "campaign_base", "campaign_shelf", "campaign_jet", "campaign_carrier", "campaign_boat", "campaign_blast", "campaign_jeep", "campaign_jeep_crew"] {
            let image = UIImage(named: asset)
            XCTAssertNotNil(image, asset)
            XCTAssertGreaterThan(image?.size.width ?? 0, 100, asset)
        }
    }

    func testLevelFiveRequiresRescueAndBossBeforeUnlockingSix() async throws {
        let store = ProfileStore.shared
        let original = store.current
        var pilot = store.createProfile(name: "BOSS GATE TEST", avatar: "🚁")
        pilot.completedLevels = [1, 2, 3, 4]; store.replace(pilot)
        defer { store.delete(pilot); if let original { store.select(original) } }
        let scene = game(5)
        testView.isPaused = true
        let boss = try XCTUnwrap(scene.boss)
        XCTAssertEqual(boss.encounter, .ironclad)
        scene.totalRescued = scene.totalHostages
        scene.update(100)
        scene.endGame(won: true)
        XCTAssertFalse(scene.gameOver)
        XCTAssertEqual(store.current?.highestUnlockedLevel, 5)
        scene.damageBoss(byBomb: false)
        XCTAssertEqual(boss.health, boss.encounter.maxHealth - 1)
        scene.applyBombBlast(at: CGPoint(x: boss.position.x + 190, y: boss.position.y + 45))
        XCTAssertEqual(boss.health, boss.encounter.maxHealth - 7, "Blast damage reaches the hull edges")
        let remaining = boss.health
        scene.helicopter.state = .destroyed; scene.lives = 2
        scene.helicopter.onCrashComplete?()
        XCTAssertEqual(scene.boss?.health, remaining, "A respawn preserves boss damage")
        for _ in 0..<20 { scene.damageBoss(byBomb: true) }
        XCTAssertTrue(boss.isDefeated)
        XCTAssertEqual(scene.score, boss.encounter.reward, "Boss rewards are awarded once")
        XCTAssertEqual(scene.jeepsDestroyed, 0)
        XCTAssertEqual(boss.physicsBody?.categoryBitMask, PhysicsCategory.none)
        scene.update(101)
        XCTAssertTrue(scene.missionWon)
        XCTAssertEqual(store.current?.highestUnlockedLevel, 6)
        testView.isPaused = false
        await wait(5)
        XCTAssertTrue(testView.scene is MissionBriefingScene)
    }

    func testDefeatingBossAloneDoesNotCompleteRescueMission() throws {
        for level in [5, 10] {
            let scene = game(level)
            testView.isPaused = true
            let boss = try XCTUnwrap(scene.boss)
            for _ in 0..<20 { scene.damageBoss(byBomb: true) }
            scene.update(100)
            XCTAssertTrue(boss.isDefeated)
            XCTAssertFalse(scene.gameOver, "The survivors still need rescuing")
            XCTAssertFalse(scene.rescueObjectiveComplete)
        }
    }

    func testBossAttacksHaveWarningsDistinctPatternsAndSecondPhases() {
        for encounter in BossEncounter.allCases {
            for enraged in [false, true] {
                let boss = BossEnemy(encounter: encounter)
                if enraged { boss.takeDamage(encounter.maxHealth / 2) }
                let target = CGPoint(x: boss.position.x - 400, y: 550)
                var warningFrames = 0
                var shots: [Bullet] = []
                for _ in 0..<600 {
                    let volley = boss.update(deltaTime: 1.0 / 60, target: target)
                    if boss.phase == .warning { warningFrames += 1 }
                    shots.append(contentsOf: volley)
                    if !shots.isEmpty && boss.phase == .recovering { break }
                }
                XCTAssertGreaterThan(warningFrames, 40, "Attacks must leave time to react")
                let volleySize = enraged ? 5 : 3
                XCTAssertEqual(shots.count, volleySize * (encounter == .ironclad ? 1 : 3))
                XCTAssertTrue(shots.allSatisfy { $0.owner == .enemy })
                XCTAssertEqual(shots.first?.kind, encounter == .ironclad ? .shell : .bullet)
                XCTAssertTrue(boss.update(deltaTime: 0.03, target: nil).isEmpty)
                XCTAssertFalse(boss.isEngaged)
                boss.takeDamage(encounter.maxHealth)
                XCTAssertTrue(boss.update(deltaTime: 0.03, target: target).isEmpty)
            }
        }
    }

    func testBossEncounterPausesAndSuppressesReinforcements() throws {
        let scene = game(10)
        testView.isPaused = true
        let boss = try XCTUnwrap(scene.boss)
        scene.helicopter.position = CGPoint(x: boss.position.x - 300, y: 600)
        scene.update(100)
        XCTAssertTrue(boss.isEngaged)
        scene.lastTankSpawnTime = 1; scene.lastJetSpawnTime = 1
        scene.update(101)
        XCTAssertTrue(scene.tanks.isEmpty); XCTAssertTrue(scene.jets.isEmpty)
        scene.inputPause()
        let location = boss.position
        let phase = boss.phase
        for time in 102...110 { scene.update(Double(time)) }
        XCTAssertEqual(boss.position, location)
        XCTAssertEqual(boss.phase, phase)
        scene.menuSelect()
        scene.update(111)
        XCTAssertNotEqual(boss.position, location)
    }

    func testBossReceivesActualBulletAndBombContacts() async throws {
        for level in [5, 10] {
            let scene = game(level)
            let boss = try XCTUnwrap(scene.boss)
            scene.helicopter.position = CGPoint(x: boss.position.x - 600, y: 650)
            scene.helicopter.isInvulnerable = true
            let bullet = Bullet(owner: .player, direction: CGVector(dx: 1, dy: 0), speed: 800)
            bullet.position = CGPoint(x: boss.position.x - 250, y: boss.position.y + (level == 5 ? 45 : -5))
            scene.worldNode.addChild(bullet)
            await wait(0.5)
            XCTAssertEqual(boss.health, boss.encounter.maxHealth - 1)
            let bomb = Bullet(owner: .player, direction: CGVector(dx: 0, dy: -1), speed: 220, kind: .bomb)
            bomb.position = CGPoint(x: boss.position.x, y: boss.position.y + 155)
            scene.worldNode.addChild(bomb)
            await wait(0.7)
            XCTAssertEqual(boss.health, boss.encounter.maxHealth - 7)
        }
    }

    func testEveryLevelHasAPlayableSongAndAlbumArtwork() throws {
        XCTAssertEqual(MusicTrack.catalog.count, GameConfig.totalLevels)
        XCTAssertEqual(Set(MusicTrack.catalog.map(\.file)).count, GameConfig.totalLevels)
        XCTAssertEqual(MusicTrack.catalog.first?.file, "all-along-the-watchtower-8bit")
        XCTAssertEqual(MusicTrack.catalog[9].file, "take-on-me-8bit")
        XCTAssertEqual(MusicTrack.catalog.last?.file, "take-my-breath-away-8bit")
        for (index, track) in MusicTrack.catalog.enumerated() {
            XCTAssertEqual(track.unlockLevel, index + 1)
            let url = try XCTUnwrap(Bundle.main.url(forResource: track.file, withExtension: "mp3"))
            XCTAssertGreaterThan(try AVAudioPlayer(contentsOf: url).duration, 30)
            let cover = try XCTUnwrap(UIImage(named: track.artwork))
            XCTAssertGreaterThanOrEqual(cover.size.width, 500)
        }
    }

    func testSoundtrackUnlocksPersistAndStayWithEachPilot() throws {
        let store = ProfileStore.shared
        let original = store.current
        let veteran = store.createProfile(name: "RECORD TEST", avatar: "🚁")
        let music = MusicManager.shared
        var rookie: PilotProfile?
        defer {
            if let rookie { store.delete(rookie) }
            store.delete(veteran)
            if let original { store.select(original) }
        }
        XCTAssertEqual(music.availableTracks.count, 1)
        XCTAssertFalse(music.selectTrack(at: 1))
        for _ in 0..<3 { music.advanceTrack(); XCTAssertEqual(music.currentIndex, 0) }
        store.recordMissionComplete(level: 1, score: 100, rescued: 16)
        XCTAssertEqual(music.availableTracks.count, 2)
        music.beginMission(level: 2)
        XCTAssertEqual(music.currentIndex, 1)
        music.advanceTrack(); XCTAssertEqual(music.currentIndex, 0)
        music.advanceTrack(); XCTAssertEqual(music.currentIndex, 1)
        for level in 2..<GameConfig.totalLevels {
            store.recordMissionComplete(level: level, score: 100, rescued: 16)
            XCTAssertEqual(music.availableTracks.count, level + 1)
        }
        XCTAssertTrue(music.selectTrack(at: GameConfig.totalLevels - 1))
        for index in 0..<GameConfig.totalLevels {
            music.advanceTrack(); XCTAssertEqual(music.currentIndex, index)
        }
        let saved = try XCTUnwrap(UserDefaults.standard.data(forKey: "pilotProfiles"))
        let reloaded = try JSONDecoder().decode([PilotProfile].self, from: saved)
        XCTAssertEqual(reloaded.first(where: { $0.id == veteran.id })?.highestUnlockedLevel, GameConfig.totalLevels)
        rookie = store.createProfile(name: "NEW RECORD TEST", avatar: "🪖")
        XCTAssertEqual(music.availableTracks.count, 1)
        XCTAssertEqual(music.currentIndex, 0)
        XCTAssertFalse(music.selectTrack(at: 9))
        store.select(veteran)
        XCTAssertEqual(music.availableTracks.count, GameConfig.totalLevels)
        store.recordMissionComplete(level: 1, score: 100, rescued: 16)
        XCTAssertEqual(music.availableTracks.count, GameConfig.totalLevels, "Replays never remove or duplicate earned records")
    }

    func testMusicRemainsPausedAcrossMissionChanges() async {
        let store = ProfileStore.shared
        let original = store.current
        let pilot = store.createProfile(name: "PAUSED RECORD TEST", avatar: "🚁")
        defer { store.delete(pilot); if let original { store.select(original) } }
        store.recordMissionComplete(level: 1, score: 100, rescued: 16)
        let music = MusicManager.shared
        XCTAssertTrue(music.selectTrack(at: 0))
        await wait(0.35)
        music.togglePaused()
        XCTAssertTrue(music.isPausedByUser)
        music.beginMission(level: 2)
        music.startBackgroundMusic()
        XCTAssertEqual(music.currentIndex, 1)
        XCTAssertTrue(music.isPausedByUser)
        XCTAssertFalse(music.isPlaying)
        XCTAssertTrue(music.selectTrack(at: 0))
        XCTAssertFalse(music.isPausedByUser)
        XCTAssertTrue(music.isPlaying)
    }

    func testMusicCollectionOpensFromBoardAndHidesLockedSongs() async throws {
        let store = ProfileStore.shared
        let original = store.current
        let pilot = store.createProfile(name: "COLLECTION TEST", avatar: "🚁")
        defer { store.delete(pilot); if let original { store.select(original) } }
        let board = LevelSelectScene(size: GameConfig.sceneSize)
        testView.presentScene(board)
        board.menuNavigate(.down); board.menuNavigate(.down); board.menuSelect()
        await wait(0.6)
        let collection = try XCTUnwrap(testView.scene as? MusicCollectionScene)
        let firstTitle = collection.childNode(withName: "musicTrack0/trackTitle") as? SKLabelNode
        XCTAssertEqual(firstTitle?.text, "All Along the Watchtower")
        let lockedTitle = collection.childNode(withName: "musicTrack1/trackTitle") as? SKLabelNode
        XCTAssertEqual(lockedTitle?.text, "UNREVEALED")
        collection.menuNavigate(.right); collection.menuSelect()
        XCTAssertEqual(MusicManager.shared.currentIndex, 0)
        XCTAssertEqual(collection.selectedIndex, 1)
        XCTAssertTrue(collection.menuBack())
        await wait(0.6)
        XCTAssertTrue(testView.scene is LevelSelectScene)
    }
    func testJeepGunnerTracksBothSidesAndFiresFromVisibleBarrel() throws {
        let jeep = Tank(at: 800)
        jeep.movingRight = false
        let targets = [CGPoint(x: 1400, y: 600), CGPoint(x: 200, y: 650)]
        for (index, target) in targets.enumerated() {
            for _ in 0..<120 { jeep.aim(at: target) }
            let tip = jeep.muzzlePoint(toward: target)
            let shot = try XCTUnwrap(jeep.fire(at: Double(index + 1) * 2, toward: target))
            XCTAssertEqual(shot.position.x, jeep.position.x + tip.x, accuracy: 0.001)
            XCTAssertEqual(shot.position.y, jeep.position.y + tip.y, accuracy: 0.001)
            let velocity = try XCTUnwrap(shot.physicsBody?.velocity)
            XCTAssertGreaterThan(velocity.dy, 0)
            XCTAssertEqual(velocity.dx > 0, target.x > jeep.position.x)
            let dx = target.x - shot.position.x, dy = target.y - shot.position.y
            let alignment = (velocity.dx * dx + velocity.dy * dy) / (hypot(velocity.dx, velocity.dy) * hypot(dx, dy))
            XCTAssertGreaterThan(alignment, 0.99)
            XCTAssertFalse(jeep.movingRight, "The gunner must turn independently of the driver")
        }
    }

    func testJeepAimIsConsistentAcrossFrameRates() throws {
        func aim(rate: Int) throws -> CGFloat {
            let jeep = Tank(at: 800)
            jeep.movingRight = false
            for _ in 0..<rate {
                jeep.update(deltaTime: 1 / Double(rate), helicopterPosition: CGPoint(x: 1200, y: 600))
            }
            return try XCTUnwrap(jeep.childNode(withName: "//jeepGun")).zRotation
        }
        XCTAssertEqual(try aim(rate: 30), try aim(rate: 120), accuracy: 0.01)
    }

    func testJeepSpawnLimitStaysAtMissionNumberAsDangerRises() throws {
        for level in 1...GameConfig.totalLevels {
            let scene = game(level)
            guard !scene.isSeaLevel else { continue }
            testView.isPaused = true
            for _ in 0..<10 {
                scene.difficultyManager.onBarracksOpened()
                scene.difficultyManager.onHostagesDelivered()
            }
            var time = 100.0
            func tickSpawn() {
                time += 20
                scene.lastTankSpawnTime = time - 20
                scene.lastJetSpawnTime = time
                scene.update(time)
            }
            let mix = scene.theme.enemies
            let jeepCap = mix.jeeps ?? level
            if level <= 10 { XCTAssertEqual(mix, EnemyMix(), "River missions keep the classic jeep rule") }
            for _ in 0..<(level + 5) { tickSpawn() }
            func jeeps() -> Int { scene.tanks.filter { $0.parent != nil && $0.health > 0 && $0.unit == .jeep }.count }
            XCTAssertEqual(jeeps(), jeepCap)
            XCTAssertEqual(scene.tanks.filter { $0.parent != nil && $0.health > 0 }.count,
                           jeepCap + mix.flakGuns + mix.missileTrucks)
            let removed = try XCTUnwrap(scene.tanks.first { $0.unit == .jeep })
            for _ in 0..<GameConfig.tankHealth { scene.damageEnemyVehicle(removed, byBomb: false) }
            let wreckPosition = removed.position
            tickSpawn()
            XCTAssertEqual(removed.position, wreckPosition, "Destroyed jeeps stop patrolling while fading out")
            XCTAssertEqual(jeeps(), jeepCap, "A replacement may spawn, but must stay within the active cap")
        }
    }

    func testPlayerJeepKillsCountOnceAndAppearOnDeathScreen() async throws {
        let scene = game(1)
        testView.isPaused = true
        XCTAssertEqual(scene.jeepsDestroyed, 0)
        let jeep = Tank(at: 2200)
        let secondJeep = Tank(at: 2700)
        let boat = Boat(at: 3200)
        let baseWreck = Tank(at: 3700)
        baseWreck.health = 0
        for vehicle in [jeep, secondJeep, boat, baseWreck] {
            scene.worldNode.addChild(vehicle); scene.tanks.append(vehicle)
        }
        func shoot(_ target: Tank) {
            scene.damageEnemyVehicle(target, byBomb: false)
        }
        func bomb(_ target: Tank) {
            scene.applyBombBlast(at: target.position)
        }
        shoot(jeep)
        XCTAssertEqual(scene.jeepsDestroyed, 0, "Nonfatal hits do not count")
        bomb(jeep)
        XCTAssertEqual(scene.jeepsDestroyed, 1)
        let scoreAfterKill = scene.score
        bomb(jeep)
        XCTAssertEqual(scene.jeepsDestroyed, 1, "Bombing a fading wreck must not count again")
        XCTAssertEqual(scene.score, scoreAfterKill)
        for _ in 0..<GameConfig.tankHealth { shoot(secondJeep) }
        XCTAssertEqual(scene.jeepsDestroyed, 2)
        for _ in 0..<GameConfig.boatHealth { shoot(boat) }
        bomb(baseWreck)
        XCTAssertEqual(scene.jeepsDestroyed, 2, "Ships and base-defense wrecks are not player jeep kills")

        scene.endGame(won: false)
        testView.isPaused = false
        await wait(5)
        let result = try XCTUnwrap(testView.scene as? GameOverScene)
        XCTAssertFalse(result.won)
        XCTAssertEqual(result.jeepsDestroyed, 2)
        XCTAssertTrue(result.children.compactMap { ($0 as? SKLabelNode)?.text }.contains("Jeeps Destroyed:  2"))
    }
    func testMenuBoardBriefingBackNavigation() async {
        let pilot = ProfileStore.shared.createProfile(name: "NAV TEST", avatar: "🚁")
        defer { ProfileStore.shared.delete(pilot) }
        let menu = MenuScene(size: GameConfig.sceneSize)
        testView.presentScene(menu)
        menu.menuSelect()
        await wait(1)
        let board = testView.scene as? LevelSelectScene
        XCTAssertNotNil(board)
        board?.menuSelect()
        await wait(1.4)
        let briefing = testView.scene as? MissionBriefingScene
        XCTAssertNotNil(briefing)
        XCTAssertTrue(briefing?.menuBack() == true)
        await wait(0.8)
        XCTAssertTrue(testView.scene is LevelSelectScene)
    }

    func testBriefingTextStaysInsidePanels() {
        for level in 1...GameConfig.totalLevels {
            let scene = MissionBriefingScene(size: GameConfig.sceneSize, level: level, previousRescued: 48)
            testView.presentScene(scene)
            for label in scene.children.compactMap({ $0 as? SKLabelNode }) {
                XCTAssertGreaterThanOrEqual(label.frame.minX, 0)
                XCTAssertLessThanOrEqual(label.frame.maxX, 1920)
                XCTAssertGreaterThanOrEqual(label.frame.minY, 0)
                XCTAssertLessThanOrEqual(label.frame.maxY, 1080)
            }
        }
    }

    // MARK: - Mekong Crossing

    func testNorthPassageIntroducesOneNewThreatAtATime() {
        let north = Array(CampaignMission.all[10...])
        XCTAssertEqual(north.count, 10)
        XCTAssertEqual(north.prefix(4).map(\.newThreat), ["ATTACK DRONES", "FLAK GUNS", "HEAVY BOMBERS", "MISSILE TRUCKS"])
        XCTAssertEqual(north[0].enemies.flakGuns + north[0].enemies.bombers + north[0].enemies.missileTrucks, 0)
        XCTAssertEqual(north[1].enemies.bombers + north[1].enemies.missileTrucks, 0)
        XCTAssertEqual(north[2].enemies.missileTrucks, 0)
        XCTAssertTrue(north.allSatisfy { $0.enemies.drones > 0 })
        XCTAssertEqual(north.filter { $0.terrain == .sea }.map(\.title), ["STILT VILLAGE", "BAY OF LANTERNS"])
        XCTAssertTrue(LevelTheme.theme(for: 20).heavyShips)
        XCTAssertFalse(LevelTheme.theme(for: 15).heavyShips)
        XCTAssertTrue(LevelTheme.theme(for: 10).heavyShips)
    }

    func testAirSpawnsFieldEveryAircraftTypeWithinCaps() {
        let scene = game(19)
        testView.isPaused = true
        scene.helicopter.position = CGPoint(x: 5000, y: 600)
        scene.helicopter.isInvulnerable = true
        let mix = scene.theme.enemies
        var time = 100.0
        for _ in 0..<12 {
            time += 30
            scene.lastTankSpawnTime = time; scene.lastJetSpawnTime = time - 30
            scene.update(time)
            // Park each arrival so slow or fast aircraft never leave the world mid-test.
            scene.jets.forEach { $0.flySpeed = 0 }
        }
        let drones = scene.jets.filter { $0 is Drone }.count
        let bombers = scene.jets.filter { $0 is Bomber }.count
        XCTAssertEqual(drones, mix.drones)
        XCTAssertEqual(bombers, mix.bombers)
        XCTAssertEqual(scene.jets.count - drones - bombers, mix.jets)
        XCTAssertTrue(scene.jets.filter { $0 is Drone }.allSatisfy {
            $0.position.x > GameConfig.baseX + GameConfig.baseAirDefenseRadius
        }, "Drones never appear inside the base's air defence umbrella")
    }

    func testDroneHoldsStationBesideHelicopterAndDiesToOneHit() {
        let drone = Drone(at: CGPoint(x: 5200, y: 700))
        let target = CGPoint(x: 4000, y: 500)
        drone.targetPosition = target
        var shots = 0
        for _ in 0..<600 {
            drone.update(deltaTime: 1.0 / 60)
            shots += drone.attack(target: target).count
        }
        XCTAssertEqual(drone.position.x, target.x + GameConfig.droneStandoff, accuracy: 5)
        XCTAssertEqual(drone.position.y, target.y, accuracy: 90, "It sits level with the chopper so forward guns can reach it")
        // In range after about 2.5 s, then one aimed shot every 1.7 s for the rest of the ten seconds.
        XCTAssertEqual(shots, 5)
        let landed = CGPoint(x: target.x, y: GameConfig.groundLevel + 25)
        drone.targetPosition = landed
        var groundShots = 0
        for _ in 0..<600 {
            drone.update(deltaTime: 1.0 / 60)
            groundShots += drone.attack(target: landed).count
        }
        XCTAssertEqual(groundShots, 0, "A landed chopper cannot shoot back, so drones hold fire")
        XCTAssertGreaterThan(drone.position.y, GameConfig.groundLevel + 150, "Drones stay clear of survivors on the ground")
        XCTAssertTrue(drone.takeDamage())
        drone.update(deltaTime: 1)
        XCTAssertTrue(drone.attack(target: target).isEmpty)
    }

    func testBomberTakesFourHitsAndOnlyBombsWhatIsBeneathIt() {
        let bomber = Bomber(flyingRight: true, atY: 800)
        bomber.position.x = 3000; bomber.flySpeed = 0
        XCTAssertTrue(bomber.attack(target: CGPoint(x: 4000, y: 400)).isEmpty, "Nothing below it")
        XCTAssertTrue(bomber.attack(target: CGPoint(x: 3000, y: 880)).isEmpty, "Never bombs upward")
        var bombs: [Bullet] = []
        for _ in 0..<120 {
            bomber.update(deltaTime: 1.0 / 60)
            bombs += bomber.attack(target: CGPoint(x: 3100, y: 400))
        }
        XCTAssertEqual(bombs.count, 4, "One bomb every half second")
        XCTAssertTrue(bombs.allSatisfy { ($0.physicsBody?.velocity.dy ?? 0) < 0 })
        for _ in 0..<(GameConfig.bomberHealth - 1) { XCTAssertFalse(bomber.takeDamage()) }
        XCTAssertTrue(bomber.takeDamage())
        XCTAssertFalse(bomber.takeDamage())
    }

    func testFlakHoldsFireOnLowHelicopterAndShellsBurstIntoFragments() throws {
        let scene = game(12)
        testView.isPaused = true
        let gun = FlakGun(at: 3000)
        scene.worldNode.addChild(gun)
        let high = CGPoint(x: 3300, y: 650)
        for _ in 0..<120 { gun.update(deltaTime: 1.0 / 60, helicopterPosition: high) }
        XCTAssertEqual(gun.position.x, 3000, "Emplacements never move")
        XCTAssertNil(gun.fire(at: 10, toward: CGPoint(x: 3300, y: GameConfig.groundLevel + 40)), "A landing chopper is safe")
        XCTAssertNil(gun.fire(at: 10, toward: CGPoint(x: 3000 + GameConfig.flakRange + 200, y: 650)), "Out of range")
        let shell = try XCTUnwrap(gun.fire(at: 10, toward: high) as? FlakShell)
        XCTAssertNil(gun.fire(at: 11, toward: high), "Reloading")
        XCTAssertEqual(shell.fuse, Double(hypot(high.x - shell.position.x, high.y - shell.position.y) / GameConfig.flakShellSpeed), accuracy: 0.05)
        scene.worldNode.addChild(shell)
        let fragments = shell.burst()
        XCTAssertEqual(fragments.count, GameConfig.flakFragments)
        XCTAssertNil(shell.parent)
        XCTAssertTrue(fragments.allSatisfy { $0.owner == .enemy && $0.parent === scene.worldNode })
        let headings = Set(fragments.map { Int((atan2($0.physicsBody!.velocity.dy, $0.physicsBody!.velocity.dx) * 100).rounded()) })
        XCTAssertEqual(headings.count, GameConfig.flakFragments, "Fragments spread in a ring")
        for _ in 0..<(GameConfig.flakHealth - 1) { XCTAssertFalse(gun.takeDamage()) }
        XCTAssertTrue(gun.takeDamage())
    }

    func testHomingMissileTurnsTowardTargetAtLimitedRate() throws {
        let truck = MissileTruck(at: 3000)
        truck.movingRight = false
        let target = CGPoint(x: 3500, y: 600)
        for _ in 0..<180 { truck.aim(at: target) }
        XCTAssertNil(truck.fire(at: 10, toward: CGPoint(x: 3500, y: GameConfig.groundLevel + 30)))
        let missile = try XCTUnwrap(truck.fire(at: 10, toward: target) as? HomingMissile)
        XCTAssertNil(truck.fire(at: 12, toward: target), "One rocket per reload")
        let launch = try XCTUnwrap(missile.physicsBody?.velocity)
        XCTAssertGreaterThan(launch.dx, 0); XCTAssertGreaterThan(launch.dy, 0)
        XCTAssertGreaterThan(missile.position.x, truck.position.x, "Leaves from the rack, on the side it aims")

        // Target directly behind: the rocket swings round, but no faster than its turn rate.
        missile.targetProvider = { CGPoint(x: missile.position.x - 800, y: missile.position.y) }
        let before = atan2(launch.dy, launch.dx)
        missile.steer(deltaTime: 0.1)
        let after = atan2(missile.physicsBody!.velocity.dy, missile.physicsBody!.velocity.dx)
        XCTAssertEqual(abs(after - before), GameConfig.homingMissileTurnRate * 0.1, accuracy: 0.001)
        for _ in 0..<100 { missile.steer(deltaTime: 0.05) }
        XCTAssertLessThan(missile.physicsBody!.velocity.dx, -GameConfig.homingMissileSpeed * 0.99)
        XCTAssertEqual(hypot(missile.physicsBody!.velocity.dx, missile.physicsBody!.velocity.dy), GameConfig.homingMissileSpeed, accuracy: 0.5)
        XCTAssertLessThan(GameConfig.homingMissileSpeed, GameConfig.helicopterSpeed, "Flying away always outruns it")
        missile.targetProvider = { nil }
        let straight = missile.physicsBody!.velocity
        missile.steer(deltaTime: 0.1)
        XCTAssertEqual(missile.physicsBody!.velocity.dx, straight.dx, accuracy: 0.01)
    }

    func testNewGroundUnitsScoreButAreNotJeepKills() {
        let scene = game(14)
        testView.isPaused = true
        let gun = FlakGun(at: 3000), truck = MissileTruck(at: 3600)
        for unit in [gun, truck] as [Tank] { scene.worldNode.addChild(unit); scene.tanks.append(unit) }
        for _ in 0..<GameConfig.flakHealth { scene.damageEnemyVehicle(gun, byBomb: false) }
        for _ in 0..<GameConfig.missileTruckHealth { scene.damageEnemyVehicle(truck, byBomb: false) }
        XCTAssertEqual(scene.score, GameConfig.scorePerTankKill * 2)
        XCTAssertEqual(scene.jeepsDestroyed, 0)
        XCTAssertEqual(gun.physicsBody?.categoryBitMask, PhysicsCategory.none)
    }

    func testMissionBoardAndCollectionPageBetweenChapters() async throws {
        let store = ProfileStore.shared
        let original = store.current
        var pilot = store.createProfile(name: "CHAPTER TEST", avatar: "🚁")
        pilot.completedLevels = Set(1...12); store.replace(pilot)
        defer { store.delete(pilot); if let original { store.select(original) } }
        let board = LevelSelectScene(size: GameConfig.sceneSize)
        testView.presentScene(board)
        func visibleCards() -> [String] {
            board.children.filter { !$0.isHidden }.flatMap { $0.children }.compactMap { ($0 as? SKLabelNode)?.text }.filter { $0.hasPrefix("SORTIE") }
        }
        let chapter = try XCTUnwrap(board.childNode(withName: "chapterLabel") as? SKLabelNode)
        XCTAssertTrue(chapter.text?.contains("MEKONG CROSSING") == true, "Opens on the page holding the next sortie (13)")
        XCTAssertEqual(visibleCards().count, 10)
        XCTAssertTrue(visibleCards().contains("SORTIE 13")); XCTAssertFalse(visibleCards().contains("SORTIE 03"))
        board.menuNavigate(.left); board.menuNavigate(.left); board.menuNavigate(.left)
        XCTAssertTrue(chapter.text?.contains("RIVER OF HOPE") == true, "Moving left past the first column turns back a chapter")
        XCTAssertTrue(visibleCards().contains("SORTIE 05")); XCTAssertFalse(visibleCards().contains("SORTIE 13"))
        board.menuNavigate(.right)
        XCTAssertTrue(chapter.text?.contains("MEKONG CROSSING") == true)
        board.menuNavigate(.down); board.menuNavigate(.down); board.menuSelect()
        await wait(0.6)
        let collection = try XCTUnwrap(testView.scene as? MusicCollectionScene)
        XCTAssertEqual(collection.children.filter { $0.name?.hasPrefix("musicTrack") == true }.count, GameConfig.totalLevels)
        func shown() -> [String] { collection.children.filter { $0.name?.hasPrefix("musicTrack") == true && !$0.isHidden }.compactMap(\.name) }
        XCTAssertEqual(shown().count, 10)
        while collection.selectedIndex % 5 < 4 { collection.menuNavigate(.right) }
        let wasFirstPage = collection.selectedIndex < 10
        collection.menuNavigate(wasFirstPage ? .right : .left)
        if !wasFirstPage { XCTAssertEqual(collection.selectedIndex, 3) } else { XCTAssertEqual(collection.selectedIndex, 10) }
        XCTAssertEqual(shown().count, 10)
        collection.menuNavigate(wasFirstPage ? .left : .right)
        let thirteenth = collection.childNode(withName: "musicTrack12/trackTitle") as? SKLabelNode
        XCTAssertEqual(thirteenth?.text, "Money for Nothing")
        XCTAssertEqual((collection.childNode(withName: "musicTrack13/trackTitle") as? SKLabelNode)?.text, "UNREVEALED")
    }

    func testPilotNamedAKUnlocksEverythingAndCannotBeShotDown() throws {
        let store = ProfileStore.shared
        let original = store.current
        let music = MusicManager.shared
        let regular = store.createProfile(name: "AKIRA", avatar: "🚁")
        XCTAssertFalse(regular.isCheatPilot)
        XCTAssertEqual(regular.highestUnlockedLevel, 1)
        let cheat = store.createProfile(name: " Ak ", avatar: "🚁")
        defer { store.delete(cheat); store.delete(regular); if let original { store.select(original) } }
        XCTAssertTrue(cheat.isCheatPilot, "The name matches whatever its case or padding")
        XCTAssertTrue(cheat.isUnlocked(GameConfig.totalLevels))
        music.synchronizeProgress()
        XCTAssertEqual(music.availableTracks.count, GameConfig.totalLevels)

        let scene = game(15)
        testView.isPaused = true
        XCTAssertTrue(scene.godMode)
        for _ in 0..<10 {
            let shot = Bullet(owner: .enemy, direction: CGVector(dx: 1, dy: 0), speed: 300)
            scene.worldNode.addChild(shot)
            scene.handleEnemyBulletHitHelicopter(bullet: shot)
            XCTAssertNil(shot.parent, "The round is still absorbed")
        }
        XCTAssertEqual(scene.helicopter.health, scene.helicopter.maxHealth)
        XCTAssertEqual(scene.lives, GameConfig.playerLives)
        scene.helicopter.state = .flying
        scene.helicopter.position = CGPoint(x: 1600, y: GameConfig.groundLevel + 10)   // open water
        scene.update(100); scene.update(100.02)
        XCTAssertEqual(scene.lives, GameConfig.playerLives, "No ditching either")
        XCTAssertNotEqual(scene.helicopter.state, .destroyed)

        store.select(regular)
        XCTAssertFalse(game(1).godMode)
    }
}
