import SpriteKit

// MARK: - Level Theme

/// Visual palette and atmosphere for one level. Themes cycle as the player advances.
struct LevelTheme {

    enum Celestial {
        case sun, moon, none
    }

    enum Foliage {
        case trees, pines, none
    }

    enum Terrain {
        /// Solid ground everywhere: tanks, barracks, an airfield base.
        case land
        /// Open water with an aircraft carrier and islands; gunboats replace tanks.
        case sea
    }

    let name: String
    let skyTop: UIColor
    let skyMid: UIColor
    let skyHorizon: UIColor
    let farMountain: UIColor
    let nearMountain: UIColor
    let ground: UIColor
    let groundDetail: UIColor
    let dirt: UIColor
    let cloudColor: UIColor
    let hasStars: Bool
    let celestial: Celestial
    let celestialColor: UIColor
    /// Normalized position of the sun/moon in screen space (0...1).
    let celestialPosition: CGPoint
    enum Weather {
        case clear
        /// Rain streaks and periodic lightning over the whole screen.
        case storm
        case sandstorm
        /// Clear night air with drifting points of light.
        case fireflies
    }

    let foliage: Foliage
    let foliageColor: UIColor
    var terrain: Terrain = .land
    var weather: Weather = .clear
    /// Sea levels only: spawn turreted warships alongside the gunboats.
    var heavyShips: Bool = false
    var environment: CampaignMission.Environment = .river

    // MARK: Catalogue

    var artwork: String = "campaign_jungle"
    var tint: UIColor = .white
    var tintAmount: CGFloat = 0

    /// Caps for each enemy type on this level.
    var enemies = EnemyMix()
    /// Parallax foreground sprite, or nil for open ground.
    var foregroundSprite: String? = nil

    private struct Palette {
        let ground: UIColor, detail: UIColor, dirt: UIColor
        init(_ groundHex: UInt32, _ detailHex: UInt32, _ dirtHex: UInt32) {
            func color(_ hex: UInt32) -> UIColor {
                UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                        blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
            }
            ground = color(groundHex); detail = color(detailHex); dirt = color(dirtHex)
        }
    }

    private static func palette(for mission: CampaignMission) -> Palette {
        let sea = mission.terrain == .sea
        switch mission.environment {
        case .desert, .beach: return sea ? Palette(0x1F383B, 0x5C7870, 0x9C7A4F) : Palette(0x7A613D, 0xA6875C, 0x9C7A4F)
        case .city: return Palette(0x363330, 0x57524A, 0x61594D)
        case .village: return Palette(0x4A3B26, 0x3D4526, 0x4F452B)
        case .river: return sea ? Palette(0x1F383B, 0x5C7870, 0x4F452B) : Palette(0x2E331C, 0x3D4526, 0x4F452B)
        case .paddy: return mission.night ? Palette(0x163A3C, 0x9FD0D6, 0x1F4F45) : Palette(0x4F8A35, 0xDFF0D6, 0x6FA046)
        case .temple: return mission.backgroundVariant == 1 ? Palette(0x7A4A2C, 0xA36A3C, 0x5C3A22) : Palette(0x3A1C2C, 0x8A4A3A, 0x2A1420)
        case .delta: return sea ? Palette(0x5C5B42, 0xB7B497, 0x7A7858) : Palette(0x0F2A2A, 0x1F4B49, 0x18393A)
        case .highlands: return mission.storm ? Palette(0x24402A, 0x3F5A3A, 0x1C2A20) : Palette(0x4F8A3A, 0x7AA850, 0x3F6A2C)
        case .coast: return sea ? Palette(0x0A1A30, 0x3F6A94, 0x1F4064) : Palette(0xC99A5C, 0xE6C68A, 0xA87A44)
        }
    }

    private static func weather(for mission: CampaignMission) -> Weather {
        if mission.storm { return mission.environment == .desert ? .sandstorm : .storm }
        switch mission.environment {
        case .desert: return .sandstorm
        case .paddy, .delta: return mission.night ? .fireflies : .clear
        default: return .clear
        }
    }

    private static func foreground(for mission: CampaignMission) -> (foliage: Foliage, sprite: String?) {
        guard mission.terrain == .land else { return (.none, nil) }
        switch mission.environment {
        case .desert, .beach, .city: return (.none, nil)
        case .river, .village: return (.trees, "campaign_palms")
        case .paddy, .coast: return (.trees, "campaign_palms")
        case .temple, .delta, .highlands: return (.trees, "scenery_\(mission.environment.rawValue)")
        }
    }

    static let all: [LevelTheme] = CampaignMission.all.enumerated().map { index, mission in
        let palette = palette(for: mission)
        let foreground = foreground(for: mission)
        return LevelTheme(
            name: mission.title,
            skyTop: CampaignStyle.ink, skyMid: CampaignStyle.olive, skyHorizon: CampaignStyle.paper,
            farMountain: CampaignStyle.olive, nearMountain: CampaignStyle.ink,
            ground: palette.ground, groundDetail: palette.detail, dirt: palette.dirt,
            cloudColor: .gray, hasStars: mission.night, celestial: .none, celestialColor: .clear,
            celestialPosition: .zero, foliage: foreground.foliage, foliageColor: CampaignStyle.olive,
            terrain: mission.terrain,
            weather: weather(for: mission),
            // Each chapter's finale fields warships alongside the gunboats.
            heavyShips: mission.terrain == .sea && (index + 1) % CampaignMission.chapterLength == 0,
            environment: mission.environment,
            artwork: mission.artwork,
            tint: .white, tintAmount: 0,
            enemies: mission.enemies, foregroundSprite: foreground.sprite)
    }
    static let levelOrder = Array(all.indices)
    static func theme(for level: Int) -> LevelTheme { all[max(0, min(all.count - 1, level - 1))] }

}

// MARK: - Seeded RNG

/// Small deterministic generator so a level's skyline looks the same every time it is played.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &* 0x9E3779B97F4A7C15 | 1
    }

    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}

// MARK: - Background Node

/// Screen-fixed parallax backdrop. Add it as a child of the camera (or, for menus, of the scene
/// at the scene's centre) and call `update(cameraX:)` every frame.
class BackgroundNode: SKNode {

    private struct Layer {
        let node: SKNode
        let factor: CGFloat
    }

    private let theme: LevelTheme
    private let sceneSize: CGSize
    private let worldWidth: CGFloat
    private var layers: [Layer] = []

    init(theme: LevelTheme, sceneSize: CGSize, worldWidth: CGFloat, seed: UInt64) {
        self.theme = theme
        self.sceneSize = sceneSize
        self.worldWidth = worldWidth
        super.init()

        var rng = SeededGenerator(seed: seed)

        buildCampaignLandscape(rng: &rng)
        if theme.weather == .storm {
            buildRain(rng: &rng)
            startLightning()
        } else if theme.weather == .sandstorm {
            buildDust()
        } else if theme.weather == .fireflies {
            buildDrift(name: "fireflies", color: UIColor(red: 0.9, green: 1, blue: 0.55, alpha: 1), birthRate: 5, lifetime: 8, fallSpeed: -8, wind: 14, scale: 0.9, alpha: 0.9, additive: true, lowBand: true)
        }

        update(cameraX: sceneSize.width / 2)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildCampaignLandscape(rng: inout SeededGenerator) {
        let distant = makeLayer(factor: 0.12, zPosition: -90)
        distant.name = "landscape"
        // Every tile shares the same texture; only the current mission's panorama is used.
        let landscapeTexture = SKTexture(imageNamed: theme.artwork)
        let tileWidth = sceneSize.width
        let count = Int(ceil(layerWidth(for: 0.12) / tileWidth)) + 1
        for i in 0..<count {
            let tile = SKSpriteNode(texture: landscapeTexture)
            tile.size = sceneSize
            tile.position = CGPoint(x: CGFloat(i) * tileWidth + tileWidth / 2, y: sceneSize.height / 2)
            // Mirrored joins share exactly the same edge pixels, eliminating visible seams.
            tile.xScale = i.isMultiple(of: 2) ? 1 : -1
            tile.color = theme.tint; tile.colorBlendFactor = theme.tintAmount
            distant.addChild(tile)
        }
        let foliage = makeLayer(factor: 0.48, zPosition: -55)
        foliage.name = "foregroundFoliage"
        let sparse = theme.environment == .village || theme.environment == .temple || theme.environment == .paddy || theme.environment == .coast
        let spacing: CGFloat = sparse ? 600 : (theme.environment == .river ? 280 : 400)
        let sprite = theme.foregroundSprite
        let treeCount = theme.terrain == .sea || sprite == nil ? 0 : Int(layerWidth(for: 0.48) / spacing)
        let foregroundTexture = SKTexture(imageNamed: sprite ?? "campaign_palms")
        for i in 0..<treeCount {
            let tree = SKSpriteNode(texture: foregroundTexture)
            let height = CGFloat.random(in: theme.environment == .village ? 90...145 : (theme.environment == .temple ? 120...190 : 145...260), using: &rng)
            tree.size = CGSize(width: height * 0.67, height: height)
            tree.anchorPoint = CGPoint(x: 0.5, y: 0)
            tree.position = CGPoint(x: CGFloat(i) * spacing + CGFloat.random(in: 0...120, using: &rng), y: GameConfig.groundLevel - 12)
            tree.color = theme.tint; tree.colorBlendFactor = max(0.12, theme.tintAmount)
            if sprite != "campaign_palms" || theme.environment == .paddy {
                // Painted for daylight: sink them into night, dusk and storm scenes.
                if theme.artwork.hasSuffix("temple_2") {
                    tree.color = UIColor(red: 0.12, green: 0.06, blue: 0.10, alpha: 1); tree.colorBlendFactor = 0.7
                } else if theme.hasStars {
                    tree.color = UIColor(red: 0.02, green: 0.07, blue: 0.11, alpha: 1); tree.colorBlendFactor = 0.62
                } else if theme.weather == .storm {
                    tree.color = UIColor(red: 0.05, green: 0.08, blue: 0.07, alpha: 1); tree.colorBlendFactor = 0.5
                }
            }
            if theme.terrain == .sea { tree.alpha = 0.45; tree.setScale(0.65) }
            foliage.addChild(tree)
        }
        // Low drifting mist adds motion without obscuring the flight corridor.
        let haze: UIColor
        switch theme.environment {
        case .desert: haze = UIColor(red: 0.72, green: 0.48, blue: 0.25, alpha: 0.12)
        case .delta, .highlands, .paddy: haze = UIColor(red: 0.8, green: 0.88, blue: 0.78, alpha: 0.2)
        default: haze = UIColor(white: 0.7, alpha: 0.09)
        }
        let mist = SKSpriteNode(texture: Self.gradientTexture(colors: [.clear, haze, .clear], locations: [0, 0.5, 1], height: 64), size: CGSize(width: sceneSize.width, height: 240))
        mist.position = CGPoint(x: 0, y: -sceneSize.height / 2 + 245); mist.zPosition = -40
        addChild(mist)
        mist.run(.repeatForever(.sequence([.fadeAlpha(to: 0.35, duration: 6), .fadeAlpha(to: 1, duration: 6)])))
    }

    // MARK: Per-frame

    /// Positions each parallax layer for the given camera centre x (world coordinates).
    func update(cameraX: CGFloat) {
        let scrolled = cameraX - sceneSize.width / 2
        for layer in layers {
            layer.node.position.x = -sceneSize.width / 2 - scrolled * layer.factor
        }
    }

    /// Width of content a layer must cover to never expose an edge while scrolling.
    private func layerWidth(for factor: CGFloat) -> CGFloat {
        return (worldWidth - sceneSize.width) * factor + sceneSize.width + 40
    }

    private func makeLayer(factor: CGFloat, zPosition: CGFloat) -> SKNode {
        let node = SKNode()
        node.zPosition = zPosition
        node.position = CGPoint(x: -sceneSize.width / 2, y: -sceneSize.height / 2)
        addChild(node)
        layers.append(Layer(node: node, factor: factor))
        return node
    }

    // MARK: Sky

    private func buildSky() {
        let texture = BackgroundNode.gradientTexture(
            colors: [theme.skyHorizon, theme.skyMid, theme.skyTop],
            locations: [0.0, 0.45, 1.0],
            height: 256
        )
        let sky = SKSpriteNode(texture: texture, size: sceneSize)
        sky.zPosition = -100
        addChild(sky)
    }

    private func buildHorizonHaze() {
        let haze = SKSpriteNode(
            texture: BackgroundNode.gradientTexture(
                colors: [theme.skyHorizon.withAlphaComponent(0.55), theme.skyHorizon.withAlphaComponent(0.0)],
                locations: [0.0, 1.0],
                height: 64
            ),
            size: CGSize(width: sceneSize.width, height: 140)
        )
        haze.anchorPoint = CGPoint(x: 0.5, y: 0)
        haze.position = CGPoint(x: 0, y: -sceneSize.height / 2 + GameConfig.groundLevel)
        haze.zPosition = -55
        addChild(haze)
    }

    // MARK: Stars

    private func buildStars(rng: inout SeededGenerator) {
        let layer = makeLayer(factor: 0.03, zPosition: -95)
        let width = layerWidth(for: 0.03)
        for i in 0..<140 {
            let star = SKShapeNode(circleOfRadius: CGFloat.random(in: 0.6...2.0, using: &rng))
            star.fillColor = .white
            star.strokeColor = .clear
            star.position = CGPoint(
                x: CGFloat.random(in: 0...width, using: &rng),
                y: CGFloat.random(in: sceneSize.height * 0.35...sceneSize.height, using: &rng)
            )
            star.alpha = CGFloat.random(in: 0.25...0.9, using: &rng)
            layer.addChild(star)

            if i % 4 == 0 {
                let duration = Double.random(in: 1.5...4.0, using: &rng)
                star.run(SKAction.repeatForever(SKAction.sequence([
                    SKAction.fadeAlpha(to: 0.1, duration: duration),
                    SKAction.fadeAlpha(to: 0.9, duration: duration)
                ])))
            }
        }
    }

    // MARK: Sun / Moon

    private func buildCelestial() {
        guard theme.celestial != .none else { return }

        let layer = makeLayer(factor: 0.02, zPosition: -90)
        let x = sceneSize.width * theme.celestialPosition.x + (worldWidth - sceneSize.width) * 0.02 / 2
        let y = sceneSize.height * theme.celestialPosition.y
        let body = SKNode()
        body.position = CGPoint(x: x, y: y)
        layer.addChild(body)

        switch theme.celestial {
        case .sun:
            let glow = SKSpriteNode(
                texture: BackgroundNode.radialGlowTexture(color: theme.celestialColor, diameter: 256),
                size: CGSize(width: 520, height: 520)
            )
            glow.alpha = 0.55
            glow.blendMode = .add
            body.addChild(glow)
            let disc = SKShapeNode(circleOfRadius: 52)
            disc.fillColor = theme.celestialColor
            disc.strokeColor = .clear
            body.addChild(disc)

        case .moon:
            let glow = SKSpriteNode(
                texture: BackgroundNode.radialGlowTexture(color: theme.celestialColor, diameter: 256),
                size: CGSize(width: 300, height: 300)
            )
            glow.alpha = 0.22
            body.addChild(glow)
            let disc = SKShapeNode(circleOfRadius: 46)
            disc.fillColor = theme.celestialColor
            disc.strokeColor = .clear
            body.addChild(disc)
            for (dx, dy, r) in [(-14.0, 10.0, 9.0), (12.0, -6.0, 6.0), (4.0, 20.0, 4.0), (-6.0, -18.0, 5.0)] {
                let crater = SKShapeNode(circleOfRadius: CGFloat(r))
                crater.fillColor = UIColor(white: 0.75, alpha: 0.35)
                crater.strokeColor = .clear
                crater.position = CGPoint(x: dx, y: dy)
                disc.addChild(crater)
            }

        case .none:
            break
        }
    }

    // MARK: Clouds

    private func buildClouds(rng: inout SeededGenerator) {
        let factor: CGFloat = 0.2
        let layer = makeLayer(factor: factor, zPosition: -85)
        let width = layerWidth(for: factor)
        let count = Int(width / 420)

        for _ in 0..<count {
            let cloud = SKNode()
            let puffCount = Int.random(in: 3...5, using: &rng)
            for i in 0..<puffCount {
                let w = CGFloat.random(in: 90...200, using: &rng)
                let h = CGFloat.random(in: 30...60, using: &rng)
                let puff = SKShapeNode(ellipseOf: CGSize(width: w, height: h))
                puff.fillColor = theme.cloudColor
                puff.strokeColor = .clear
                puff.position = CGPoint(
                    x: CGFloat(i) * 55 - CGFloat(puffCount) * 25,
                    y: CGFloat.random(in: -12...14, using: &rng)
                )
                cloud.addChild(puff)
            }
            cloud.position = CGPoint(
                x: CGFloat.random(in: 0...width, using: &rng),
                y: CGFloat.random(in: sceneSize.height * 0.5...sceneSize.height * 0.9, using: &rng)
            )
            cloud.setScale(CGFloat.random(in: 0.7...1.3, using: &rng))
            layer.addChild(cloud)

            let drift = CGFloat.random(in: 40...120, using: &rng)
            let duration = Double.random(in: 25...50, using: &rng)
            cloud.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.moveBy(x: drift, y: 0, duration: duration),
                SKAction.moveBy(x: -drift, y: 0, duration: duration)
            ])))
        }
    }

    // MARK: Mountains

    private enum RidgeStyle {
        case peaks, hills
    }

    private func buildMountainRange(
        factor: CGFloat,
        zPosition: CGFloat,
        color: UIColor,
        minHeight: CGFloat,
        maxHeight: CGFloat,
        segment: ClosedRange<CGFloat>,
        style: RidgeStyle,
        rng: inout SeededGenerator
    ) {
        let layer = makeLayer(factor: factor, zPosition: zPosition)
        let width = layerWidth(for: factor)
        let baseY = GameConfig.groundLevel - 4

        // Ridge line as a list of points; heights are smoothed so the skyline undulates.
        var points: [CGPoint] = []
        var x: CGFloat = -40
        var height = CGFloat.random(in: minHeight...maxHeight, using: &rng)
        points.append(CGPoint(x: x, y: baseY + height))
        while x < width + 40 {
            x += CGFloat.random(in: segment, using: &rng)
            let target = CGFloat.random(in: minHeight...maxHeight, using: &rng)
            height = height * 0.4 + target * 0.6
            points.append(CGPoint(x: x, y: baseY + height))
        }

        let path = CGMutablePath()
        path.move(to: CGPoint(x: points[0].x, y: 0))
        path.addLine(to: points[0])

        switch style {
        case .peaks:
            // Straight facets with a couple of jittered sub-points per span so no two slopes match.
            for i in 1..<points.count {
                let a = points[i - 1], b = points[i]
                let subdivisions = Int.random(in: 1...3, using: &rng)
                for s in 1..<max(2, subdivisions + 1) {
                    let t = CGFloat(s) / CGFloat(subdivisions + 1)
                    let jitter = CGFloat.random(in: -28...28, using: &rng)
                    path.addLine(to: CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t + jitter))
                }
                path.addLine(to: b)
            }
        case .hills:
            // Quadratic curves through midpoints give smooth rolling hills.
            for i in 1..<points.count {
                let a = points[i - 1], b = points[i]
                let mid = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                path.addQuadCurve(to: mid, control: CGPoint(x: (a.x + mid.x) / 2, y: a.y))
                path.addQuadCurve(to: b, control: CGPoint(x: (mid.x + b.x) / 2, y: b.y))
            }
        }

        path.addLine(to: CGPoint(x: points[points.count - 1].x, y: 0))
        path.closeSubpath()

        let range = SKShapeNode(path: path)
        range.fillColor = color
        range.strokeColor = .clear
        range.isAntialiased = true
        layer.addChild(range)
    }

    // MARK: Foliage

    private func buildFoliage(factor: CGFloat, zPosition: CGFloat, rng: inout SeededGenerator) {
        guard theme.foliage != .none else { return }

        let layer = makeLayer(factor: factor, zPosition: zPosition)
        let width = layerWidth(for: factor)
        let baseY = GameConfig.groundLevel - 2
        let path = CGMutablePath()

        var x: CGFloat = 0
        while x < width {
            let gap = CGFloat.random(in: 40...140, using: &rng)
            x += gap
            switch theme.foliage {
            case .trees:
                let trunkH = CGFloat.random(in: 14...30, using: &rng)
                let crownR = CGFloat.random(in: 18...34, using: &rng)
                path.addRect(CGRect(x: x - 3, y: baseY, width: 6, height: trunkH))
                path.addEllipse(in: CGRect(x: x - crownR, y: baseY + trunkH - 6, width: crownR * 2, height: crownR * 1.5))
                // Second, offset crown breaks the lollipop silhouette.
                let sideR = crownR * CGFloat.random(in: 0.55...0.8, using: &rng)
                let side = CGFloat.random(in: -crownR * 0.7...crownR * 0.7, using: &rng)
                path.addEllipse(in: CGRect(x: x + side - sideR, y: baseY + trunkH + crownR * 0.5, width: sideR * 2, height: sideR * 1.6))
            case .pines:
                let h = CGFloat.random(in: 40...90, using: &rng)
                let w = h * 0.45
                path.move(to: CGPoint(x: x - w, y: baseY))
                path.addLine(to: CGPoint(x: x, y: baseY + h))
                path.addLine(to: CGPoint(x: x + w, y: baseY))
                path.closeSubpath()
                path.addRect(CGRect(x: x - 3, y: baseY - 4, width: 6, height: 6))
            case .none:
                break
            }
        }

        let shapes = SKShapeNode(path: path)
        shapes.fillColor = theme.foliageColor
        shapes.strokeColor = .clear
        layer.addChild(shapes)
    }

    // MARK: Storm

    /// Windblown grit stays in one particle batch, with about 60 live particles.
    private func buildDust() {
        let dust = SKEmitterNode()
        dust.name = "sandstorm"
        dust.zPosition = -40
        dust.particleTexture = Self.rainTexture
        dust.particleBirthRate = 24
        dust.particleLifetime = 2.5
        dust.particlePositionRange = CGVector(dx: sceneSize.width + 100, dy: sceneSize.height)
        dust.emissionAngle = 0.05
        dust.emissionAngleRange = 0.08
        dust.particleSpeed = 280
        dust.particleSpeedRange = 100
        dust.particleRotation = -.pi / 2 + 0.05
        dust.particleScale = 0.6
        dust.particleScaleRange = 0.4
        dust.particleColor = UIColor(red: 0.84, green: 0.64, blue: 0.38, alpha: 1)
        dust.particleColorBlendFactor = 1
        dust.particleAlpha = 0.14
        dust.particleAlphaSpeed = -0.055
        dust.advanceSimulationTime(2.5)
        addChild(dust)
    }

    /// Slow drifting particles (fireflies): one emitter each.
    private func buildDrift(name: String, color: UIColor, birthRate: CGFloat, lifetime: CGFloat, fallSpeed: CGFloat,
                            wind: CGFloat, scale: CGFloat, alpha: CGFloat, additive: Bool = false, lowBand: Bool = false) {
        let drift = SKEmitterNode()
        drift.name = name
        drift.zPosition = -41
        drift.particleTexture = Self.flakeTexture
        drift.particleBirthRate = birthRate
        drift.particleLifetime = lifetime
        drift.particleLifetimeRange = lifetime * 0.3
        let rising = fallSpeed < 0
        if lowBand {
            drift.position = CGPoint(x: 0, y: -sceneSize.height * 0.18)
            drift.particlePositionRange = CGVector(dx: sceneSize.width, dy: sceneSize.height * 0.4)
        } else {
            drift.position = CGPoint(x: 0, y: rising ? -sceneSize.height / 2 + GameConfig.groundLevel : sceneSize.height / 2 + 20)
            drift.particlePositionRange = CGVector(dx: sceneSize.width + 400, dy: 0)
        }
        drift.emissionAngle = atan2(-fallSpeed, wind)
        drift.emissionAngleRange = 0.5
        drift.particleSpeed = hypot(fallSpeed, wind)
        drift.particleSpeedRange = drift.particleSpeed * 0.4
        drift.particleScale = scale
        drift.particleScaleRange = scale * 0.6
        drift.particleColor = color
        drift.particleColorBlendFactor = 1
        drift.particleAlpha = alpha
        drift.particleAlphaRange = alpha * 0.4
        drift.particleAlphaSpeed = -alpha / lifetime * 0.7
        if additive { drift.particleBlendMode = .add }
        drift.advanceSimulationTime(TimeInterval(lifetime))
        addChild(drift)
    }

    private static let flakeTexture: SKTexture = radialGlowTexture(color: .white, diameter: 12)

    /// A single particle batch replaces 140 independently animated rain nodes.
    private func buildRain(rng: inout SeededGenerator) {
        let rain = SKEmitterNode()
        rain.name = "rain"
        rain.zPosition = -52
        rain.position = CGPoint(x: 130, y: sceneSize.height / 2 + 35)
        rain.particleTexture = Self.rainTexture
        rain.particleBirthRate = 180
        rain.particleLifetime = (sceneSize.height + 100) / 1500
        rain.particlePositionRange = CGVector(dx: sceneSize.width + 300, dy: 0)
        rain.emissionAngle = -.pi / 2 - 0.22
        rain.particleSpeed = 1540
        rain.particleSpeedRange = 180
        rain.particleRotation = 0.22
        rain.particleAlpha = 0.29
        rain.particleAlphaRange = 0.2
        rain.particleScale = 1
        rain.particleScaleRange = 0.35
        rain.advanceSimulationTime(rain.particleLifetime)
        addChild(rain)
    }

    private static let rainTexture: SKTexture = {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 24), format: format).image { context in
            UIColor(red: 0.75, green: 0.82, blue: 0.95, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 24))
        }
        return SKTexture(image: image)
    }()

    /// Random lightning: a whole-screen flash plus a forked bolt from the cloud base to the
    /// horizon, repeating at irregular intervals for as long as the backdrop exists.
    private func startLightning() {
        let flash = SKSpriteNode(color: UIColor(red: 0.92, green: 0.95, blue: 1.0, alpha: 1.0), size: sceneSize)
        flash.zPosition = 500          // over the world, under the HUD
        flash.alpha = 0
        flash.blendMode = .add
        addChild(flash)

        let cycle = SKAction.sequence([
            SKAction.wait(forDuration: 4.0, withRange: 6.0),
            SKAction.run { [weak self, weak flash] in
                guard let self, let flash else { return }
                self.strikeLightning(flash: flash)
            }
        ])
        run(SKAction.repeatForever(cycle), withKey: "lightning")
    }

    private func strikeLightning(flash: SKSpriteNode) {
        // Flicker: two or three pulses of decreasing strength.
        let pulses = Int.random(in: 2...3)
        var flicker: [SKAction] = []
        for i in 0..<pulses {
            let strength = 0.42 / CGFloat(i + 1)
            flicker.append(SKAction.fadeAlpha(to: strength, duration: 0.03))
            flicker.append(SKAction.fadeAlpha(to: 0.0, duration: 0.09))
            flicker.append(SKAction.wait(forDuration: Double.random(in: 0.04...0.1)))
        }
        flash.run(SKAction.sequence(flicker))

        // Bolt: jagged main channel with a couple of side forks, drawn in screen space.
        let bolt = SKNode()
        bolt.zPosition = -82           // in front of the clouds, behind the distant islands
        bolt.position = CGPoint(x: -sceneSize.width / 2, y: -sceneSize.height / 2)
        addChild(bolt)

        let startX = CGFloat.random(in: sceneSize.width * 0.1...sceneSize.width * 0.9)
        let topY = sceneSize.height * CGFloat.random(in: 0.72...0.92)
        let bottomY = GameConfig.groundLevel + CGFloat.random(in: 0...80)

        func channel(from start: CGPoint, to endY: CGFloat, drift: CGFloat, segments: Int) -> CGMutablePath {
            let path = CGMutablePath()
            path.move(to: start)
            var point = start
            let step = (start.y - endY) / CGFloat(segments)
            for _ in 0..<segments {
                point = CGPoint(
                    x: point.x + CGFloat.random(in: -drift...drift),
                    y: point.y - step * CGFloat.random(in: 0.6...1.4)
                )
                path.addLine(to: point)
            }
            return path
        }

        let mainPath = channel(from: CGPoint(x: startX, y: topY), to: bottomY, drift: 46, segments: 14)
        let main = SKShapeNode(path: mainPath)
        main.strokeColor = UIColor(red: 0.85, green: 0.9, blue: 1.0, alpha: 1.0)
        main.lineWidth = 3
        main.glowWidth = 8
        main.lineJoin = .round
        bolt.addChild(main)

        for _ in 0..<Int.random(in: 1...3) {
            let t = CGFloat.random(in: 0.2...0.7)
            let origin = CGPoint(x: startX + CGFloat.random(in: -60...60), y: topY - (topY - bottomY) * t)
            let forkPath = channel(from: origin, to: origin.y - CGFloat.random(in: 120...300), drift: 34, segments: 6)
            let fork = SKShapeNode(path: forkPath)
            fork.strokeColor = main.strokeColor.withAlphaComponent(0.8)
            fork.lineWidth = 1.5
            fork.glowWidth = 4
            bolt.addChild(fork)
        }

        bolt.run(SKAction.sequence([
            SKAction.wait(forDuration: 0.08),
            SKAction.fadeAlpha(to: 0.3, duration: 0.05),
            SKAction.fadeAlpha(to: 1.0, duration: 0.04),
            SKAction.fadeOut(withDuration: 0.22),
            SKAction.removeFromParent()
        ]))
    }

    // MARK: Helpers

    /// Soft circular glow fading from `color` at the centre to transparent at the edge.
    static func radialGlowTexture(color: UIColor, diameter: Int) -> SKTexture {
        let size = CGSize(width: diameter, height: diameter)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            let cg = context.cgContext
            let space = CGColorSpaceCreateDeviceRGB()
            let colors = [
                color.withAlphaComponent(1.0).cgColor,
                color.withAlphaComponent(0.35).cgColor,
                color.withAlphaComponent(0.0).cgColor
            ] as CFArray
            guard let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0.0, 0.35, 1.0]) else { return }
            let centre = CGPoint(x: size.width / 2, y: size.height / 2)
            cg.drawRadialGradient(
                gradient,
                startCenter: centre, startRadius: 0,
                endCenter: centre, endRadius: size.width / 2,
                options: []
            )
        }
        return SKTexture(image: image)
    }

    /// Vertical gradient texture; `colors` run bottom to top.
    static func gradientTexture(colors: [UIColor], locations: [CGFloat], height: Int) -> SKTexture {
        let size = CGSize(width: 4, height: height)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            let cg = context.cgContext
            let space = CGColorSpaceCreateDeviceRGB()
            guard let gradient = CGGradient(
                colorsSpace: space,
                colors: colors.map { $0.cgColor } as CFArray,
                locations: locations
            ) else { return }
            // UIKit draws top-down, so start at the bottom for the first colour.
            cg.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: size.height),
                end: CGPoint(x: 0, y: 0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }
        return SKTexture(image: image)
    }
}
