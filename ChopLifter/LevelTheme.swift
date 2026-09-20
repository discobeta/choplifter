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
    }

    let foliage: Foliage
    let foliageColor: UIColor
    var terrain: Terrain = .land
    var weather: Weather = .clear
    /// Sea levels only: spawn turreted warships alongside the gunboats.
    var heavyShips: Bool = false

    // MARK: Catalogue

    static let all: [LevelTheme] = [
        LevelTheme(
            name: "GREEN VALLEY",
            skyTop: UIColor(red: 0.18, green: 0.42, blue: 0.82, alpha: 1.0),
            skyMid: UIColor(red: 0.42, green: 0.66, blue: 0.92, alpha: 1.0),
            skyHorizon: UIColor(red: 0.80, green: 0.90, blue: 0.98, alpha: 1.0),
            farMountain: UIColor(red: 0.42, green: 0.55, blue: 0.72, alpha: 1.0),
            nearMountain: UIColor(red: 0.26, green: 0.46, blue: 0.36, alpha: 1.0),
            ground: UIColor(red: 0.30, green: 0.52, blue: 0.22, alpha: 1.0),
            groundDetail: UIColor(red: 0.24, green: 0.44, blue: 0.18, alpha: 1.0),
            dirt: UIColor(red: 0.45, green: 0.35, blue: 0.20, alpha: 1.0),
            cloudColor: UIColor(white: 1.0, alpha: 0.85),
            hasStars: false,
            celestial: .sun,
            celestialColor: UIColor(red: 1.0, green: 0.96, blue: 0.80, alpha: 1.0),
            celestialPosition: CGPoint(x: 0.80, y: 0.72),
            foliage: .trees,
            foliageColor: UIColor(red: 0.16, green: 0.34, blue: 0.22, alpha: 1.0)
        ),
        LevelTheme(
            name: "BURNING DUSK",
            skyTop: UIColor(red: 0.16, green: 0.10, blue: 0.32, alpha: 1.0),
            skyMid: UIColor(red: 0.78, green: 0.32, blue: 0.30, alpha: 1.0),
            skyHorizon: UIColor(red: 1.0, green: 0.72, blue: 0.36, alpha: 1.0),
            farMountain: UIColor(red: 0.42, green: 0.22, blue: 0.40, alpha: 1.0),
            nearMountain: UIColor(red: 0.26, green: 0.14, blue: 0.28, alpha: 1.0),
            ground: UIColor(red: 0.30, green: 0.22, blue: 0.20, alpha: 1.0),
            groundDetail: UIColor(red: 0.24, green: 0.17, blue: 0.16, alpha: 1.0),
            dirt: UIColor(red: 0.50, green: 0.32, blue: 0.20, alpha: 1.0),
            cloudColor: UIColor(red: 1.0, green: 0.62, blue: 0.42, alpha: 0.75),
            hasStars: true,
            celestial: .sun,
            celestialColor: UIColor(red: 1.0, green: 0.62, blue: 0.22, alpha: 1.0),
            celestialPosition: CGPoint(x: 0.30, y: 0.38),
            foliage: .trees,
            foliageColor: UIColor(red: 0.12, green: 0.07, blue: 0.14, alpha: 1.0)
        ),
        LevelTheme(
            name: "NIGHT OPS",
            skyTop: UIColor(red: 0.01, green: 0.02, blue: 0.08, alpha: 1.0),
            skyMid: UIColor(red: 0.04, green: 0.07, blue: 0.20, alpha: 1.0),
            skyHorizon: UIColor(red: 0.12, green: 0.18, blue: 0.34, alpha: 1.0),
            farMountain: UIColor(red: 0.10, green: 0.14, blue: 0.26, alpha: 1.0),
            nearMountain: UIColor(red: 0.06, green: 0.09, blue: 0.17, alpha: 1.0),
            ground: UIColor(red: 0.09, green: 0.16, blue: 0.12, alpha: 1.0),
            groundDetail: UIColor(red: 0.06, green: 0.12, blue: 0.09, alpha: 1.0),
            dirt: UIColor(red: 0.20, green: 0.16, blue: 0.10, alpha: 1.0),
            cloudColor: UIColor(red: 0.55, green: 0.60, blue: 0.75, alpha: 0.25),
            hasStars: true,
            celestial: .moon,
            celestialColor: UIColor(red: 0.92, green: 0.94, blue: 1.0, alpha: 1.0),
            celestialPosition: CGPoint(x: 0.72, y: 0.80),
            foliage: .trees,
            foliageColor: UIColor(red: 0.03, green: 0.06, blue: 0.10, alpha: 1.0)
        ),
        LevelTheme(
            name: "DESERT STORM",
            skyTop: UIColor(red: 0.62, green: 0.68, blue: 0.86, alpha: 1.0),
            skyMid: UIColor(red: 0.92, green: 0.82, blue: 0.62, alpha: 1.0),
            skyHorizon: UIColor(red: 0.98, green: 0.90, blue: 0.70, alpha: 1.0),
            farMountain: UIColor(red: 0.80, green: 0.62, blue: 0.44, alpha: 1.0),
            nearMountain: UIColor(red: 0.86, green: 0.70, blue: 0.46, alpha: 1.0),
            ground: UIColor(red: 0.86, green: 0.74, blue: 0.48, alpha: 1.0),
            groundDetail: UIColor(red: 0.78, green: 0.64, blue: 0.40, alpha: 1.0),
            dirt: UIColor(red: 0.70, green: 0.54, blue: 0.32, alpha: 1.0),
            cloudColor: UIColor(white: 1.0, alpha: 0.5),
            hasStars: false,
            celestial: .sun,
            celestialColor: UIColor(red: 1.0, green: 0.98, blue: 0.90, alpha: 1.0),
            celestialPosition: CGPoint(x: 0.62, y: 0.70),
            foliage: .none,
            foliageColor: .clear
        ),
        LevelTheme(
            name: "ARCTIC FRONT",
            skyTop: UIColor(red: 0.30, green: 0.36, blue: 0.50, alpha: 1.0),
            skyMid: UIColor(red: 0.62, green: 0.70, blue: 0.82, alpha: 1.0),
            skyHorizon: UIColor(red: 0.90, green: 0.94, blue: 0.98, alpha: 1.0),
            farMountain: UIColor(red: 0.70, green: 0.78, blue: 0.90, alpha: 1.0),
            nearMountain: UIColor(red: 0.84, green: 0.90, blue: 0.96, alpha: 1.0),
            ground: UIColor(red: 0.74, green: 0.80, blue: 0.88, alpha: 1.0),
            groundDetail: UIColor(red: 0.62, green: 0.70, blue: 0.80, alpha: 1.0),
            dirt: UIColor(red: 0.90, green: 0.94, blue: 0.98, alpha: 1.0),
            cloudColor: UIColor(white: 1.0, alpha: 0.7),
            hasStars: false,
            celestial: .sun,
            celestialColor: UIColor(red: 1.0, green: 0.98, blue: 0.94, alpha: 1.0),
            celestialPosition: CGPoint(x: 0.22, y: 0.70),
            foliage: .pines,
            foliageColor: UIColor(red: 0.18, green: 0.28, blue: 0.30, alpha: 1.0)
        ),
        LevelTheme(
            name: "PACIFIC THEATER",
            skyTop: UIColor(red: 0.10, green: 0.36, blue: 0.74, alpha: 1.0),
            skyMid: UIColor(red: 0.40, green: 0.70, blue: 0.92, alpha: 1.0),
            skyHorizon: UIColor(red: 0.86, green: 0.94, blue: 0.98, alpha: 1.0),
            farMountain: UIColor(red: 0.36, green: 0.54, blue: 0.64, alpha: 1.0),   // distant islands
            nearMountain: UIColor(red: 0.26, green: 0.46, blue: 0.52, alpha: 1.0),
            ground: UIColor(red: 0.10, green: 0.46, blue: 0.72, alpha: 1.0),        // water surface
            groundDetail: UIColor(red: 0.62, green: 0.86, blue: 0.96, alpha: 1.0),  // wave crests
            dirt: UIColor(red: 0.03, green: 0.20, blue: 0.40, alpha: 1.0),          // deep water
            cloudColor: UIColor(white: 1.0, alpha: 0.9),
            hasStars: false,
            celestial: .sun,
            celestialColor: UIColor(red: 1.0, green: 0.97, blue: 0.85, alpha: 1.0),
            celestialPosition: CGPoint(x: 0.26, y: 0.76),
            foliage: .none,
            foliageColor: .clear,
            terrain: .sea
        ),
        LevelTheme(
            name: "MIDNIGHT TYPHOON",
            skyTop: UIColor(red: 0.02, green: 0.03, blue: 0.08, alpha: 1.0),
            skyMid: UIColor(red: 0.06, green: 0.09, blue: 0.19, alpha: 1.0),
            skyHorizon: UIColor(red: 0.15, green: 0.19, blue: 0.32, alpha: 1.0),
            farMountain: UIColor(red: 0.08, green: 0.12, blue: 0.21, alpha: 1.0),   // distant islands
            nearMountain: UIColor(red: 0.05, green: 0.08, blue: 0.15, alpha: 1.0),
            ground: UIColor(red: 0.05, green: 0.15, blue: 0.30, alpha: 1.0),        // water surface
            groundDetail: UIColor(red: 0.48, green: 0.62, blue: 0.80, alpha: 1.0),  // wave crests
            dirt: UIColor(red: 0.01, green: 0.05, blue: 0.12, alpha: 1.0),          // deep water
            cloudColor: UIColor(red: 0.26, green: 0.29, blue: 0.38, alpha: 0.9),
            hasStars: true,
            celestial: .moon,
            celestialColor: UIColor(red: 0.80, green: 0.84, blue: 0.95, alpha: 1.0),
            celestialPosition: CGPoint(x: 0.78, y: 0.80),
            foliage: .none,
            foliageColor: .clear,
            terrain: .sea,
            weather: .storm,
            heavyShips: true
        )
    ]

    /// Catalogue indices in the order levels are played: four land missions, the first sea
    /// mission, four more land missions, then the storm-swept finale against the fleet.
    static let levelOrder: [Int] = [0, 1, 2, 3, 5, 4, 1, 2, 3, 6]

    /// Theme used for a given 1-based level. Cycles when levels exceed the order list.
    static func theme(for level: Int) -> LevelTheme {
        let slot = max(0, level - 1) % levelOrder.count
        return all[levelOrder[slot]]
    }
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

        buildSky()
        if theme.hasStars { buildStars(rng: &rng) }
        buildCelestial()
        buildClouds(rng: &rng)
        switch theme.terrain {
        case .land:
            buildMountainRange(
                factor: 0.12, zPosition: -80, color: theme.farMountain,
                minHeight: 220, maxHeight: 500, segment: 160...320, style: .peaks, rng: &rng
            )
            buildMountainRange(
                factor: 0.28, zPosition: -70, color: theme.nearMountain,
                minHeight: 70, maxHeight: 230, segment: 180...340, style: .hills, rng: &rng
            )
            buildFoliage(factor: 0.45, zPosition: -60, rng: &rng)
        case .sea:
            // Low islands strung along the horizon. Heights dip below the waterline so the
            // ridge breaks into separate landmasses; the world's water hides the gaps.
            buildMountainRange(
                factor: 0.12, zPosition: -80, color: theme.farMountain,
                minHeight: -40, maxHeight: 90, segment: 260...640, style: .hills, rng: &rng
            )
            buildMountainRange(
                factor: 0.22, zPosition: -70, color: theme.nearMountain,
                minHeight: -50, maxHeight: 45, segment: 400...900, style: .hills, rng: &rng
            )
        }
        buildHorizonHaze()
        if theme.weather == .storm {
            buildRain(rng: &rng)
            startLightning()
        }

        update(cameraX: sceneSize.width / 2)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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

    /// Screen-fixed sheets of slanted rain, each streak looping from the top of the screen.
    private func buildRain(rng: inout SeededGenerator) {
        let layer = SKNode()
        layer.zPosition = -52
        layer.position = CGPoint(x: -sceneSize.width / 2, y: -sceneSize.height / 2)
        addChild(layer)

        for _ in 0..<140 {
            let streak = SKSpriteNode(
                color: UIColor(red: 0.75, green: 0.82, blue: 0.95, alpha: CGFloat.random(in: 0.18...0.4, using: &rng)),
                size: CGSize(width: 1.5, height: CGFloat.random(in: 14...30, using: &rng))
            )
            streak.zRotation = 0.22
            let startX = CGFloat.random(in: 0...sceneSize.width + 300, using: &rng)
            let startY = CGFloat.random(in: 0...sceneSize.height + 60, using: &rng)
            streak.position = CGPoint(x: startX, y: startY)
            layer.addChild(streak)

            let fallTime = Double.random(in: 0.55...0.85, using: &rng)
            let fall = SKAction.moveBy(x: -260, y: -(sceneSize.height + 80), duration: fallTime)
            let reset = SKAction.moveBy(x: 260, y: sceneSize.height + 80, duration: 0)
            // Stagger by starting part-way down so the sheet is even from the first frame.
            let firstLeg = SKAction.moveBy(
                x: -260 * (startY / (sceneSize.height + 80)),
                y: -startY - 20,
                duration: fallTime * Double(startY / (sceneSize.height + 80))
            )
            let firstReset = SKAction.moveTo(y: sceneSize.height + 60, duration: 0)
            streak.run(SKAction.sequence([
                firstLeg, firstReset,
                SKAction.repeatForever(SKAction.sequence([fall, reset]))
            ]))
        }
    }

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
