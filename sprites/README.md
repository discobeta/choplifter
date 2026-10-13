# Helicopter assets

The game uses the cleaned left-facing utility-helicopter body in
`ChopLifter/Assets.xcassets/heli_utility_body.imageset/heli_utility_body.png`.
The 2069 × 760 PNG retains its transparent background and original padding.
Its source is `utility-helicopter-reference.png`; the built-in image generation
edit prompt is recorded in `helicopter-cleanup-prompt.txt`.

`HelicopterSprite` in `Helicopter.swift` shares this art between gameplay,
the title screen, and promotion flybys. It preserves the source aspect ratio
and positions the main rotor, tail rotor, muzzle, exhaust, and landing skids
using normalized image coordinates. Rotors animate separately, keeping the
fuselage steady. The complete sprite is mirrored to face right.

The numbered `heli_left_*` / `heli_right_*` PNGs and sprite sheets directly
in this directory are the previous gray helicopter, retained as source art.
The `chopper`, `huey`, `huey2`, and `sprites-huey` directories are older art
experiments. These source directories are not bundled in the app.

# Jeep enemy

The ground enemy uses `ChopLifter/Assets.xcassets/jeep_gunner.imageset`, a
left-facing jeep with a soldier operating its mounted machine gun. Its source
is `jeep-reference.png`; generation and cleanup prompts are recorded in
`jeep-generation-prompts.txt`. The wheels and muzzle align to the PNG's padded
bounds. `Tank.swift` retains the shared vehicle class used by boats, while
ground units now render as jeeps and fire bullets.
