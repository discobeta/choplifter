# Choplifter: River of Hope

Operation Lantern is a fictional evacuation campaign across villages, ruined cities, deserts, jungle rivers, and beaches inspired by the supplied cinematic river-war reference. The core promise is rescue: **The river is their only way out. You are their ride home.**

The visual system uses weathered olive equipment, charcoal-green panels, warm ivory typography, amber signals, and realistic painted scenery. Live menu typography remains native SpriteKit text, keeping it sharp and readable on television. Helicopter rotors, walking survivors, weapons, rain, lightning, smoke, water, and combat effects animate in the engine.

## Project assets

The campaign raster assets were generated with the built-in image generation tool and copied into `ChopLifter/Assets.xcassets`. No generated-image cache path is required at runtime.

| Asset | Use | Generation prompt |
|---|---|---|
| `campaign_hero` | Animated title backdrop | [hero](art/hero-prompt.txt) |
| `campaign_jungle` | Original jungle reference | [jungle](art/jungle-prompt.txt) |
| `campaign_river` | Original river reference | [river](art/river-prompt.txt) |
| `campaign_helicopter` | Player aircraft, separately animated rotors | [helicopter](art/heli-prompt.txt) |
| `campaign_helicopter_turn` | Angled and front views for the seven-pose turn | [turn views](../sprites/helicopter-turn-prompts.txt) |
| `campaign_jeep` | Weathered olive patrol chassis and smaller driver | [jeep overhaul](../sprites/jeep-overhaul-prompts.txt) |
| `campaign_jeep_crew` | Separate gunner torso and mounted machine gun | [jeep overhaul](../sprites/jeep-overhaul-prompts.txt) |
| `campaign_outpost` | Rescue camps with opening doors | [outpost](art/hut-prompt.txt) |
| `campaign_palms` | Parallax vegetation | [palms](art/palm-prompt.txt) |
| `campaign_base` | Haven landing platform and medical tent | [base](art/base-prompt.txt) |
| `campaign_jet` | Enemy aircraft | [jet](art/jet-prompt.txt) |
| `campaign_brand` | tvOS and store app icons | [icon](art/icon-prompt.txt) |
| `campaign_shelf` | Standard and wide Top Shelf banners | [shelf](art/shelf-prompt.txt) |
| `campaign_carrier` | Rescue carrier and flight deck | [carrier](art/carrier-prompt.txt) |
| `campaign_boat` | Patrol boats and heavy dual-turret variants | [boat](art/boat-prompt.txt) |
| `campaign_blast` | Animated combat explosions | [blast](art/blast-prompt.txt) |

The jeeps share the helicopter's weathered olive finish. Their smaller gunner tracks targets independently of the driver, with articulated arms, recoil, muzzle flashes, animated wheel hubs and subtle suspension travel. The complete jeep rig and rescued people have been reduced a further 12%, with ground alignment and collision dimensions adjusted to match. The original jeep art remains in the catalog as an unused reference.

Rescued prisoners wear faded khaki, charcoal and muted striped clothing, with fabric repairs, exposed ankles, rubber sandals, bare heads and unkempt hair. These are stylized game characters: clothing cues draw on the [National Museum of the U.S. Air Force's Vietnam POW display](https://www.nationalmuseum.af.mil/Upcoming/Photos/igcategory/Other/igpage/78/igtag/Exhibits/) and the [Smithsonian's striped Hanoi prison clothing](https://americanhistory.si.edu/collections/object/nmah_1273004). Waving, walking and boarding remain articulated in SpriteKit.

The app icon catalogs are packaged from the generated branding with `swift -module-cache-path /tmp/choplifter-swift-cache tools/prepare_campaign_brand.swift`. The front and middle icon layers are transparent, with the complete illustration on the opaque back layer. Top Shelf variants preserve the generated artwork's proportions.

The ten mission panoramas now use individual `background_*` assets. See [environment assignments and generation prompts](ENVIRONMENTS.md). Night and weather are authored into each image rather than recoloring the same landscape.

## Campaign

Each mission has a read-at-your-own-pace briefing, a location/time, its own radio introduction, and an aftermath that leads into the next mission. The next sortie receives the current score, remaining lives, and rescue/loss totals. Promotions still appear when earned; the final mission ends with the campaign epilogue.

1. First Light — establish the rescue corridor.
2. Broken Streets — evacuate the ruined old city.
3. Silent Frequency — recover the desert signal team at night.
4. Dust Front — reach the camps beyond the sandstorm.
5. River Crossing — extract from flooded islands to the carrier.
6. Canopy Run — recover the convoy along the jungle tributary.
7. Ember Village — lift the field hospital survivors.
8. Last Transmission — recover the relay crew from the ruined harbor.
9. Dawn Corridor — complete the sunrise beach sweep.
10. The Long Way Home — cross the storm-battered outer beaches.

The rescue loop remains four camps and 64 survivors per mission, up to 16 passengers per lift. The navigation strip tracks the helicopter along the corridor and points to the next camp, waiting survivors, or Haven. Landings at Haven unload passengers and repair the aircraft.
