# Ten unique mission environments

Each of the ten missions has its own generated panorama. Every environment appears exactly twice, with different geography, architecture, or lighting. Mission numbers, save progression, music unlocks, rescue rules, and boss milestones retain their existing roles.

| Level | Mission | Environment | Variant / artwork | Prompt |
| --- | --- | --- | --- | --- |
| 1 | First Light | Rural village | [Rice paddies at sunrise](../ChopLifter/Assets.xcassets/background_village_1.imageset/background_village_1.png) | [Prompt](art/backgrounds/background_village_1.txt) |
| 2 | Broken Streets | City wrecks | [Ruined old city at sunset](../ChopLifter/Assets.xcassets/background_city_1.imageset/background_city_1.png) | [Prompt](art/backgrounds/background_city_1.txt) |
| 3 | Silent Frequency | Desert storm | [Moonlit dunes](../ChopLifter/Assets.xcassets/background_desert_1.imageset/background_desert_1.png) | [Prompt](art/backgrounds/background_desert_1.txt) |
| 4 | Dust Front | Desert storm | [Amber dust front and mesas](../ChopLifter/Assets.xcassets/background_desert_2.imageset/background_desert_2.png) | [Prompt](art/backgrounds/background_desert_2.txt) |
| 5 | River Crossing | Jungle river | [Misty limestone delta](../ChopLifter/Assets.xcassets/background_river_1.imageset/background_river_1.png) | [Prompt](art/backgrounds/background_river_1.txt) |
| 6 | Canopy Run | Jungle river | [Lowland tributary](../ChopLifter/Assets.xcassets/background_river_2.imageset/background_river_2.png) | [Prompt](art/backgrounds/background_river_2.txt) |
| 7 | Ember Village | Rural village | [Dusk field hospital settlement](../ChopLifter/Assets.xcassets/background_village_2.imageset/background_village_2.png) | [Prompt](art/backgrounds/background_village_2.txt) |
| 8 | Last Transmission | City wrecks | [Ruined harbor at night](../ChopLifter/Assets.xcassets/background_city_2.imageset/background_city_2.png) | [Prompt](art/backgrounds/background_city_2.txt) |
| 9 | Dawn Corridor | Beach landing | [Sunrise shoreline](../ChopLifter/Assets.xcassets/background_beach_1.imageset/background_beach_1.png) | [Prompt](art/backgrounds/background_beach_1.txt) |
| 10 | The Long Way Home | Beach landing | [Storm-battered outer islands](../ChopLifter/Assets.xcassets/background_beach_2.imageset/background_beach_2.png) | [Prompt](art/backgrounds/background_beach_2.txt) |

Generated with the built-in image generation tool, using one request per image. All ten outputs are copied into the project's asset catalog; runtime does not depend on the generation cache. Final prompts are stored in `docs/art/backgrounds/`.

The panoramas are 1672 × 941 pixels. Scrolling tiles share one texture for the active mission, and mirrored joins keep their edge pixels continuous. Each environment's background has fewer than 50 SpriteKit nodes. Desert dust uses one emitter with about 60 live particles; the storm coast retains the batched rain emitter. No additional physics bodies are needed for scenery.

Deserts, cities, and the open beach omit the jungle foreground palms. Villages use shorter, more widely spaced palms so their buildings remain visible. Ground palettes distinguish sand, urban rubble, earth, and jungle; dust uses warm haze. The unique artwork supplies its own lighting, so nighttime scenes no longer use a heavy blue tint over a reused daytime image.

Level 5 remains a river mission with the required Ironclad gunboat, while level 10 remains an island/carrier mission with Storm Crow. Level 6 flies along a landable jungle riverbank; level 9 flies along a landable beach. The mission board and briefings display the same assigned artwork as gameplay.

Validation: all 31 gameplay regression tests passed in the tvOS simulator, including unique asset resolution, exactly two missions per environment, scenery node budgets, and the existing crowded-mission performance checks. All ten in-game environment screenshots were captured and reviewed in `docs/screenshots/environment-level-1.png` through `environment-level-10.png`.


## Mekong Crossing (missions 11–20)

Five more environments drawn from Vietnam and Cambodia, again two missions each. These panoramas are not from the image generator: they are painted procedurally by `tools/make_scenery.py` (numpy and Pillow: layered noise ridges, gradients, reflections and silhouettes), so they are flatter and more illustrative than the ten river paintings. Rerun the script to regenerate them, or replace any `background_<environment>_<n>.png` in the asset catalog with new 16:9 art of about 1672 × 941 pixels.

| Level | Mission | Environment | Artwork | Terrain / weather | Enemy caps (jeeps · flak · missile trucks / jets · drones · bombers) |
| --- | --- | --- | --- | --- | --- |
| 11 | Green Terraces | Rice country | [Rice terraces at first light](../ChopLifter/Assets.xcassets/background_paddy_1.imageset/background_paddy_1.png) | Land | 5 · 0 · 0 / 2 · 2 · 0 |
| 12 | Moon Paddies | Rice country | [Flooded paddies under a full moon](../ChopLifter/Assets.xcassets/background_paddy_2.imageset/background_paddy_2.png) | Land, fireflies | 5 · 2 · 0 / 2 · 2 · 0 |
| 13 | Stone Towers | Temple ruins | [Sanctuary towers above the jungle](../ChopLifter/Assets.xcassets/background_temple_1.imageset/background_temple_1.png) | Land | 5 · 1 · 0 / 2 · 1 · 1 |
| 14 | Sundown Gate | Temple ruins | [Towers and moat at sundown](../ChopLifter/Assets.xcassets/background_temple_2.imageset/background_temple_2.png) | Land | 4 · 2 · 1 / 2 · 2 · 1 |
| 15 | Stilt Village | Delta | [River village in fog](../ChopLifter/Assets.xcassets/background_delta_1.imageset/background_delta_1.png) | Sea (carrier, sandbars), gunboats | boats / 2 · 3 · 1 |
| 16 | Mangrove Lanterns | Delta | [Mangrove channels at night](../ChopLifter/Assets.xcassets/background_delta_2.imageset/background_delta_2.png) | Land, fireflies | 5 · 2 · 1 / 2 · 3 · 0 |
| 17 | Limestone Valley | Highlands | [Limestone towers in valley mist](../ChopLifter/Assets.xcassets/background_highlands_1.imageset/background_highlands_1.png) | Land | 5 · 3 · 1 / 3 · 1 · 1 |
| 18 | Monsoon Ridge | Highlands | [Monsoon over the limestone](../ChopLifter/Assets.xcassets/background_highlands_2.imageset/background_highlands_2.png) | Land, rain and lightning | 6 · 2 · 2 / 2 · 2 · 1 |
| 19 | Dawn Shore | Coast | [Fishing shore at dawn](../ChopLifter/Assets.xcassets/background_coast_1.imageset/background_coast_1.png) | Land | 6 · 3 · 2 / 2 · 2 · 2 |
| 20 | Bay of Lanterns | Coast | [Limestone bay at night](../ChopLifter/Assets.xcassets/background_coast_2.imageset/background_coast_2.png) | Sea, warships | boats and warships / 3 · 3 · 2 |

The setting is evoked through landscape only (terraces, stilt houses, sampans, tiered sanctuary towers, karst hills); no real place, army or event is depicted. Caps live in `CampaignMission.enemies` (`Campaign.swift`); tuning values are in the "Mekong Crossing enemies" block of `Constants.swift`.

New enemies (`MekongCrossingEnemies.swift`):

- **Attack drone** (from 11): holds station beside the helicopter at its altitude and fires aimed shots. One hit destroys it. Like the ground guns, it holds fire while the helicopter is within 170 points of the ground.
- **Flak gun** (from 12): fixed emplacement near a camp. Its shell bursts into a ring of fragments where the helicopter was. It holds fire when the helicopter is within 170 points of the ground, so landings stay possible. Three hits.
- **Heavy bomber** (from 13): slow, high, four hits. Drops a bomb every half second on whatever is beneath it; unarmed otherwise.
- **Missile truck** (from 14): launches a rocket that steers toward the helicopter at a limited turn rate and flies slower than the helicopter, so flying away or boosting shakes it. Three hits.

Flak guns and missile trucks score like jeeps but do not count toward **Jeeps Destroyed**. The base's missiles engage all of them inside its radius. Foregrounds use the existing palms (rice country, coast) or a new sprite (`scenery_temple` stone pillars, `scenery_delta` mangroves, `scenery_highlands` bamboo); each environment has its own ground palette, and night rice and delta missions add a firefly emitter. Sea islands are recoloured for the brown river and the moonlit bay. There are no boss fights in this chapter.

Screenshots: `docs/screenshots/environment-level-11.png` through `environment-level-20.png`.
