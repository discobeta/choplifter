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
