import GameController
import SpriteKit

class InputManager {

    weak var delegate: InputDelegate?

    /// Current movement values polled each frame by GameScene.
    private(set) var moveX: CGFloat = 0
    private(set) var moveY: CGFloat = 0

    /// Whether the Siri Remote touch surface is actively being touched.
    private(set) var isTouchingPad: Bool = false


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

        // Button X -> tap: next music track, hold: pause / resume music
        InputManager.bindTapOrHold(gamepad.buttonX,
            onTap: { [weak self] in self?.delegate?.inputNextTrack() },
            onHold: { [weak self] in self?.delegate?.inputToggleMusic() }
        )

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
    //   Play/Pause tap / hold   = next music track / pause and resume music.
    //   Double swipe down       = drop a bomb (double tap also works).
    //   Double swipe up / sides = boost toward that direction (UIKit gesture in GameScene).
    //   Facing follows the direction of travel, so the remote needs no aim button.
    //   Menu button             = pause menu (also delivered as a UIPress; see GameViewController).

    private func configureMicroGamepad(_ gamepad: GCMicroGamepad) {
        // Never let tvOS rotate the touch-surface axes to the remote's physical orientation:
        // when the remote is tilted, lying flat or picked up backwards that flips left and right.
        gamepad.allowsRotation = false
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

        // Play/Pause -> tap: next music track, hold: pause / resume music
        InputManager.bindTapOrHold(gamepad.buttonX,
            onTap: { [weak self] in self?.delegate?.inputNextTrack() },
            onHold: { [weak self] in self?.delegate?.inputToggleMusic() }
        )

        // Menu button -> pause
        gamepad.buttonMenu.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.delegate?.inputPause() }
        }
    }

    // MARK: - Tap / Hold

    /// Gives one button two actions: `onTap` fires on release after a short press, `onHold`
    /// fires once the button has been down for `holdDuration` (and the release is then ignored).
    static func bindTapOrHold(
        _ button: GCControllerButtonInput,
        holdDuration: TimeInterval = 0.45,
        onTap: @escaping () -> Void,
        onHold: @escaping () -> Void
    ) {
        var holdWork: DispatchWorkItem?
        var holdFired = false
        button.pressedChangedHandler = { _, _, pressed in
            if pressed {
                holdFired = false
                let work = DispatchWorkItem {
                    holdFired = true
                    onHold()
                }
                holdWork = work
                DispatchQueue.main.asyncAfter(deadline: .now() + holdDuration, execute: work)
            } else {
                holdWork?.cancel()
                holdWork = nil
                if !holdFired { onTap() }
            }
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
