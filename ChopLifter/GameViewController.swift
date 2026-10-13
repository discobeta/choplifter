import UIKit
import SpriteKit

class GameViewController: UIViewController {

    private var isEnteringPilotName = false

    /// UIKit owns keyboard, remote, and controller input while a modal is open.
    var acceptsGameInput: Bool {
        !isEnteringPilotName && presentedViewController == nil
    }

    override var canBecomeFirstResponder: Bool { acceptsGameInput }

    override func loadView() {
        let skView = SKView(frame: UIScreen.main.bounds)
        self.view = skView
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        guard let skView = view as? SKView else { return }

        skView.showsFPS = false
        skView.showsNodeCount = false
        skView.ignoresSiblingOrder = true
        skView.shouldCullNonVisibleNodes = true
        skView.preferredFramesPerSecond = 60
        #if DEBUG
        let performanceHUD = ProcessInfo.processInfo.arguments.contains("-performanceHUD")
        skView.showsFPS = performanceHUD
        skView.showsNodeCount = performanceHUD
        skView.showsDrawCount = performanceHUD
        #endif

        // Launch argument `-startLevel N` skips the menu and opens level N (handy for testing).
        let startLevel = UserDefaults.standard.integer(forKey: "startLevel")
        var scene: SKScene = startLevel > 0
            ? GameScene(size: GameConfig.sceneSize, level: startLevel)
            : MenuScene(size: GameConfig.sceneSize)
        #if DEBUG
        let briefingLevel = UserDefaults.standard.integer(forKey: "briefingLevel")
        if briefingLevel > 0 {
            scene = MissionBriefingScene(size: GameConfig.sceneSize, level: briefingLevel)
        }
        #endif
        scene.scaleMode = .aspectFit
        skView.presentScene(scene)

        MusicManager.shared.startBackgroundMusic()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if acceptsGameInput { becomeFirstResponder() }
    }

    override var keyCommands: [UIKeyCommand]? {
        guard acceptsGameInput else { return [] }
        return [
            UIKeyCommand(input: " ", modifierFlags: [], action: #selector(primaryActionKeyDown)),
            UIKeyCommand(input: "\r", modifierFlags: [], action: #selector(primaryActionKeyDown)),
            UIKeyCommand(input: UIKeyCommand.inputUpArrow, modifierFlags: [], action: #selector(moveUp)),
            UIKeyCommand(input: UIKeyCommand.inputDownArrow, modifierFlags: [], action: #selector(moveDown)),
            UIKeyCommand(input: UIKeyCommand.inputLeftArrow, modifierFlags: [], action: #selector(moveLeft)),
            UIKeyCommand(input: UIKeyCommand.inputRightArrow, modifierFlags: [], action: #selector(moveRight)),
            UIKeyCommand(input: "w", modifierFlags: [], action: #selector(moveUp)),
            UIKeyCommand(input: "a", modifierFlags: [], action: #selector(moveLeft)),
            UIKeyCommand(input: "s", modifierFlags: [], action: #selector(moveDown)),
            UIKeyCommand(input: "d", modifierFlags: [], action: #selector(moveRight)),
            UIKeyCommand(input: "q", modifierFlags: [], action: #selector(faceLeft)),
            UIKeyCommand(input: "e", modifierFlags: [], action: #selector(faceRight)),
            UIKeyCommand(input: "f", modifierFlags: [], action: #selector(faceForward)),
            UIKeyCommand(input: "b", modifierFlags: [], action: #selector(boost)),
            UIKeyCommand(input: "n", modifierFlags: [], action: #selector(nextTrack)),
            UIKeyCommand(input: "m", modifierFlags: [], action: #selector(toggleMusic)),
            UIKeyCommand(input: "p", modifierFlags: [], action: #selector(togglePause)),
            UIKeyCommand(input: UIKeyCommand.inputEscape, modifierFlags: [], action: #selector(menuAction))
        ]
    }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        guard acceptsGameInput else { return false }
        return super.canPerformAction(action, withSender: sender)
    }

    @objc private func primaryActionKeyDown() {
        guard let scene = currentScene else { return }

        if let menu = scene as? MenuNavigable, menu.menuNavigationActive {
            menu.menuSelect()
        } else if let game = scene as? GameScene {
            game.keyboardSetFire(true)
        }
    }

    /// Keyboard arrows and WASD drive menus as well as the chopper.
    private func keyboardDirection(_ direction: MenuDirection) -> Bool {
        guard let menu = currentScene as? MenuNavigable, menu.menuNavigationActive else { return false }
        menu.menuNavigate(direction)
        return true
    }

    @objc private func moveUp() {
        if keyboardDirection(.up) { return }
        guard let game = currentScene as? GameScene else { return }
        game.keyboardMove(x: game.keyboardInputX, y: 1)
    }

    @objc private func moveDown() {
        if keyboardDirection(.down) { return }
        guard let game = currentScene as? GameScene else { return }
        game.keyboardMove(x: game.keyboardInputX, y: -1)
    }

    @objc private func moveLeft() {
        if keyboardDirection(.left) { return }
        guard let game = currentScene as? GameScene else { return }
        game.keyboardMove(x: -1, y: game.keyboardInputY)
    }

    @objc private func moveRight() {
        if keyboardDirection(.right) { return }
        guard let game = currentScene as? GameScene else { return }
        game.keyboardMove(x: 1, y: game.keyboardInputY)
    }

    @objc private func faceLeft() {
        (currentScene as? GameScene)?.keyboardFaceLeft()
    }

    @objc private func faceRight() {
        (currentScene as? GameScene)?.keyboardFaceRight()
    }

    @objc private func faceForward() {
        (currentScene as? GameScene)?.keyboardFaceForward()
    }

    @objc private func boost() {
        (currentScene as? GameScene)?.inputBoost()
    }

    @objc private func nextTrack() {
        MusicManager.shared.skipToNextTrack()
    }

    @objc private func toggleMusic() {
        MusicManager.shared.togglePaused()
    }

    @objc private func togglePause() {
        (currentScene as? GameScene)?.inputPause()
    }

    @objc private func menuAction() {
        if let game = currentScene as? GameScene {
            game.inputPause()   // Escape opens and closes the pause menu
            return
        }
        _ = (currentScene as? MenuNavigable)?.menuBack()
    }

    // MARK: - Menu press routing

    /// Remote and game-controller presses for menu screens. Swipes and the dpad arrive as
    /// arrow presses, click and A as select, Back and B as menu. Keyboard presses are left to
    /// the key commands so a key never fires twice.
    private func handleMenuNavigationPress(_ press: UIPress) -> Bool {
        guard press.key == nil, let menu = currentScene as? MenuNavigable, menu.menuNavigationActive else { return false }
        switch press.type {
        case .upArrow:    menu.menuNavigate(.up)
        case .downArrow:  menu.menuNavigate(.down)
        case .leftArrow:  menu.menuNavigate(.left)
        case .rightArrow: menu.menuNavigate(.right)
        case .select:     menu.menuSelect()
        case .menu:       return menu.menuBack()
        case .playPause:  break   // soundtrack tap/hold is bound through GameController
        default:          return false
        }
        return true
    }

    // MARK: - Pilot name entry

    /// Asks for a call sign with the system keyboard. Completion gets nil when cancelled.
    func promptForPilotName(completion: @escaping (String?) -> Void) {
        guard acceptsGameInput else { return }
        isEnteringPilotName = true
        resignFirstResponder()

        let alert = UIAlertController(title: "NEW PILOT", message: "Enter your call sign", preferredStyle: .alert)
        alert.addTextField { field in
            field.placeholder = "Call sign"
            field.accessibilityIdentifier = "pilotCallSign"
            field.autocapitalizationType = .allCharacters
            field.autocorrectionType = .no
            field.spellCheckingType = .no
        }
        // Restore input only after the keyboard and alert have finished dismissing.
        let finish: (String?) -> Void = { [weak self, weak alert] name in
            alert?.dismiss(animated: true) {
                self?.isEnteringPilotName = false
                self?.becomeFirstResponder()
                completion(name)
            }
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in finish(nil) })
        alert.addAction(UIAlertAction(title: "Enlist", style: .default) { [weak alert] _ in
            finish(alert?.textFields?.first?.text ?? "")
        })
        present(alert, animated: true) { [weak alert] in
            alert?.textFields?.first?.becomeFirstResponder()
        }
    }

    /// tvOS delivers a "Menu" UIPress for the Siri Remote's Back button, a game controller's
    /// Menu button, AND a game controller's B button (B means "back" on tvOS). Passing it to
    /// `super` lets the system perform its default action, which is to leave the app.
    ///
    /// The press alone can't tell B from Menu, so in-game it is swallowed here and does
    /// nothing; pause and boost come from the GameController handlers in InputManager, which
    /// see the individual buttons. On the game-over screen it returns to the title. Only the
    /// title screen lets it through so Back still exits the app.
    private func handleMenuPress(_ press: UIPress) -> Bool {
        guard press.type == .menu else { return false }
        if currentScene is GameScene {
            return true
        }
        if let gameOver = currentScene as? GameOverScene {
            gameOver.handleMenuAction()
            return true
        }
        return false
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        guard acceptsGameInput else {
            super.pressesBegan(presses, with: event)
            return
        }
        let unhandled = presses.filter { !handleMenuNavigationPress($0) && !handleMenuPress($0) }
        if !unhandled.isEmpty {
            super.pressesBegan(unhandled, with: event)
        }

        for press in presses {
            guard let input = press.key?.charactersIgnoringModifiers.lowercased() else { continue }

            if let game = currentScene as? GameScene {
                switch input {
                case " ", "\r":
                    game.keyboardSetFire(true)
                case "w", UIKeyCommand.inputUpArrow.lowercased():
                    game.keyboardMove(x: game.keyboardInputX, y: 1)
                case "s", UIKeyCommand.inputDownArrow.lowercased():
                    game.keyboardMove(x: game.keyboardInputX, y: -1)
                case "a", UIKeyCommand.inputLeftArrow.lowercased():
                    game.keyboardMove(x: -1, y: game.keyboardInputY)
                case "d", UIKeyCommand.inputRightArrow.lowercased():
                    game.keyboardMove(x: 1, y: game.keyboardInputY)
                default:
                    break
                }
            }
        }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        guard acceptsGameInput else {
            super.pressesEnded(presses, with: event)
            return
        }
        let unhandled = presses.filter { $0.type != .menu || !(currentScene is GameScene || currentScene is MenuNavigable) }
        if !unhandled.isEmpty {
            super.pressesEnded(unhandled, with: event)
        }

        guard let game = currentScene as? GameScene else { return }
        for press in presses {
            guard let input = press.key?.charactersIgnoringModifiers.lowercased() else { continue }
            switch input {
            case " ", "\r":
                game.keyboardSetFire(false)
            case "w", UIKeyCommand.inputUpArrow.lowercased():
                if game.keyboardInputY > 0 {
                    game.keyboardMove(x: game.keyboardInputX, y: 0)
                }
            case "s", UIKeyCommand.inputDownArrow.lowercased():
                if game.keyboardInputY < 0 {
                    game.keyboardMove(x: game.keyboardInputX, y: 0)
                }
            case "a", UIKeyCommand.inputLeftArrow.lowercased():
                if game.keyboardInputX < 0 {
                    game.keyboardMove(x: 0, y: game.keyboardInputY)
                }
            case "d", UIKeyCommand.inputRightArrow.lowercased():
                if game.keyboardInputX > 0 {
                    game.keyboardMove(x: 0, y: game.keyboardInputY)
                }
            default:
                break
            }
        }
    }

    private var currentScene: SKScene? {
        (view as? SKView)?.scene
    }
}
