import SpriteKit

/// Shared one-shot visual effects.
enum Effects {

    private static let glowTexture = BackgroundNode.radialGlowTexture(
        color: UIColor(red: 1.0, green: 0.55, blue: 0.12, alpha: 1.0),
        diameter: 128
    )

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
