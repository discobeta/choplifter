# Gameplay performance pass

Validated in the Apple TV 1080p simulator, tvOS 26.4, Debug configuration.

## Changes

- Jets now fire every 0.65 seconds of simulation time. Previously, a jet fired once per frame while in range, creating 60 projectiles per second at 60 FPS. The cooldown stops while gameplay is paused; destroyed/crashing jets cannot fire.
- Prisoners share four small sets of textured body parts. Walking, waving, facing, damage tinting, and boarding still animate independently. The textures are prepared before mission gameplay, and the cache has a fixed four-look limit.
- Island geometry is baked into sprites when building the mission. Palm crowns retain their sway actions. These textures belong to the scene and are released with it.
- Storm rain uses one particle emitter instead of 140 nodes running separate action sequences.
- HUD bars scale sprites instead of constructing new shape paths each frame. Labels only receive text when their displayed value changes.
- Boarding callbacks are installed once per survivor. Smoke emitters share a particle texture. Boost trails emit at a fixed 20 pairs per second instead of one pair every frame.
- The view explicitly targets 60 FPS and culls offscreen drawing. Debug builds accept `-performanceHUD` to show FPS, node count, and draw count during device playtesting.

## Crowded-mission comparison

The probe opens all four camps (64 survivors), holds one jet in firing range, suppresses new enemy spawns, and runs 120 updates at 1/60 second. The renderer is paused to make the entity counts reproducible; projectiles therefore remain present throughout the sample. Counts include all scene descendants, including offscreen nodes. Exact shape counts in the original version vary with randomly generated clothing.

| Scenario | Before | After |
| --- | ---: | ---: |
| Level 1 nodes | 2,826 | 1,118 |
| Level 1 vector shapes | 1,767 | 97 |
| Level 10 nodes | 3,330 | 1,261 |
| Level 10 vector shapes | 2,018 | 91 |
| Level 10 nodes running actions | 415 | 159 |
| Jet bullets created in two seconds | 120 | 4 |

These measure scene complexity and projectile load, not hardware FPS or total process memory. Actual frame pacing should be assessed on an Apple TV using the performance HUD and Instruments.

## Regression coverage

All 29 gameplay tests passed, including the corrected firing-timer checks at 30/60/120 updates per second. Land and storm mission screenshots were also inspected after the artwork changes.

`Tests/CampaignTests.swift` includes a crowded-mission rendering budget (under 1,500 nodes and 200 vector shapes), jet firing at 30/60/120 updates per second, and independent animation of cached prisoner rigs. The existing rescue, collision, boss, pause, progression, and soundtrack tests remain in place.

Create the simulator test harness with `ruby tools/setup_campaign_tests.rb /tmp/choplifter-performance-tests`, then run the `CampaignValidation` scheme with an available tvOS simulator destination. The rendering-budget test reproduces the crowded scenario above without asserting timing thresholds that depend on the test machine.
