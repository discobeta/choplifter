import SpriteKit

/// Sandy island the hostages are held on. Its flat top sits exactly at ground level so the
/// landing, walking and barracks code works unchanged; the slopes run down into the water.
class Island: SKNode {

    /// Horizontal span of the flat, landable top in world coordinates.
    let landRange: ClosedRange<CGFloat>

    init(centerX: CGFloat, width: CGFloat, seed: UInt64) {
        landRange = (centerX - width / 2)...(centerX + width / 2)
        super.init()
        position = CGPoint(x: centerX, y: GameConfig.groundLevel)
        var rng = SeededGenerator(seed: seed)
        buildVisual(width: width, rng: &rng)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Visual

    func prepareArtwork(in view: SKView) {
        let palms = children.filter { $0.name == "palm" }
        for palm in palms {
            if let crown = palm.childNode(withName: "crown") {
                Effects.flattenArtwork(in: crown, using: view)
                Effects.flattenArtwork(in: palm, using: view, preserving: [crown])
            }
        }
        Effects.flattenArtwork(in: self, using: view, preserving: palms)
    }

    /// Recolours the flattened artwork to sit in a scene's light (river mud, a moonlit bay).
    func restyle(tint: UIColor, amount: CGFloat, showPalms: Bool) {
        for palm in children where palm.name == "palm" { palm.isHidden = !showPalms }
        func apply(_ node: SKNode) {
            if let sprite = node as? SKSpriteNode { sprite.color = tint; sprite.colorBlendFactor = amount }
            node.children.forEach(apply)
        }
        apply(self)
    }

    private func buildVisual(width: CGFloat, rng: inout SeededGenerator) {
        let half = width / 2
        let slope: CGFloat = 90          // how far the beach runs out beyond the flat top
        let depth: CGFloat = 70          // how far below the waterline the sand continues

        let sand = UIColor(red: 0.91, green: 0.83, blue: 0.60, alpha: 1.0)
        let wetSand = UIColor(red: 0.74, green: 0.64, blue: 0.44, alpha: 1.0)
        let grass = UIColor(red: 0.36, green: 0.62, blue: 0.30, alpha: 1.0)
        let grassDark = UIColor(red: 0.26, green: 0.48, blue: 0.22, alpha: 1.0)

        // Sand body: flat top, gentle beaches on either side curving below the water.
        let body = CGMutablePath()
        body.move(to: CGPoint(x: -half, y: 0))
        body.addLine(to: CGPoint(x: half, y: 0))
        body.addQuadCurve(to: CGPoint(x: half + slope, y: -depth), control: CGPoint(x: half + slope * 0.9, y: -6))
        body.addLine(to: CGPoint(x: -half - slope, y: -depth))
        body.addQuadCurve(to: CGPoint(x: -half, y: 0), control: CGPoint(x: -half - slope * 0.9, y: -6))
        body.closeSubpath()
        let sandNode = SKShapeNode(path: body)
        sandNode.fillColor = sand
        sandNode.strokeColor = wetSand
        sandNode.lineWidth = 1.5
        addChild(sandNode)

        // Wet band just under the surface, darker and slightly inset.
        let wet = CGMutablePath()
        wet.move(to: CGPoint(x: -half - slope * 0.55, y: -6))
        wet.addLine(to: CGPoint(x: half + slope * 0.55, y: -6))
        wet.addLine(to: CGPoint(x: half + slope, y: -depth))
        wet.addLine(to: CGPoint(x: -half - slope, y: -depth))
        wet.closeSubpath()
        let wetNode = SKShapeNode(path: wet)
        wetNode.fillColor = wetSand
        wetNode.strokeColor = .clear
        wetNode.zPosition = 0.1
        addChild(wetNode)

        // Grass cap over the middle of the island: overlapping mounds.
        let grassSpan = half * 0.78
        var x = -grassSpan
        while x < grassSpan {
            let w = CGFloat.random(in: 60...120, using: &rng)
            let mound = SKShapeNode(ellipseOf: CGSize(width: w, height: CGFloat.random(in: 10...16, using: &rng)))
            mound.fillColor = Bool.random(using: &rng) ? grass : grassDark
            mound.strokeColor = .clear
            mound.position = CGPoint(x: x + w / 2, y: 1)
            mound.zPosition = 0.2
            addChild(mound)
            x += w * CGFloat.random(in: 0.55...0.8, using: &rng)
        }

        // Palms, kept clear of the hut in the middle.
        let palmCount = Int.random(in: 3...5, using: &rng)
        for i in 0..<palmCount {
            let side: CGFloat = i % 2 == 0 ? -1 : 1
            let px = side * CGFloat.random(in: 110...half * 0.9, using: &rng)
            let palm = makePalm(
                height: CGFloat.random(in: 60...105, using: &rng),
                lean: CGFloat.random(in: -22...22, using: &rng),
                rng: &rng
            )
            palm.position = CGPoint(x: px, y: 0)
            palm.zPosition = 0.4 + CGFloat(i) * 0.01
            addChild(palm)
        }

        // A few rocks along the shoreline.
        for _ in 0..<Int.random(in: 2...4, using: &rng) {
            let side: CGFloat = Bool.random(using: &rng) ? -1 : 1
            let rock = SKShapeNode(ellipseOf: CGSize(
                width: CGFloat.random(in: 14...30, using: &rng),
                height: CGFloat.random(in: 8...14, using: &rng)
            ))
            rock.fillColor = UIColor(red: 0.48, green: 0.48, blue: 0.46, alpha: 1.0)
            rock.strokeColor = UIColor(red: 0.32, green: 0.32, blue: 0.30, alpha: 1.0)
            rock.lineWidth = 1
            rock.position = CGPoint(x: side * CGFloat.random(in: half * 0.85...half + 20, using: &rng),
                                    y: CGFloat.random(in: -4...2, using: &rng))
            rock.zPosition = 0.3
            addChild(rock)
        }
    }

    /// Curved trunk topped with a crown of drooping fronds that sways in the breeze.
    private func makePalm(height: CGFloat, lean: CGFloat, rng: inout SeededGenerator) -> SKNode {
        let palm = SKNode()
        palm.name = "palm"
        let trunkColor = UIColor(red: 0.50, green: 0.36, blue: 0.20, alpha: 1.0)
        let frondColor = UIColor(red: 0.22, green: 0.55, blue: 0.26, alpha: 1.0)
        let frondDark = UIColor(red: 0.15, green: 0.42, blue: 0.20, alpha: 1.0)

        let trunkPath = CGMutablePath()
        trunkPath.move(to: .zero)
        trunkPath.addQuadCurve(to: CGPoint(x: lean, y: height), control: CGPoint(x: lean * 0.15, y: height * 0.55))
        let trunk = SKShapeNode(path: trunkPath)
        trunk.strokeColor = trunkColor
        trunk.lineWidth = 6
        trunk.lineCap = .round
        palm.addChild(trunk)

        // Rings up the trunk.
        for step in stride(from: 0.15, through: 0.85, by: 0.14) {
            let t = CGFloat(step)
            let ring = SKShapeNode(rectOf: CGSize(width: 7, height: 1.5))
            ring.fillColor = UIColor(red: 0.36, green: 0.25, blue: 0.13, alpha: 1.0)
            ring.strokeColor = .clear
            // Point on the quadratic curve at parameter t.
            let cx = lean * 0.15, cy = height * 0.55
            let x = 2 * (1 - t) * t * cx + t * t * lean
            let y = 2 * (1 - t) * t * cy + t * t * height
            ring.position = CGPoint(x: x, y: y)
            palm.addChild(ring)
        }

        let crown = SKNode()
        crown.name = "crown"
        crown.position = CGPoint(x: lean, y: height)
        palm.addChild(crown)

        let angles: [CGFloat] = [0.25, 0.95, 1.75, 2.45, 3.05, -0.35, 3.5]
        for (index, angle) in angles.enumerated() {
            let length = CGFloat.random(in: 36...50, using: &rng)
            let frond = SKShapeNode(ellipseOf: CGSize(width: length, height: 11))
            frond.fillColor = index % 2 == 0 ? frondColor : frondDark
            frond.strokeColor = .clear
            // Droop: fronds hang from the crown, so offset them along their own angle and tip down.
            let droop: CGFloat = angle > 0 && angle < .pi ? -0.35 : 0.35
            frond.zRotation = angle + droop * (cos(angle) > 0 ? 1 : -1)
            frond.position = CGPoint(x: cos(angle) * length * 0.45, y: sin(angle) * length * 0.3 + 2)
            crown.addChild(frond)
        }
        for offset in [CGPoint(x: -4, y: -4), CGPoint(x: 4, y: -6)] {
            let coconut = SKShapeNode(circleOfRadius: 3)
            coconut.fillColor = UIColor(red: 0.40, green: 0.28, blue: 0.14, alpha: 1.0)
            coconut.strokeColor = .clear
            coconut.position = offset
            coconut.zPosition = 0.1
            crown.addChild(coconut)
        }

        let swayTime = Double.random(in: 1.4...2.2, using: &rng)
        crown.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.rotate(toAngle: 0.06, duration: swayTime),
            SKAction.rotate(toAngle: -0.06, duration: swayTime)
        ])))

        return palm
    }
}
