# Choplifter: River of Hope

A playable twenty-mission helicopter rescue campaign in two chapters for Apple TV, built with Swift and SpriteKit. Pilot callsign **Lantern** from the first valley evacuation, through a storm-swept carrier extraction, to the lantern-lit bay at the end of the Mekong Crossing.

![Title screen](docs/screenshots/title.png)

## Play

Shoot camp doors to release the survivors. Stop firing, land beside them, and let them board. Carry up to 16 people per lift. Return to Haven (the carrier on river missions) to unload and repair. Finish all four camps to continue the story. Friendly fire, unsafe landings, enemy patrols, and water are dangerous.

Each sortie has a briefing, radio introduction, and story handoff. Scores, lives, rescue totals, and jeep kills carry between missions. River of Hope land missions (1–10) allow at most one active jeep per level number (one in level 1, two in level 2); Mekong Crossing missions (11–20) cap each enemy type separately; replacements can arrive after a jeep is destroyed. The results screen shows **Jeeps Destroyed** for the run. Pilot profiles retain mission unlocks, best scores, badges, and rank. A pilot enlisted as **AK** (any case) has every mission and song unlocked and flies in god mode: enemy fire does no damage and the helicopter cannot ditch. Returning pilots enter their mission board directly; select **Pilots** from the board to change pilot.

| Input | Controller | Siri Remote | Keyboard |
|---|---|---|---|
| Fly / navigate | Stick / D-pad | Swipe | WASD / arrows |
| Fire / select | A | Click | Space / Return |
| Boost | B | Double-swipe up, left, or right | B |
| Drop bomb | — | Double-swipe down or double-tap | — |
| Aim | LB / RB | Flight direction | Q / E / F |
| Pause | Menu | Menu | P / Escape |

## Music collection

Every reached level unlocks one song for the current pilot, starting with **All Along the Watchtower (8-bit)**. Earned songs loop together and stay unlocked when replaying earlier missions. Move down past the mission board to **Music Collection** to browse album covers and choose a song. Future records reveal themselves as you progress. Mission 11 unlocks **My Life, My Rules** by DJ Elynzoo. Missions 12–20 unlock 8-bit remixes of 1980s songs. See the [soundtrack and sources](docs/SOUNDTRACK.md).

## Environments

Every mission has its own panorama, with two desert storms, two beach landings, two jungle rivers, two ruined cities, and two rural villages. Ground colors, foliage, and weather follow the environment. The second chapter, **Mekong Crossing** (missions 11–20), adds Vietnam- and Cambodia-inspired settings (rice terraces, temple ruins, a stilt village on the delta, limestone highlands and a fishing coast), plus four enemies: attack drones, heavy bombers, flak guns and missile trucks. The mission board shows one chapter per page; move left or right past the edge of the grid to turn the page. See the [level assignments, artwork, and prompts](docs/ENVIRONMENTS.md).

## Boss milestones

Levels 5 and 10 include a required boss fight; Mekong Crossing has no bosses. Level 5 introduces **Ironclad**, an armored river gunboat; level 10 introduces **Storm Crow**, a heavy attack helicopter. Rescue the survivors and defeat the boss to clear either mission. The mission board and briefing identify these milestones.

Bosses mark their aim before firing, then leave a recovery window. At half health they enter a faster second phase with wider volleys. Bombs deal six times a bullet's damage. Boss damage persists if you lose a helicopter, and base repairs remain available. Reinforcements and ordinary enemy weapons pause while the boss is engaged. Defeating Ironclad awards 5,000 points; Storm Crow awards 10,000.

## Build

Open `ChopLifter.xcodeproj`, select the `ChopLifter` scheme and an Apple TV simulator or device, then Run. The installed app is named **River of Hope**. Generated art is bundled locally; gameplay requires no network connection.

Debug launch arguments: `-startLevel 1` opens a mission directly; `-briefingLevel 5` previews a briefing. Use `-startLevel 0 -briefingLevel 0` for the normal title flow.

## Validation

The regression suite covers all twenty worlds, the Mekong Crossing enemies and chapter paging, and island landing surfaces, menu/briefing/back navigation, score/life carryover, four actual boarding-and-unloading trips, mission unlocks, final campaign results, pause/resume, asset resolution, and a fix for survivors boarding a full or airborne helicopter.

The test harness uses an isolated app identifier and project under `/tmp`, preserving the main project's signing and pilot data. Requires the Ruby `xcodeproj` gem.

```sh
ruby tools/setup_campaign_tests.rb
xcodebuild -project /tmp/choplifter-campaign-tests/ChopLifter.xcodeproj \
  -scheme CampaignValidation -destination 'platform=tvOS Simulator,name=Apple TV 4K (3rd generation) (at 1080p)' \
  -derivedDataPath /tmp/choplifter-campaign-tests/build \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test
```

See [art direction, campaign and asset prompts](docs/ART_DIRECTION.md). Campaign raster artwork was generated using the built-in image generation tool; the music collection uses the original album covers. Olive military jeeps now match the helicopter, with smaller crew, articulated gun tracking, recoil and suspension movement.

All rights reserved.
