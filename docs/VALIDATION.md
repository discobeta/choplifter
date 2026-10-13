# Campaign validation

Validated on the 1080p Apple TV 4K simulator, tvOS 26.4, on September 24, 2026.

- Main `ChopLifter` Debug simulator build succeeded.
- Isolated `CampaignValidation` suite: **10 tests, 0 failures**.
- All ten missions instantiate, including island landing surfaces, storm weather, and final fleet encounters.
- All thirteen generated assets resolve from the compiled catalog.
- Four rescue trips exercise actual survivor walking, boarding, unloading, and mission completion: 64 rescued, zero lost, next mission unlocked.
- Campaign handoffs preserve score, lives, and rescue/loss totals, and present the next briefing.
- Title → mission board → briefing → back navigation passes.
- Final mission presents the ending and accumulated rescue result.
- Pause/resume preserves physics state.
- A survivor already walking to the helicopter waits when it takes off or fills up.
- Both river vehicle types initialize, aim, change direction, receive hit feedback, and sink.
- Briefing text stays inside the scene bounds across all ten missions.
- `git diff --check` passes.

The automated rescue test teleports the helicopter between camps while exercising the real boarding and unloading update loop. It is not a manual ten-mission playthrough. Hardware controller feel and physical Apple TV performance were not measured.

Screenshots from the running app are in [screenshots](screenshots/). The test runner can be recreated with `ruby tools/setup_campaign_tests.rb`; see the root README for the test command.
