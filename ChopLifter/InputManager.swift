import GameController
import SpriteKit

class InputManager {

    weak var delegate: InputDelegate?

    /// Current movement values polled each frame by GameScene.
    private(set) var moveX: CGFloat = 0
    private(set) var moveY: CGFloat = 0

    /// Whether the Siri Remote touch surface is actively being touched.
    private(set) var isTouchingPad: Bool = false

    /// Tracks which facing direction index the Siri Remote cycles through.
    private var facingCycleIndex: Int = 0

    /// Siri Remote Play/Pause: a short press cycles facing, holding it triggers a boost.
    private static let playPauseHoldDuration: TimeInterval = 0.35
    private var playPauseHoldWorkItem: DispatchWorkItem?
    private var playPauseHoldTriggeredBoost = false

    // MARK: - Setup

    func setupControllers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(controllerDidConnect),
            name: .GCControllerDidConnect,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(controllerDidDisconnect),
            name: .GCControllerDidDisconnect,
            object: nil
        )

        setupConnectedControllers()
    }

    // MARK: - Polling

    /// Called each frame by GameScene to get the current movement vector.
    func pollMovement() -> (CGFloat, CGFloat) {
        return (moveX, moveY)
    }

    // MARK: - Controller Notifications

    @objc private func controllerDidConnect(_ notification: Notification) {
        setupConnectedControllers()
    }

    @objc private func controllerDidDisconnect(_ notification: Notification) {
        moveX = 0
        moveY = 0
        isTouchingPad = false
    }

    // MARK: - Controller Configuration

    func setupConnectedControllers() {
        for controller in GCController.controllers() {
            if let extendedGamepad = controller.extendedGamepad {
                configureExtendedGamepad(extendedGamepad)
            } else if let microGamepad = controller.microGamepad {
                configureMicroGamepad(microGamepad)
            }
        }
    }

    // MARK: - Extended Gamepad (MFi / Xbox / PS controllers)

    private func configureExtendedGamepad(_ gamepad: GCExtendedGamepad) {
        // Left thumbstick for movement
        gamepad.leftThumbstick.valueChangedHandler = { [weak self] _, xValue, yValue in
            self?.moveX = CGFloat(xValue)
            self?.moveY = CGFloat(yValue)
        }

        // D-pad as fallback for movement
        gamepad.dpad.valueChangedHandler = { [weak self] _, xValue, yValue in
            guard let self = self else { return }
            // Only use dpad if thumbstick is centered
            let thumbstickActive = abs(self.moveX) > 0.1 || abs(self.moveY) > 0.1
            if !thumbstickActive {
                self.moveX = CGFloat(xValue)
                self.moveY = CGFloat(yValue)
            }
        }

        // Button A -> fire
        gamepad.buttonA.valueChangedHandler = { [weak self] _, _, pressed in
            if pressed {
                self?.delegate?.inputFire()
            } else {
                self?.delegate?.inputStopFire()
            }
        }

        // Shoulder buttons -> facing direction
        gamepad.leftShoulder.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.delegate?.inputFacingChanged(.left) }
        }

        gamepad.rightShoulder.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.delegate?.inputFacingChanged(.right) }
        }

        // Button Y -> face forward
        gamepad.buttonY.valueChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.delegate?.inputFacingChanged(.forward) }
        }

        // Button B -> speed boost
        gamepad.buttonB.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.delegate?.inputBoost() }
        }

        // Button X -> next music track
        gamepad.buttonX.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.delegate?.inputNextTrack() }
        }

        // Menu button -> pause
        gamepad.buttonMenu.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.delegate?.inputPause() }
        }
    }

    // MARK: - Micro Gamepad (Siri Remote)
    //
    // Control scheme:
    //   Touch pad (don't click) = helicopter steers directly from pad position.
    //                             Top = up, bottom = down, left/right = horizontal steering.
    //   Release pad             = no direct input; helicopter descends via gravity.
    //   Click pad (press down)  = fire weapon.
    //   Play/Pause tap          = cycle facing direction (right / left / forward).
    //   Play/Pause hold         = speed boost.
    //   Double swipe            = boost toward the swiped direction (UIKit gesture in GameScene).
    //   Menu button             = pause game (also delivered as a UIPress; see GameViewController).

    private func configureMicroGamepad(_ gamepad: GCMicroGamepad) {
        gamepad.allowsRotation = true
        gamepad.reportsAbsoluteDpadValues = true

        // Touch surface position -> direct movement.
        gamepad.dpad.valueChangedHandler = { [weak self] _, xValue, yValue in
            guard let self = self else { return }

            let touching = abs(xValue) > 0.05 || abs(yValue) > 0.05

            if touching {
                self.isTouchingPad = true
                self.moveX = CGFloat(xValue)
                self.moveY = CGFloat(yValue)
            } else {
                self.isTouchingPad = false
                self.moveX = 0
                self.moveY = 0
            }
        }

        // Click (press) touch pad -> fire
        gamepad.buttonA.valueChangedHandler = { [weak self] _, _, pressed in
            if pressed {
                self?.delegate?.inputFire()
            } else {
                self?.delegate?.inputStopFire()
            }
        }

        // Play/Pause -> tap cycles facing direction, hold boosts.
        // Facing changes on release so a hold that becomes a boost doesn't also turn the chopper.
        gamepad.buttonX.valueChangedHandler = { [weak self] _, _, pressed in
            guard let self = self else { return }
            if pressed {
                self.playPauseHoldTriggeredBoost = false
                let work = DispatchWorkItem { [weak self] in
                    guard let self = self else { return }
                    self.playPauseHoldTriggeredBoost = true
                    self.delegate?.inputBoost()
                }
                self.playPauseHoldWorkItem = work
                DispatchQueue.main.asyncAfter(deadline: .now() + Self.playPauseHoldDuration, execute: work)
            } else {
                self.playPauseHoldWorkItem?.cancel()
                self.playPauseHoldWorkItem = nil
                if !self.playPauseHoldTriggeredBoost {
                    self.cycleFacing()
                }
            }
        }

        // Menu button -> pause
        gamepad.buttonMenu.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.delegate?.inputPause() }
        }
    }

    private func cycleFacing() {
        let directions: [FacingDirection] = [.right, .left, .forward]
        let direction = directions[facingCycleIndex % directions.count]
        facingCycleIndex += 1
        delegate?.inputFacingChanged(direction)
    }

    deinit {
        playPauseHoldWorkItem?.cancel()
        NotificationCenter.default.removeObserver(self)
    }
}
