import SpriteKit
import GameController

enum MenuDirection {
    case up, down, left, right
}

/// Scenes that are driven like a menu. `GameViewController` routes the Siri Remote, game
/// controller and keyboard presses here, so scenes never read UIPress events themselves.
protocol MenuNavigable: AnyObject {
    /// False while the scene wants presses for something else (a game that is not paused).
    var menuNavigationActive: Bool { get }
    func menuNavigate(_ direction: MenuDirection)
    func menuSelect()
    /// Return true when the back press was consumed. Returning false lets tvOS perform its
    /// default action, which is to leave the app; only the title screen should do that.
    func menuBack() -> Bool
}

extension MenuNavigable {
    var menuNavigationActive: Bool { true }
}

/// Input bindings shared by every menu scene. Swipes on the Siri Remote's touch surface are
/// gestures, not presses, so they are caught with swipe recognizers on the view. Dpad, A and
/// B on a gamepad already arrive as UIPresses through the view controller, so only the
/// thumbstick is bound for navigation; X and Play/Pause get the soundtrack tap/hold used in play.
///
/// Create it in `didMove(to:)` and call `detach()` from `willMove(from:)`.
final class MenuControls: NSObject {

    private weak var scene: (SKScene & MenuNavigable)?
    private weak var view: UIView?
    private var swipeRecognizers: [UISwipeGestureRecognizer] = []
    private var lastStickDirection: MenuDirection?

    private var acceptsInput: Bool {
        guard let scene, scene.menuNavigationActive,
              let controller = scene.view?.window?.rootViewController as? GameViewController else { return false }
        return controller.acceptsGameInput
    }

    init(scene: SKScene & MenuNavigable) {
        self.scene = scene
        super.init()
        NotificationCenter.default.addObserver(
            self, selector: #selector(controllerDidConnect), name: .GCControllerDidConnect, object: nil
        )
        for controller in GCController.controllers() {
            bind(controller)
        }
        if let view = scene.view {
            installSwipes(on: view)
        }
    }

    deinit {
        detach()
        NotificationCenter.default.removeObserver(self)
    }

    /// Removes the swipe recognizers from the view; safe to call more than once.
    func detach() {
        swipeRecognizers.forEach { view?.removeGestureRecognizer($0) }
        swipeRecognizers.removeAll()
    }

    // MARK: Swipes

    private func installSwipes(on view: UIView) {
        self.view = view
        let directions: [UISwipeGestureRecognizer.Direction] = [.up, .down, .left, .right]
        swipeRecognizers = directions.map { direction in
            let recognizer = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
            recognizer.direction = direction
            recognizer.cancelsTouchesInView = false
            view.addGestureRecognizer(recognizer)
            return recognizer
        }
    }

    @objc private func handleSwipe(_ recognizer: UISwipeGestureRecognizer) {
        guard acceptsInput else { return }
        switch recognizer.direction {
        case .up:    scene?.menuNavigate(.up)
        case .down:  scene?.menuNavigate(.down)
        case .left:  scene?.menuNavigate(.left)
        default:     scene?.menuNavigate(.right)
        }
    }

    // MARK: Controllers

    @objc private func controllerDidConnect(_ notification: Notification) {
        guard let controller = notification.object as? GCController else { return }
        bind(controller)
    }

    private func bind(_ controller: GCController) {
        controller.extendedGamepad?.leftThumbstick.valueChangedHandler = { [weak self] _, x, y in
            self?.stickMoved(x: CGFloat(x), y: CGFloat(y))
        }
        for button in [controller.extendedGamepad?.buttonX, controller.microGamepad?.buttonX].compactMap({ $0 }) {
            InputManager.bindTapOrHold(button,
                onTap: { [weak self] in
                    guard self?.acceptsInput == true else { return }
                    MusicManager.shared.skipToNextTrack()
                },
                onHold: { [weak self] in
                    guard self?.acceptsInput == true else { return }
                    MusicManager.shared.togglePaused()
                }
            )
        }
    }

    /// One navigation step per stick deflection; the stick must return toward centre to repeat.
    private func stickMoved(x: CGFloat, y: CGFloat) {
        guard acceptsInput else {
            lastStickDirection = nil
            return
        }
        let magnitude = max(abs(x), abs(y))
        if magnitude < 0.3 {
            lastStickDirection = nil
            return
        }
        guard magnitude > 0.6 else { return }
        let direction: MenuDirection = abs(x) > abs(y) ? (x > 0 ? .right : .left) : (y > 0 ? .up : .down)
        guard direction != lastStickDirection else { return }
        lastStickDirection = direction
        scene?.menuNavigate(direction)
    }
}

// MARK: - Shared menu styling

enum MenuStyle {
    static let gold = CampaignStyle.amber
    static let cream = CampaignStyle.paper
    static let dim = UIColor(white: 0.62, alpha: 1.0)
    static let panel = UIColor(white: 0, alpha: 0.45)
    static let titleFont = "Futura-CondensedExtraBold"
    static let bodyFont = "Futura-Medium"
    static let monoFont = "Courier-Bold"

    /// Dimmed themed backdrop used behind every menu screen.
    static func backdrop(theme: LevelTheme, sceneSize: CGSize, seed: UInt64, dimAlpha: CGFloat = 0.6) -> SKNode {
        let container = SKNode()
        let backdrop = BackgroundNode(theme: theme, sceneSize: sceneSize, worldWidth: GameConfig.worldWidth, seed: seed)
        backdrop.position = CGPoint(x: sceneSize.width / 2, y: sceneSize.height / 2)
        backdrop.zPosition = -200
        container.addChild(backdrop)
        let dim = SKSpriteNode(color: CampaignStyle.ink.withAlphaComponent(dimAlpha), size: sceneSize)
        dim.position = backdrop.position
        dim.zPosition = -50
        container.addChild(dim)
        return container
    }

    static func label(_ text: String, font: String, size: CGFloat, color: UIColor,
                      align: SKLabelHorizontalAlignmentMode = .center) -> SKLabelNode {
        let node = SKLabelNode(fontNamed: font)
        node.text = text
        node.fontSize = size
        node.fontColor = color
        node.horizontalAlignmentMode = align
        node.verticalAlignmentMode = .center
        return node
    }

    /// Blinking prompt used at the bottom of menu screens.
    static func prompt(_ text: String, sceneSize: CGSize) -> SKLabelNode {
        let node = label(text, font: monoFont, size: 26, color: cream)
        node.position = CGPoint(x: sceneSize.width / 2, y: 70)
        node.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.35, duration: 0.7),
            SKAction.fadeAlpha(to: 1.0, duration: 0.7)
        ])))
        return node
    }
}
