# Pilot soundtrack collection

Each reached mission adds one record to the current pilot's looping soundtrack. Availability comes from the pilot's saved `highestUnlockedLevel`, so existing pilots receive the songs corresponding to their progress without a save migration. Replaying earlier missions retains every earned record. Switching pilots immediately restricts playback and manual skipping to the selected pilot's collection.

Open **Music Collection** by moving down past the bottom row of the mission board. Browse with the remote, stick, or arrow keys; Select/A plays an unlocked record. Unreached songs conceal their title and album artwork. Menu/B returns to the board. X or a Play/Pause tap skips through earned records; hold to pause or resume. Keyboard N skips and M pauses. Entering a mission starts that level's song, then cycles through all earned songs; a user pause is preserved.

| Level | Track | Original artist | Album artwork |
|---|---|---|---|
| 1 | All Along the Watchtower (8-bit · Omnigrad) | Jimi Hendrix | Electric Ladyland |
| 2 | Fortunate Son | Creedence Clearwater Revival | Willy and the Poor Boys |
| 3 | Proud Mary (8-bit) | Creedence Clearwater Revival | Bayou Country |
| 4 | Green River (8-bit) | Creedence Clearwater Revival | Green River |
| 5 | Down on the Corner (8-bit) | Creedence Clearwater Revival | Willy and the Poor Boys |
| 6 | Bad Moon Rising (8-bit) | Creedence Clearwater Revival | Green River |
| 7 | Carry On Wayward Son (8-bit) | Kansas | Leftoverture |
| 8 | The Final Countdown (8-bit) | Europe | The Final Countdown |
| 9 | Eye of the Tiger (8-bit) | Survivor | Eye of the Tiger |
| 10 | Take On Me (8-bit · UwUrGot) | a-ha | Hunting High and Low |

The first track uses the [exact Omnigrad recording requested](https://www.youtube.com/watch?v=-RYjp14nhJk). The tenth track uses the [requested Take On Me recording](https://www.youtube.com/watch?v=0Hu-SXxtWXc), completing the ten-song catalog alongside the eight existing bundled recordings. Those eight recordings are unchanged.

Album covers are the original artists' album artwork, not invented covers for the 8-bit arrangements. They were retrieved from Apple Music's album catalog and bundled at 600×600 pixels. Album pages, image URLs, and local asset names are recorded in [soundtrack-artwork-sources.json](soundtrack-artwork-sources.json). Audio and covers are local resources; playback and browsing do not require network access.

## Mekong Crossing (levels 11–20)

Level 11 opens with DJ Elynzoo’s [My Life, My Rules](https://www.youtube.com/watch?v=hkl72VEvxG0). Levels 12–20 use chiptune remixes from the local `Music/80's 8 Bit Chiptune/` collection.

| Level | Track — original artist, year | File |
|---|---|---|
| 11 | My Life, My Rules — DJ Elynzoo | `my-life-my-rules.mp3` |
| 12 | Never Gonna Give You Up (8-bit) — Rick Astley, 1987 | `never-gonna-give-you-up-8bit.mp3` |
| 13 | Money for Nothing (8-bit · Raxlen Slice) — Dire Straits, 1985 | `money-for-nothing-8bit.mp3` |
| 14 | Rockit (8-bit · Raxlen Slice) — Herbie Hancock, 1983 | `rockit-8bit.mp3` |
| 15 | Any Way You Want It (8-bit · Raxlen Slice) — Journey, 1980 | `any-way-you-want-it-8bit.mp3` |
| 16 | Paradise City (8-bit · Raxlen Slice) — Guns N' Roses, 1987 | `paradise-city-8bit.mp3` |
| 17 | We're Not Gonna Take It (8-bit · Raxlen Slice) — Twisted Sister, 1984 | `were-not-gonna-take-it-8bit.mp3` |
| 18 | Girls, Girls, Girls (8-bit · Raxlen Slice) — Mötley Crüe, 1987 | `girls-girls-girls-8bit.mp3` |
| 19 | Everybody Wants to Rule the World (8-bit · Raxlen Slice) — Tears for Fears, 1985 | `everybody-wants-to-rule-the-world-8bit.mp3` |
| 20 | Take My Breath Away (8-bit · Raxlen Slice) — Berlin, 1986 | `take-my-breath-away-8bit.mp3` |

Unlike the first chapter, these do not use the original album sleeves. Each cover is a 600×600 crop of that mission's panorama with the song title and remix credit, drawn by `tools/make_scenery.py`. To use different artwork, replace `cover.jpg` in the track's `album_<name>.imageset`.

To change a track, drop the mp3 into `ChopLifter/` and update that entry's `file`, `title`, `artist`, `album` and `artwork` in `MusicTrack.catalog` (`MusicManager.swift`); a new file name also needs adding to the Xcode target's resources.

The collection screen shows one chapter per page. Move left or right past the edge of the grid to turn the page.
