import SpriteKit

/// Shared one-shot visual effects.
enum Effects {

    /// Bake static artwork once while retaining the parent as an animation joint.
    /// The caller owns the resulting texture; nothing is rasterized during gameplay updates.
    static func flattenArtwork(in root: SKNode, using view: SKView, preserving joints: [SKNode] = []) {
        let artwork = SKNode()
        for child in root.children where !joints.contains(where: { $0 === child }) {
            child.removeFromParent()
            artwork.addChild(child)
        }
        guard !artwork.children.isEmpty else { return }
        let bounds = artwork.calculateAccumulatedFrame().insetBy(dx: -1, dy: -1)
        guard let texture = view.texture(from: artwork, crop: bounds) else {
            for child in artwork.children { child.removeFromParent(); root.addChild(child) }
            return
        }
        texture.filteringMode = .linear
        let sprite = SKSpriteNode(texture: texture, size: bounds.size)
        sprite.position = CGPoint(x: bounds.midX, y: bounds.midY)
        root.addChild(sprite)
    }

    private static let glowTexture = BackgroundNode.radialGlowTexture(
        color: UIColor(red: 1.0, green: 0.55, blue: 0.12, alpha: 1.0),
        diameter: 128
    )

    private static let smokeTexture = BackgroundNode.radialGlowTexture(color: .white, diameter: 48)

    /// Slow signal smoke marks safe return points and distant fires.
    static func signalSmoke(color: UIColor, scale: CGFloat = 1) -> SKEmitterNode {
        let smoke = SKEmitterNode()
        smoke.particleTexture = smokeTexture
        smoke.particleBirthRate = 5
        smoke.particleLifetime = 5
        smoke.particleLifetimeRange = 1
        smoke.particlePositionRange = CGVector(dx: 16, dy: 5)
        smoke.emissionAngle = .pi / 2
        smoke.emissionAngleRange = 0.22
        smoke.particleSpeed = 25
        smoke.particleSpeedRange = 10
        smoke.xAcceleration = 5
        smoke.particleScale = 0.4 * scale
        smoke.particleScaleSpeed = 0.22 * scale
        smoke.particleAlpha = 0.28
        smoke.particleAlphaSpeed = -0.05
        smoke.particleColor = color
        smoke.particleColorBlendFactor = 1
        smoke.advanceSimulationTime(3)
        return smoke
    }

    /// Water splash: a foam ring spreading on the surface, a spout that rises and falls back,
    /// and droplets flung outward. Position it at the waterline. Removes itself when done.
    static func splash(width: CGFloat, duration: TimeInterval = 0.8) -> SKNode {
        let container = SKNode()
        let foamColor = UIColor(red: 0.92, green: 0.97, blue: 1.0, alpha: 0.9)
        let waterColor = UIColor(red: 0.55, green: 0.80, blue: 0.95, alpha: 0.85)

        let ring = SKShapeNode(ellipseOf: CGSize(width: width, height: width * 0.22))
        ring.fillColor = foamColor.withAlphaComponent(0.35)
        ring.strokeColor = foamColor
        ring.lineWidth = 3
        ring.setScale(0.25)
        container.addChild(ring)
        ring.run(SKAction.group([
            SKAction.scale(to: 1.4, duration: duration),
            SKAction.sequence([SKAction.wait(forDuration: duration * 0.3), SKAction.fadeOut(withDuration: duration * 0.7)])
        ]))

        let spoutHeight = width * 0.75
        let spoutPath = CGMutablePath()
        spoutPath.move(to: CGPoint(x: -width * 0.10, y: 0))
        spoutPath.addQuadCurve(to: CGPoint(x: width * 0.10, y: 0), control: CGPoint(x: 0, y: spoutHeight * 2.2))
        spoutPath.closeSubpath()
        let spout = SKShapeNode(path: spoutPath)
        spout.fillColor = waterColor
        spout.strokeColor = foamColor.withAlphaComponent(0.6)
        spout.lineWidth = 1.5
        spout.yScale = 0.1
        container.addChild(spout)
        spout.run(SKAction.sequence([
            SKAction.scaleY(to: 1.0, duration: duration * 0.35),
            SKAction.group([
                SKAction.scaleY(to: 0.05, duration: duration * 0.55),
                SKAction.scaleX(to: 1.8, duration: duration * 0.55),
                SKAction.fadeOut(withDuration: duration * 0.55)
            ])
        ]))

        for _ in 0..<10 {
            let drop = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...4.5))
            drop.fillColor = Bool.random() ? foamColor : waterColor
            drop.strokeColor = .clear
            container.addChild(drop)
            let dx = CGFloat.random(in: -width * 0.6...width * 0.6)
            let up = CGFloat.random(in: spoutHeight * 0.5...spoutHeight * 1.2)
            drop.run(SKAction.sequence([
                SKAction.group([
                    SKAction.sequence([
                        SKAction.moveBy(x: dx * 0.5, y: up, duration: duration * 0.4).withTimingMode(.easeOut),
                        SKAction.moveBy(x: dx * 0.5, y: -up, duration: duration * 0.5).withTimingMode(.easeIn)
                    ]),
                    SKAction.sequence([SKAction.wait(forDuration: duration * 0.6), SKAction.fadeOut(withDuration: duration * 0.3)])
                ]),
                SKAction.removeFromParent()
            ]))
        }

        container.run(SKAction.sequence([
            SKAction.wait(forDuration: duration + 0.1),
            SKAction.removeFromParent()
        ]))
        return container
    }

    /// Round fireball that bursts outward and burns off: an additive glow, a hot core and embers.
    /// The node removes itself when the effect finishes; add it wherever the blast should appear.
    static func fireball(radius: CGFloat, duration: TimeInterval = 0.5) -> SKNode {
        let container = SKNode()

        let blast = SKSpriteNode(imageNamed: "campaign_blast")
        blast.size = CGSize(width: radius * 2.2, height: radius * 1.9)
        blast.setScale(0.25); container.addChild(blast)
        blast.run(.sequence([
            .group([.scale(to: 1, duration: duration * 0.3), .rotate(byAngle: 0.12, duration: duration * 0.3)]),
            .group([.scale(to: 1.2, duration: duration * 0.7), .fadeOut(withDuration: duration * 0.7)])
        ]))

        let emberCount = max(6, Int(radius / 12))
        for _ in 0..<emberCount {
            let ember = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...5))
            ember.fillColor = Bool.random()
                ? UIColor(red: 1.0, green: 0.75, blue: 0.2, alpha: 1.0)
                : UIColor(red: 1.0, green: 0.4, blue: 0.1, alpha: 1.0)
            ember.strokeColor = .clear
            container.addChild(ember)

            let angle = CGFloat.random(in: 0...(2 * .pi))
            let distance = radius * CGFloat.random(in: 0.8...1.5)
            ember.run(SKAction.group([
                SKAction.moveBy(x: cos(angle) * distance, y: sin(angle) * distance, duration: duration),
                SKAction.fadeOut(withDuration: duration),
                SKAction.scale(to: 0.3, duration: duration)
            ]))
        }

        container.run(SKAction.sequence([
            SKAction.wait(forDuration: duration + 0.05),
            SKAction.removeFromParent()
        ]))
        return container
    }
}

private extension SKAction {
    func withTimingMode(_ mode: SKActionTimingMode) -> SKAction {
        timingMode = mode
        return self
    }
}
