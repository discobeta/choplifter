#!/usr/bin/env python3
"""Generate UH-1 Huey helicopter sprites in the style of the Vietnam War era.

Produces 7 rotor animation frames for left and right facing,
at 1x (569x262) and 2x (1138x524) resolutions, plus spritesheets.
"""

import json
import math
from PIL import Image, ImageDraw

# Match the existing sprite dimensions
W, H = 569, 262
FRAME_COUNT = 7

# Vietnam-era Huey colors
OD_GREEN = (87, 91, 48)         # Olive drab base
OD_DARK = (62, 66, 34)          # Shadow/dark olive
OD_LIGHT = (107, 112, 62)       # Highlight olive
OD_VERY_DARK = (45, 48, 25)     # Very dark areas
COCKPIT_GLASS = (140, 175, 195, 200)  # Tinted glass
COCKPIT_FRAME = (55, 58, 30)    # Window frame
SKID_COLOR = (70, 70, 65)       # Landing skid
SKID_LIGHT = (90, 90, 85)       # Skid highlight
ROTOR_COLOR = (50, 52, 45)      # Rotor blade
ROTOR_HIGHLIGHT = (75, 78, 68)  # Rotor blade highlight
EXHAUST = (60, 60, 55)          # Exhaust area
MARKINGS = (120, 125, 80)       # Faded markings
BLACK = (30, 30, 28)
TAIL_ROTOR_COL = (55, 57, 50)


def draw_huey_body(draw, facing_right=True, scale=1):
    """Draw the UH-1 Huey fuselage (facing right by default)."""
    s = scale
    # Offset to center the helicopter in the frame
    ox = int(80 * s)
    oy = int(30 * s)

    # --- TAIL BOOM ---
    # Long slender tail boom extending from the rear
    tail_pts = [
        (int(105 * s) + ox, int(105 * s) + oy),  # top connection to fuselage
        (int(30 * s) + ox, int(95 * s) + oy),     # top of tail boom (tapers)
        (int(10 * s) + ox, int(90 * s) + oy),     # tip top
        (int(10 * s) + ox, int(105 * s) + oy),    # tip bottom
        (int(30 * s) + ox, int(115 * s) + oy),    # bottom taper
        (int(105 * s) + ox, int(120 * s) + oy),   # bottom connection
    ]
    draw.polygon(tail_pts, fill=OD_GREEN, outline=OD_DARK)

    # Tail boom detail line (structural ridge)
    draw.line([
        (int(30 * s) + ox, int(105 * s) + oy),
        (int(100 * s) + ox, int(112 * s) + oy),
    ], fill=OD_DARK, width=max(1, int(s)))

    # --- VERTICAL STABILIZER (fin) ---
    fin_pts = [
        (int(18 * s) + ox, int(90 * s) + oy),
        (int(8 * s) + ox, int(55 * s) + oy),   # top of fin
        (int(5 * s) + ox, int(55 * s) + oy),
        (int(10 * s) + ox, int(90 * s) + oy),
    ]
    draw.polygon(fin_pts, fill=OD_GREEN, outline=OD_DARK)

    # --- HORIZONTAL STABILIZER ---
    hstab_pts = [
        (int(22 * s) + ox, int(98 * s) + oy),
        (int(5 * s) + ox, int(88 * s) + oy),
        (int(5 * s) + ox, int(92 * s) + oy),
        (int(22 * s) + ox, int(102 * s) + oy),
    ]
    draw.polygon(hstab_pts, fill=OD_DARK, outline=OD_VERY_DARK)

    # Small bottom stabilizer
    bstab_pts = [
        (int(25 * s) + ox, int(112 * s) + oy),
        (int(12 * s) + ox, int(120 * s) + oy),
        (int(12 * s) + ox, int(124 * s) + oy),
        (int(25 * s) + ox, int(116 * s) + oy),
    ]
    draw.polygon(bstab_pts, fill=OD_DARK, outline=OD_VERY_DARK)

    # --- TAIL ROTOR HUB ---
    tr_cx = int(12 * s) + ox
    tr_cy = int(76 * s) + oy
    tr_r = int(4 * s)
    draw.ellipse([tr_cx - tr_r, tr_cy - tr_r, tr_cx + tr_r, tr_cy + tr_r],
                 fill=OD_VERY_DARK, outline=BLACK)

    # --- MAIN FUSELAGE ---
    # The Huey has a distinctive boxy/rounded fuselage
    fuse_pts = [
        (int(105 * s) + ox, int(100 * s) + oy),   # rear top
        (int(180 * s) + ox, int(85 * s) + oy),    # engine deck rear
        (int(240 * s) + ox, int(72 * s) + oy),    # engine hump peak
        (int(270 * s) + ox, int(72 * s) + oy),    # transmission area
        (int(290 * s) + ox, int(78 * s) + oy),    # mast base area
        (int(310 * s) + ox, int(82 * s) + oy),    # forward deck
        (int(340 * s) + ox, int(88 * s) + oy),    # windshield base
        (int(370 * s) + ox, int(95 * s) + oy),    # nose
        (int(380 * s) + ox, int(105 * s) + oy),   # nose bottom front
        (int(375 * s) + ox, int(130 * s) + oy),   # chin
        (int(355 * s) + ox, int(145 * s) + oy),   # lower cockpit
        (int(320 * s) + ox, int(155 * s) + oy),   # belly front
        (int(270 * s) + ox, int(158 * s) + oy),   # belly mid
        (int(200 * s) + ox, int(155 * s) + oy),   # belly rear
        (int(150 * s) + ox, int(145 * s) + oy),   # lower rear
        (int(120 * s) + ox, int(130 * s) + oy),   # tail junction bottom
        (int(105 * s) + ox, int(120 * s) + oy),   # tail junction
    ]
    draw.polygon(fuse_pts, fill=OD_GREEN, outline=OD_DARK)

    # --- ENGINE HUMP / TRANSMISSION HOUSING ---
    # The distinctive raised area above the cabin
    hump_pts = [
        (int(210 * s) + ox, int(82 * s) + oy),
        (int(230 * s) + ox, int(72 * s) + oy),
        (int(270 * s) + ox, int(70 * s) + oy),
        (int(300 * s) + ox, int(75 * s) + oy),
        (int(310 * s) + ox, int(82 * s) + oy),
        (int(280 * s) + ox, int(85 * s) + oy),
        (int(240 * s) + ox, int(85 * s) + oy),
    ]
    draw.polygon(hump_pts, fill=OD_LIGHT, outline=OD_GREEN)

    # --- EXHAUST ---
    exhaust_pts = [
        (int(195 * s) + ox, int(80 * s) + oy),
        (int(185 * s) + ox, int(75 * s) + oy),
        (int(170 * s) + ox, int(78 * s) + oy),
        (int(175 * s) + ox, int(85 * s) + oy),
    ]
    draw.polygon(exhaust_pts, fill=EXHAUST, outline=OD_VERY_DARK)

    # --- CABIN DOOR OPENING ---
    # Huey's iconic open side door
    door_pts = [
        (int(230 * s) + ox, int(95 * s) + oy),
        (int(300 * s) + ox, int(90 * s) + oy),
        (int(305 * s) + ox, int(140 * s) + oy),
        (int(235 * s) + ox, int(148 * s) + oy),
    ]
    draw.polygon(door_pts, fill=OD_VERY_DARK)
    # Door frame
    draw.line([
        (int(230 * s) + ox, int(95 * s) + oy),
        (int(300 * s) + ox, int(90 * s) + oy),
    ], fill=OD_DARK, width=max(1, int(2 * s)))
    draw.line([
        (int(230 * s) + ox, int(95 * s) + oy),
        (int(235 * s) + ox, int(148 * s) + oy),
    ], fill=OD_DARK, width=max(1, int(2 * s)))
    draw.line([
        (int(300 * s) + ox, int(90 * s) + oy),
        (int(305 * s) + ox, int(140 * s) + oy),
    ], fill=OD_DARK, width=max(1, int(2 * s)))

    # Cabin floor visible through door
    draw.line([
        (int(235 * s) + ox, int(145 * s) + oy),
        (int(305 * s) + ox, int(138 * s) + oy),
    ], fill=OD_DARK, width=max(1, int(2 * s)))

    # --- COCKPIT / GREENHOUSE ---
    # Huey's distinctive large bubble windshield
    cockpit_pts = [
        (int(310 * s) + ox, int(88 * s) + oy),    # top rear
        (int(340 * s) + ox, int(92 * s) + oy),     # top front
        (int(370 * s) + ox, int(98 * s) + oy),     # nose top
        (int(378 * s) + ox, int(108 * s) + oy),    # nose
        (int(375 * s) + ox, int(125 * s) + oy),    # chin glass
        (int(355 * s) + ox, int(140 * s) + oy),    # lower
        (int(325 * s) + ox, int(148 * s) + oy),    # bottom rear
        (int(310 * s) + ox, int(145 * s) + oy),    # junction
    ]
    # Glass
    glass_img = Image.new('RGBA', (int(W * scale), int(H * scale)), (0, 0, 0, 0))
    glass_draw = ImageDraw.Draw(glass_img)
    glass_draw.polygon(cockpit_pts, fill=COCKPIT_GLASS)
    draw._image.paste(Image.alpha_composite(
        draw._image.copy().crop((0, 0, int(W * scale), int(H * scale))),
        glass_img.crop((0, 0, int(W * scale), int(H * scale)))
    ), (0, 0))

    # Cockpit frame dividers
    draw.line([
        (int(340 * s) + ox, int(92 * s) + oy),
        (int(340 * s) + ox, int(142 * s) + oy),
    ], fill=COCKPIT_FRAME, width=max(1, int(2 * s)))
    draw.line([
        (int(358 * s) + ox, int(96 * s) + oy),
        (int(360 * s) + ox, int(135 * s) + oy),
    ], fill=COCKPIT_FRAME, width=max(1, int(2 * s)))
    # Windshield top frame
    draw.line([
        (int(310 * s) + ox, int(88 * s) + oy),
        (int(370 * s) + ox, int(98 * s) + oy),
    ], fill=COCKPIT_FRAME, width=max(1, int(2 * s)))

    # --- FUSELAGE PANEL LINES ---
    draw.line([
        (int(150 * s) + ox, int(110 * s) + oy),
        (int(225 * s) + ox, int(105 * s) + oy),
    ], fill=OD_DARK, width=max(1, int(s)))
    draw.line([
        (int(150 * s) + ox, int(130 * s) + oy),
        (int(230 * s) + ox, int(135 * s) + oy),
    ], fill=OD_DARK, width=max(1, int(s)))

    # --- ARMY MARKINGS ---
    # Star insignia area (simplified)
    star_cx = int(180 * s) + ox
    star_cy = int(120 * s) + oy
    star_r = int(10 * s)
    draw.ellipse([star_cx - star_r, star_cy - star_r,
                  star_cx + star_r, star_cy + star_r],
                 outline=MARKINGS, width=max(1, int(s)))
    # Simple star shape
    for i in range(5):
        angle = math.radians(-90 + i * 72)
        x1 = star_cx + int(star_r * 0.7 * math.cos(angle))
        y1 = star_cy + int(star_r * 0.7 * math.sin(angle))
        angle2 = math.radians(-90 + ((i + 2) % 5) * 72)
        x2 = star_cx + int(star_r * 0.7 * math.cos(angle2))
        y2 = star_cy + int(star_r * 0.7 * math.sin(angle2))
        draw.line([(x1, y1), (x2, y2)], fill=MARKINGS, width=max(1, int(s)))

    # --- SKID LANDING GEAR ---
    # Front skid strut
    draw.line([
        (int(310 * s) + ox, int(152 * s) + oy),
        (int(305 * s) + ox, int(175 * s) + oy),
    ], fill=SKID_COLOR, width=max(2, int(3 * s)))
    # Rear skid strut
    draw.line([
        (int(210 * s) + ox, int(152 * s) + oy),
        (int(215 * s) + ox, int(175 * s) + oy),
    ], fill=SKID_COLOR, width=max(2, int(3 * s)))
    # Cross tube front
    draw.line([
        (int(305 * s) + ox, int(170 * s) + oy),
        (int(325 * s) + ox, int(165 * s) + oy),
    ], fill=SKID_COLOR, width=max(1, int(2 * s)))
    # Cross tube rear
    draw.line([
        (int(215 * s) + ox, int(170 * s) + oy),
        (int(195 * s) + ox, int(168 * s) + oy),
    ], fill=SKID_COLOR, width=max(1, int(2 * s)))
    # Main skid (long horizontal tube)
    draw.line([
        (int(185 * s) + ox, int(180 * s) + oy),
        (int(335 * s) + ox, int(180 * s) + oy),
    ], fill=SKID_COLOR, width=max(2, int(4 * s)))
    # Skid highlight
    draw.line([
        (int(185 * s) + ox, int(178 * s) + oy),
        (int(335 * s) + ox, int(178 * s) + oy),
    ], fill=SKID_LIGHT, width=max(1, int(1 * s)))
    # Skid front curve
    draw.arc([
        int(325 * s) + ox, int(170 * s) + oy,
        int(345 * s) + ox, int(185 * s) + oy,
    ], start=-10, end=90, fill=SKID_COLOR, width=max(2, int(3 * s)))
    # Skid rear curve
    draw.arc([
        int(175 * s) + ox, int(172 * s) + oy,
        int(195 * s) + ox, int(185 * s) + oy,
    ], start=90, end=190, fill=SKID_COLOR, width=max(2, int(3 * s)))

    # --- ROTOR MAST ---
    mast_x = int(275 * s) + ox
    mast_top = int(62 * s) + oy
    mast_bot = int(72 * s) + oy
    draw.rectangle([mast_x - int(3 * s), mast_top, mast_x + int(3 * s), mast_bot],
                   fill=OD_VERY_DARK, outline=BLACK)

    return mast_x, mast_top  # Return mast position for rotor drawing


def draw_rotor_blades(draw, mast_x, mast_y, angle_deg, scale=1):
    """Draw two-blade main rotor at a given angle."""
    s = scale
    blade_len = int(200 * s)
    blade_w = int(8 * s)

    angle_rad = math.radians(angle_deg)

    for offset in [0, 180]:  # Two blades, opposite
        a = math.radians(angle_deg + offset)
        # Blade tip
        tip_x = mast_x + int(blade_len * math.cos(a))
        tip_y = mast_y + int(blade_len * 0.15 * math.sin(a))  # Foreshortened vertically

        # Blade width perpendicular
        perp_a = a + math.pi / 2
        hw = blade_w // 2
        dx = int(hw * math.cos(perp_a))
        dy = int(hw * 0.15 * math.sin(perp_a))

        # Draw blade as polygon
        pts = [
            (mast_x - dx, mast_y - dy),
            (mast_x + dx, mast_y + dy),
            (tip_x + dx, tip_y + dy),
            (tip_x - dx, tip_y - dy),
        ]
        draw.polygon(pts, fill=ROTOR_COLOR, outline=ROTOR_HIGHLIGHT)

    # Rotor hub
    hub_r = int(6 * s)
    draw.ellipse([mast_x - hub_r, mast_y - int(hub_r * 0.5),
                  mast_x + hub_r, mast_y + int(hub_r * 0.5)],
                 fill=OD_VERY_DARK, outline=BLACK)


def draw_tail_rotor_blades(draw, angle_deg, facing_right, scale=1):
    """Draw the tail rotor blades (appears as disc from side)."""
    s = scale
    ox = int(80 * s)
    oy = int(30 * s)

    tr_cx = int(12 * s) + ox
    tr_cy = int(76 * s) + oy
    tr_len = int(14 * s)

    # Tail rotor - draw 2 blades
    for offset in [0, 90]:
        a = math.radians(angle_deg * 2 + offset)
        # Tail rotor is viewed edge-on so mostly vertical motion
        x1 = tr_cx + int(2 * math.cos(a) * s)
        y1 = tr_cy - int(tr_len * math.sin(a))
        x2 = tr_cx - int(2 * math.cos(a) * s)
        y2 = tr_cy + int(tr_len * math.sin(a))
        draw.line([(x1, y1), (x2, y2)], fill=TAIL_ROTOR_COL, width=max(2, int(3 * s)))


def generate_frame(frame_idx, facing_right=True, scale=1):
    """Generate a single helicopter frame."""
    w, h = int(W * scale), int(H * scale)
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Calculate rotor angle for this frame (distribute evenly)
    rotor_angle = (frame_idx * 360.0 / FRAME_COUNT)

    if not facing_right:
        # Draw facing right, then flip
        mast_x, mast_y = draw_huey_body(draw, facing_right=True, scale=scale)
        draw_tail_rotor_blades(draw, rotor_angle, facing_right=True, scale=scale)
        draw_rotor_blades(draw, mast_x, mast_y, rotor_angle, scale=scale)
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    else:
        mast_x, mast_y = draw_huey_body(draw, facing_right=True, scale=scale)
        draw_tail_rotor_blades(draw, rotor_angle, facing_right=True, scale=scale)
        draw_rotor_blades(draw, mast_x, mast_y, rotor_angle, scale=scale)

    return img


def generate_spritesheet(direction, scale=1):
    """Generate a spritesheet with all frames side by side."""
    w, h = int(W * scale), int(H * scale)
    sheet = Image.new('RGBA', (w * FRAME_COUNT, h), (0, 0, 0, 0))

    facing_right = (direction == "right")
    for i in range(FRAME_COUNT):
        frame = generate_frame(i, facing_right=facing_right, scale=scale)
        sheet.paste(frame, (i * w, 0))

    return sheet


def main():
    out_dir = "/Users/ak/workspace/servvox/games/choplifter/sprites-huey"

    # Generate individual frames
    for direction in ["left", "right"]:
        facing_right = (direction == "right")
        for i in range(FRAME_COUNT):
            # 1x
            frame = generate_frame(i, facing_right=facing_right, scale=1)
            frame.save(f"{out_dir}/heli_{direction}_{i}.png")
            print(f"  saved heli_{direction}_{i}.png")

            # 2x
            frame_2x = generate_frame(i, facing_right=facing_right, scale=2)
            frame_2x.save(f"{out_dir}/heli_{direction}_{i}@2x.png")
            print(f"  saved heli_{direction}_{i}@2x.png")

    # Generate spritesheets
    for direction in ["left", "right"]:
        # 1x
        sheet = generate_spritesheet(direction, scale=1)
        sheet.save(f"{out_dir}/spritesheet_{direction}.png")
        print(f"  saved spritesheet_{direction}.png")

        # 2x
        sheet_2x = generate_spritesheet(direction, scale=2)
        sheet_2x.save(f"{out_dir}/spritesheet_{direction}@2x.png")
        print(f"  saved spritesheet_{direction}@2x.png")

    # Combined spritesheet (left on top, right on bottom)
    sheet_left = generate_spritesheet("left", scale=1)
    sheet_right = generate_spritesheet("right", scale=1)
    combined = Image.new('RGBA', (W * FRAME_COUNT, H * 2), (0, 0, 0, 0))
    combined.paste(sheet_left, (0, 0))
    combined.paste(sheet_right, (0, H))
    combined.save(f"{out_dir}/spritesheet_combined.png")
    print("  saved spritesheet_combined.png")

    # Generate sprites.json
    sprites_json = {
        "sprite": "helicopter_huey",
        "frameSize": {"width": W, "height": H},
        "frameCount": FRAME_COUNT,
        "frameDuration": 0.03,
        "animations": {
            "fly_right": {
                "spritesheet": "spritesheet_right.png",
                "spritesheet_2x": "spritesheet_right@2x.png",
                "frames": list(range(FRAME_COUNT)),
                "loop": True,
            },
            "fly_left": {
                "spritesheet": "spritesheet_left.png",
                "spritesheet_2x": "spritesheet_left@2x.png",
                "frames": list(range(FRAME_COUNT)),
                "loop": True,
            },
        },
        "individualFrames": {
            "right": [f"heli_right_{i}.png" for i in range(FRAME_COUNT)],
            "left": [f"heli_left_{i}.png" for i in range(FRAME_COUNT)],
            "right_2x": [f"heli_right_{i}@2x.png" for i in range(FRAME_COUNT)],
            "left_2x": [f"heli_left_{i}@2x.png" for i in range(FRAME_COUNT)],
        },
    }

    with open(f"{out_dir}/sprites.json", "w") as f:
        json.dump(sprites_json, f, indent=2)
    print("  saved sprites.json")

    print(f"\nDone! Generated {FRAME_COUNT * 4 + 5} files in {out_dir}")


if __name__ == "__main__":
    main()
