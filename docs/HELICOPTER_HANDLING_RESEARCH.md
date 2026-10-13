# Helicopter handling overhaul

Research and code review: 2026-09-26. This is a proposed design; flight code has not been changed or playtested for this report.

## Recommendation

Build an **assisted, force-based 2D helicopter model**. The player commands rotor tilt and climb/descent intent; thrust, gravity, inertia, and drag determine motion. Preserve the current side-view rescue game and its controller, Siri Remote, and keyboard support.

The signature maneuver should be: accelerate with a visible nose-down attitude, carry momentum across the valley, pull back to flare, level into a hover, then settle onto the skids. Small corrections should feel precise; large inputs should make the aircraft commit to a maneuver.

This is a design recommendation informed by the sources below, not a claim that one universally best flight model exists. Fun, assist strength, and timing need hands-on validation, particularly on the actual Siri Remote.

## What the current code does

| Area | Evidence in the current working tree | Consequence |
|---|---|---|
| Motion | `Helicopter.applyMovement` adds input × speed × time directly to position. Normal speed is 350 scene points/second. | Full speed, stopping, and reversal are immediate. No flight velocity is retained. |
| Lift | `setupPhysics` disables gravity; movement subtracts 120 points/second only when vertical input is nonpositive. | Neutral sinks at 120; full down sinks at 470; full up climbs at 350. Crossing from zero to tiny positive input abruptly removes the entire sink term. |
| Attitude | `updateTilt` selects zero or ±12° at a 0.3 input threshold; boost selects ±18°. | Tilt decorates movement rather than causing it. Small stick input moves without tilting; large input does not produce proportionally more tilt. |
| Facing | Horizontal input changes facing immediately, subject to a 0.2-second cooldown. | Pulling back to brake also turns the aircraft around, preventing a readable nose-up flare. Shoulder-button facing can be overwritten by continued movement input. |
| Landing | `GameScene.update` lands at a height threshold when vertical input is nonpositive. `land()` immediately levels the artwork. | Horizontal speed, sink rate, and attitude do not determine landing quality. |
| Collision | A dynamic, nonrotating 117 × 57.2 physics body collides with ground while code also writes position. The artwork is 210 points wide. | A force model needs one owner for motion and an explicit relationship between the skids, artwork, and collision geometry. |
| Boost | Speed multiplies by 1.9 for 1.6 seconds; the remote can latch a direction. Flame, streaks, and increased rotor animation speed accompany it. | Boost changes velocity instantly and suggests jet propulsion. A neutral controller boost and a directional remote boost behave differently. |
| Input | Stick and D-pad write into the same `moveX/moveY`; the D-pad tests those shared values before accepting events. | A D-pad press can make its own release appear to be an active thumbstick, leaving movement latched. This is a code-path finding, not a reproduced hardware test. |
| Camera | Camera X follows helicopter X exactly, bounded by the world edges. | No view ahead of travel; introducing momentum will make advance visibility more valuable. |
| Timing | Frame delta is capped at 1/30 second. | Longer frames discard elapsed flight time. Forces and damping should be stepped consistently. |
| Tests | The campaign rescue test teleports between sites and calls `land()`. | It covers boarding/unloading, but cannot establish whether approaches and landings are flyable. |

Primary files: [Helicopter.swift](../ChopLifter/Helicopter.swift), [InputManager.swift](../ChopLifter/InputManager.swift), [GameScene.swift](../ChopLifter/GameScene.swift), [Constants.swift](../ChopLifter/Constants.swift), [CampaignTests.swift](../Tests/CampaignTests.swift).

## Relevant helicopter principles

**Cyclic changes thrust direction; collective changes blade pitch and thrust.** Normal governed operation keeps rotor RPM approximately constant while power changes with load. Our translation: horizontal input commands tilt; vertical input requests climb/descent through an assisted collective controller. Rotor sound should communicate load without a huge RPM jump. [FAA, Helicopter Flight Controls, pp. 3-2–3-3](https://www.faa.gov/sites/faa.gov/files/regulations_policies/handbooks_manuals/aviation/helicopter_flying_handbook/hfh_ch03.pdf)

**Acceleration and braking require attitude and power coordination.** The FAA describes forward cyclic with collective adjustment to accelerate while maintaining altitude, and aft cyclic with collective adjustment to slow. Our translation: preserve momentum and make opposite tilt the strongest way to brake; keep heading separate so the player can see the flare. [FAA, Basic Flight Maneuvers, p. 9-2 and approaches on pp. 9-17–9-18](https://www.faa.gov/sites/faa.gov/files/regulations_policies/handbooks_manuals/aviation/helicopter_flying_handbook/hfh_ch09.pdf)

**Rotor efficiency changes near the ground and with airflow.** Ground effect reduces hover power requirements near a surface; its strength depends on surface conditions and rotor height. Translational lift improves efficiency as the rotor enters cleaner air; effective translational lift commonly occurs around 16–24 knots. Our translation: later add small, smooth efficiency changes based on surface clearance and air-relative speed. The game has no established meters-per-point scale, so do not copy knots directly into scene-point thresholds. [FAA, Aerodynamics of Flight, ground effect and translational lift](https://www.faa.gov/sites/faa.gov/files/regulations_policies/handbooks_manuals/aviation/helicopter_flying_handbook/hfh_ch02.pdf)

**Assists can coexist with a helicopter flight model.** Bohemia's *Take On Helicopters* exposes auto trim, rough-landing tolerance, and wind influence through difficulty settings. This provides a useful precedent for retaining the same underlying model while adjusting player workload; it does not establish which settings will be most enjoyable here. [Official manual, difficulty settings, pp. 37–39](https://cdn.akamai.steamstatic.com/steam/apps/65730/manuals/TKOH_Manual.pdf?t=1361211269)

## First implementation: the changes that matter most

### 1. Momentum and tilt-driven thrust

Extract a small `HelicopterFlightModel` independent of SpriteKit rendering. State should include position, velocity, tilt, angular velocity, current thrust, and grounded/flying status. Put tunable values in one `FlightTuning` structure.

Use a damped attitude response: input sets a target tilt, angular acceleration moves toward that target, and angular damping prevents wobble. Start with one effective tilt shared by thrust and the body. Separate rotor-disc and fuselage lag only if the first version needs it; multiple layers of smoothing can make controls feel delayed.

In a coordinate system with positive Y up and positive theta tilting thrust toward screen right:

```text
relativeVelocity = velocity - windVelocity
drag = -linearDrag * relativeVelocity
       -quadraticDrag * length(relativeVelocity) * relativeVelocity

acceleration.x = thrust / mass * sin(theta) + drag.x / mass
acceleration.y = thrust / mass * cos(theta) - gravity + drag.y / mass

velocity += acceleration * fixedStep
position += velocity * fixedStep
```

Set the SpriteKit display angle to `-theta` with the current artwork conventions. Facing changes must not invert the world-space thrust vector. The equations are a deliberately simplified game model, not a full rotor simulation.

Drag should create a gradual speed equilibrium. A hard speed cap can be a distant safety bound, but should not determine normal flight. Simultaneous climb and forward flight share finite thrust: diagonal input must not create independent full-speed motion on both axes.

### 2. Assisted collective and a useful neutral state

Keep the present two-axis mapping:

| Input | Proposed behavior |
|---|---|
| Left/right | Command proportional world-space rotor tilt. |
| Up/down | Command desired climb/descent rate; a bounded controller adjusts collective/thrust. |
| Vertical neutral | Arrest vertical motion gradually and sustain hover thrust; no abrupt fixed sink. |
| Horizontal neutral | Level the aircraft and coast briefly, then apply mild assisted braking. |
| Opposite horizontal input | Stronger braking through opposite tilt, followed by acceleration the other way if held. |
| Touch released | Same predictable neutral assistance; never retain the last touch as a permanent maneuver. |

The vertical assist can request acceleration from vertical-speed error, then calculate required thrust with tilt compensation: `T ≈ m * (g + requestedVerticalAcceleration) / cos(theta)`, subject to thrust and response limits. Compensate known drag as needed. Keep tilt far from 90°, bound the controller, and avoid integrator windup at the thrust limit.

This explicitly automates some pilot workload. It should preserve the physical consequences of limited power: at strong tilt or high payload, climb performance decreases. Neutral vertical control means zero desired vertical speed, not an instantaneous altitude lock. Default horizontal assistance should visibly command a small counter-tilt rather than secretly cancelling velocity.

Resolve input sources independently before selecting the active source; always process release and disconnect events. Use device-specific dead zones and a smooth response curve, preserving fine control near center. Treat X and Y as different commands, rather than blindly normalizing them as a movement vector. Shape keyboard/D-pad steps through the same attitude and thrust response, avoiding a second long input delay.

### 3. Separate heading from braking

Keep facing while braking. For automatic remote facing, change heading only when sustained opposite intent has brought horizontal speed near zero, or established travel in the new direction. Add hysteresis so hover corrections do not flip the sprite repeatedly. A brief turn animation can communicate the change without altering momentum.

Controller/keyboard facing commands should establish an explicit heading override that movement input does not immediately replace. Keep screen-relative steering consistent while flying backward. The current `.forward` command is rejected by `setFacing`; choose whether to support it or remove its binding/help text during the control pass.

### 4. Make landings part of flying

Determine touchdown from skid geometry crossing a valid surface. Evaluate velocity relative to that surface and aircraft attitude before resolving contact. Require the supported skid footprint to fit the island or carrier deck; the current center-X test alone is insufficient at an edge.

Use three outcomes: gentle touchdown and short settling; a recoverable hard landing with clear feedback; and a severe impact. Start generously. Do not introduce extra lives lost until the approach is controllable on all three input types. Boarding/unloading should require a settled supported state, and support must be re-evaluated if the aircraft slides off an edge.

Takeoff should result from increasing thrust beyond supported weight, with a small intentional input threshold. Reset velocity, angular state, thrust/assist state, and boost intent on respawn; cleanly hand motion ownership to crash animations on destruction.

### 5. Rework boost and flight feedback

Keep the boost button's purpose as a short escape maneuver, but express it as temporary extra available thrust and modest extra tilt authority. Ramp the effect in and out; momentum remains when it ends. Convert the remote's directional gesture into a bounded flight command that the player can countersteer. Reserve-power naming and presentation would fit better than the current large exhaust flame.

Do not expect the same 1.9× speed from a modest power increase. Recheck mission travel time and enemy escape windows when tuning the new model.

Add a load-sensitive rotor/engine sound layer, stronger downwash near surfaces, and a brief skid compression or dust cue at touchdown. Keep rotor animation RPM fairly stable in flight; use sound intensity/timbre and downwash to communicate effort. Any haptics should be optional on supporting controllers.

Give the camera modest look-ahead based on actual horizontal velocity, smoothly blended and clamped at map edges. Do not flip look-ahead simply because input reverses during braking. Preserve a clear view of the landing area and avoid camera bob during precision hovering.

## Initial tuning targets

These are unvalidated design starting points at the existing 210-point aircraft width and 350-point/second cruise scale. They are not specifications for a real helicopter. Tune measurable outcomes first, then derive force coefficients together.

| Property | Starting target |
|---|---|
| Normal full-input tilt | 22–28°; proportional below full input |
| Tilt response | Reach approximately 90% of a requested attitude in 0.25–0.40 seconds; little or no overshoot |
| Full-input acceleration | Reach 90% of normal cruise speed from hover in 1.2–1.8 seconds |
| Deliberate braking | Stop from roughly 350 points/second in 0.8–1.2 seconds, including attitude transition; roughly one aircraft length of advance planning |
| Neutral release | Brief coast, then assisted stop in about 1.5–2.5 seconds; tune overshoot by device |
| Climb/descent requests | Initially about +200 to +240 / −140 to −180 points/second, reached gradually |
| Thrust response | About 0.15–0.30 seconds to reach 90% of a changed request |
| Gentle landing envelope | Begin near horizontal speed <35, downward speed <45 points/second, and tilt <8°; measure usability before adding stricter consequences |
| Hover corrections | Small input should move a few points without forcing a facing change or takeoff/landing oscillation |
| Camera look-ahead | Roughly 120–200 points at cruise; smoothly reduced near zero speed |

Report acceleration and stopping curves from the prototype. If these targets conflict at the chosen gravity, drag, thrust, or tilt, adjust the parameter set coherently instead of adding hidden velocity changes to hit every number.

## Later additions, in order

1. **Payload:** let 16 passengers add a noticeable but modest mass increase, initially around 10–15% for gameplay. Assist should trim hover automatically; fixed maximum thrust leaves reduced climb reserve. This percentage is a tuning choice, not an estimate of actual aircraft loading.
2. **Ground effect:** a small smooth efficiency benefit close to valid surfaces, measured from rotor height. Fade by height and speed, account for surface coverage, and make it weak enough that landing does not turn into fighting an invisible spring.
3. **Translational lift:** a modest smooth efficiency improvement through low airspeed, with no sudden speed threshold. Validate interaction with hover assist before enabling it throughout the campaign.
4. **Wind:** predictable, visible gusts in later missions, evaluated through relative airspeed. Use environmental cues so drift is understandable.

Defer manual anti-torque pedals, detailed rotor flapping, vortex-ring-state penalties, and autorotation. These add substantial control or failure complexity to a side-view rescue game. They are not prerequisites for convincing acceleration, hover, or landing. Avoid random sway presented as realism.

## Integration and validation

Use a fixed flight step (start with 1/120 second) and an accumulator, with bounded catch-up work and render interpolation. Handle pause/resume by resetting timing so paused wall time is not simulated. Fixed stepping makes comparisons between render rates meaningful; it does not itself solve collisions. [Glenn Fiedler, Fix Your Timestep!](https://gafferongames.com/post/fix_your_timestep/)

Prefer the custom flight model as the sole owner of helicopter motion, since the game already has explicit island/water landing rules. SpriteKit can provide contact reporting through a synchronized body configured to avoid a second physical response. Do not combine custom gravity/integration with SpriteKit gravity/integration for the same aircraft. Resolve terrain crossing during each flight step and verify projectile/hostage contact delivery at the chosen SpriteKit body settings. Ground-body masks need review alongside the helicopter mask.

Implementation order:

1. Fix input arbitration; add flight state, attitude/thrust response, momentum, neutral assists, and configurable tuning. Add a debug flight overlay for velocity, tilt, thrust, and assist state.
2. Integrate skid/surface landing, water handling, heading, reset/crash ownership, and bounded boost. Test complete rescue trips using actual flight inputs.
3. Tune on the Siri Remote, gamepad, and keyboard; add camera/audio/downwash feedback. Rebalance combat and travel only after the flight behavior is stable.
4. Introduce payload and aerodynamic extras individually so their contribution can be assessed.

Validation must include:

- Scripted hover → acceleration → neutral coast → active braking → reverse trajectories at 30, 60, and 120 render FPS. Compare position, velocity, stopping distance, and landing outcome within defined tolerances; include a short frame hitch.
- Crossing neutral vertical input in both directions, slight thumbstick noise, D-pad press/release, disconnect, and remote release/click-to-fire without persistent steering.
- Opposite tilt while retaining heading; explicit heading override; gun direction and muzzle alignment through pitch and facing changes. Bomb drift currently depends on facing, so review inheritance of aircraft velocity too.
- Ground contact at gentle and severe speeds, rising aircraft near a surface, tilted skid contact, carrier/island edges, water touchdown, and repeated takeoff/landing without state chatter.
- Boost start/end/countersteering, pause/resume, death/respawn, boarding, unloading, and full payload.
- Existing campaign tests plus at least one integrated approach flown from above the landing zone. The current teleport-based rescue test remains useful for campaign logic.
- Human trials: hold a hover, clear an obstacle, flare at a marked pad, pick up passengers, and return under fire. Record overshoots, corrections, accidental boosts, landing success, and perceived responsiveness. Compare neutral-assist strengths in the same scenarios before choosing defaults.

Research supports the underlying mechanics. Only the prototype and these playtests can establish the final feel.
