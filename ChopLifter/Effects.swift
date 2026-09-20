import SpriteKit

/// Shared one-shot visual effects.
enum Effects {

    private static let glowTexture = BackgroundNode.radialGlowTexture(
        color: UIColor(red: 1.0, green: 0.55, blue: 0.12, alpha: 1.0),
        diameter: 128
    )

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

        let glow = SKSpriteNode(texture: glowTexture, size: CGSize(width: radius * 2.6, height: radius * 2.6))
        glow.blendMode = .add
        glow.alpha = 0.95
        glow.setScale(0.35)
        container.addChild(glow)
        glow.run(SKAction.group([
            SKAction.scale(to: 1.0, duration: duration * 0.45),
            SKAction.sequence([
                SKAction.wait(forDuration: duration * 0.25),
                SKAction.fadeOut(withDuration: duration * 0.75)
            ])
        ]))

        let core = SKShapeNode(circleOfRadius: radius * 0.45)
        core.fillColor = UIColor(red: 1.0, green: 0.93, blue: 0.7, alpha: 1.0)
        core.strokeColor = .clear
        core.blendMode = .add
        core.setScale(0.4)
        container.addChild(core)
        core.run(SKAction.group([
            SKAction.scale(to: 1.6, duration: duration * 0.5),
            SKAction.fadeOut(withDuration: duration * 0.5)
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
