# Changelog

Newest first.

## Unreleased

- The data field seen in every multi-field layout of the fēnix 7 (RM15): two, three (A, B, C), four (A, B, C),
  five and six fields, each with the synthetic high reading. Every line fits, and a one-line slot shows
  "10.5 ↗ High!" (RM10). The bottom quarters of "3 Fields C" and "4 Fields C" cut "High!" at the bezel; there
  the alarm now takes the age's row, which is wider. `sim.sh` gains `CIQ_CLICKS` (window clicks and
  `key:NAME` presses on the simulator's menus) and `CIQ_SCREEN=1` (the whole screen); a four-field screenshot is
  in the README. 18/18 on the fēnix 7, 12 builds.
- The alarm shows on short glances and fields too (RM10, W9). With room for two rows, a current alarm takes
  the age's row in its colour ("Warning: High", or "High!" where that does not fit); a current alarm's reading
  is at most 10 minutes old. A one-line field puts "High!" after the value where it fits. Before, only a
  three-row glance or field showed the alarm. The labels are tested (18/18 on all six simulators); the six
  targets' glances have three rows, so the two-row layout is still to be seen in a multi-field layout (RM15).
- The unit sits beside the reading in the app (RM13, W6): "7.0 mmol/L ↗" on one line, the unit small on the
  value's baseline and the arrow after it, centred together; the line below keeps only the age. Seen on all six
  simulators, in mmol/L and in mg/dL on the fēnix 7; the app screenshots are retaken (the two touch watches with
  the synthetic phone message, since a key cannot pick the menu's demo there).
- A new phone's alarms are not taken for the old phone's (RM12, W10). Connect IQ does not say which phone a
  message came from, and GlucoPhone numbers alarms from `a1` on each pairing. Before, a watch moved to a new
  phone could show that phone's first alarms as already acknowledged and not prompt for them, and could resend
  an old acknowledgement that the new phone would apply to its own alarm of the same ID. A remembered ID now
  counts only within four hours of that ID's own time, and an acknowledgement more than four hours older than
  the phone's latest snapshot is not resent. A new phone that reuses an ID within those four hours is still
  mistaken for the old one (docs/garmin-facts.md). A test covers it, and fails with no time limit; 18/18 passed
  on all six simulators.
- Demo only when chosen (RM11, W4, W11). A fresh install used to start in demo; it now waits for the phone,
  as the Wear OS app does (its D23: made-up numbers only when the person chose demo), and the spec's W4 says
  not to fill missing live data with demo data. "Waiting for phone" now comes with "Select: demo or update"
  (or "Select: menu" where that does not fit), and the menu's "Start demo" turns the labelled demo on. A test
  covers the default; 17/17 passed on all six simulators; seen on the fēnix 7 and Venu 3. The acknowledged-alarm
  capture needs two Returns before the message, no menu.
- Acknowledgements are retried while the app is closed (RM8, W10). The background service that takes the
  phone's snapshots now resends one pending acknowledgement each time, in turn, and exits when the send has
  finished; before, they went out only while the app was on screen. The SDK documents Communications for
  background services. A test covers the turn-taking (mutation-checked); 16/16 passed on all six simulators.
  Not seen running: leaving the app ends the simulator's session before a second message can be sent, so it
  is on RM6's hardware list.
- Alarm state in storage is bounded (RM9). The alarm history and the map of alarms already prompted keep
  the 16 newest IDs, room for the spec's eight receipts, the current alarm and those pending; an ID the
  phone lists again in `ack_ids` counts as new, so the receipts the phone still sends are kept. Pending
  acknowledgements keep the newest eight, as many as one snapshot can confirm. History entries now carry the
  time of the snapshot that named them; entries stored before are still read, and go first. A test covers it
  (mutation-checked); 15/15 passed on all six simulators, and the acknowledged alarm and the field on screen
  are as before.
- The background service no longer crashes when storage changes. `onStorageChanged` asked WatchUi to redraw
  in the background process, which may not use it (Permission Required, seen in the simulator's log), so
  the service that takes phone snapshots while the app is closed died after each write. The redraw now runs
  outside the background process only. With it, the acknowledged-alarm capture needs a fourth Return and 6 s
  between keys.
- Watch link synced from the Android trunk (9352aea), still version 1. It adds W14, packages installed from
  the phone; W14 is optional and only the Wear OS full build takes it. It does not apply here: a Connect IQ
  app is installed and updated through Garmin's store or a sideload, and the phone app cannot push one.
- GlucoPhone full-v0.1.29 carries the phone side (`GarminBridge`, glucowatch-extra d8e5aa1), so RM7 is
  done. Read against this repository: it addresses both app IDs, sends the snapshot as Connect IQ maps and
  hands the watch's messages to the phone's watch-link session. Not yet run against a watch (RM6).
- Text kept inside the round screen (RM5). On fr265 the full app's "Warning: High (Acknowledged)" was cut
  at both edges. The app now measures the round screen's width at the alarm line and draws the longest
  label that fits: "Warning: High (Acknowledged)", then "Warning High (Ack)", then "High (Ack)" ("High!"
  before an acknowledgement); "Select to acknowledge" steps down to "Select: ack". The data field places
  itself on the screen by the edges the bezel covers and checks each of its lines against the screen's width
  at that row, so a top, bottom or half-width field in a multi-field layout no longer draws into the bezel;
  where the value and unit do not fit it shows the value alone. Two tests cover the labels and widths (the
  field one was mutation-checked); 14/14 passed on all six simulators. Checked by eye on the simulator: the
  glance on the five larger targets, the full-screen field on all six (unchanged), and the acknowledged alarm
  on fenix847mm, fr265, fr965 and venu3. Multi-field layouts were checked by the widths their device profiles
  give, not on screen (RM15).
- `scripts/sim.sh`: `CIQ_KEYS` and `CIQ_AFTER` press keys before and after the phone message, and
  `CIQ_FRESH=1` clears the simulator's stored app state, so the app starts in demo with no alarm. The
  screenshots README shows the glances of the five larger targets and the fr265 acknowledged alarm.
- All six targets: the SDK tests passed 12/12 on the simulator for fenix847mm, fr265, fr965, venu3 and
  vivoactive5, as on fenix7. `README.md` shows each one's full app and data field with a synthetic
  reading. `sim.sh` finds the Phone App Message dialog by its title, because its position changes with
  the watch's window. Simulator only.
- Forecast graph readable at 260 px: 2-pixel dashes and points, dotted target lines across the graph
  (they were 5-pixel ticks), and the base reading as a dot in its colour. Built for all six targets; the
  tests passed and the app and glance were recaptured on the fenix7 simulator.
- Screenshots: the fenix7 data field showing a synthetic high reading, sent through the simulator's
  Phone App Message (`CIQ_MESSAGE` in `scripts/sim.sh`, template `docs/images/screenshots/snapshot-high.json`).
  First run of a phone message end to end: the simulator delivered it, the field validated it and
  showed 10.5 mmol/L, 2 min and Warning: High. Simulator only.
- Screenshots: the fenix7 data field ("Waiting for phone") in `README.md`. Its blank band was the
  simulator's "no data connection" dialog, raised because the field sends a request on load and no
  phone is attached. `scripts/sim.sh` now closes it with `CIQ_DISMISS=1`. Ran on the fenix7 simulator.
- Screenshots: the fenix7 full app in demo, in `README.md`. `scripts/sim.sh` takes `CIQ_GLANCE`
  (0: full app, 1: glance), the simulator's Glance Launch Mode. Ran on the fenix7 simulator in the image.
- Screenshots are JPGs in `docs/images/screenshots/`, embedded in `README.md` (D3, `AGENTS.md`);
  `scripts/sim.sh` writes a JPG by default.
- README shows the fenix7 demo screenshot; screenshots are kept as JPG.

- Screenshots: the fenix7 glance in demo, from the simulator, committed under
  `docs/images/screenshots/` with how it was made.
- First compile: the watch app and the data field build for all six targets with SDK 9.3.1. Fixed: a
  missing `Toybox.Lang` import (`GlucoInput.mc`, `LogicTests.mc`), the `getInitialView` and
  `getGlanceView` return types the SDK declares, and the field's manifest now carries the Background
  permission, because the shared modules are marked `:background`. The SDK tests passed on the `fenix7`
  simulator, 12 of 12, the shared vectors included. Not run on the other targets or on a watch.
- Scripts: `CIQ_IMAGE` runs `test.sh` and `sim.sh` inside an Apptainer image, for hosts whose C
  library is older than the simulator needs. The simulator window is found with `xwininfo`, not `xdotool`,
  and SDK 9.3.1's title, "CIQ Simulator", now matches. `test.sh` decides from the test log, because
  `monkeydo` exits 1 after a passing suite; checked by breaking a test on purpose, which failed the
  script. `sim.sh` captures after 20 seconds when the app's ready line does not come through `monkeydo`.
- Watch link: the pinned copy synced from the Android trunk (a6d2910), still version 1; it adds the
  paragraph on the phone's `PhoneWatchSession`. The vectors and the test catalog came out unchanged.
  `scripts/sync_spec.sh` runs its Python through uv instead of the system `python3`. Ran: the sync
  script against an export of that commit; not compiled, the vectors not run (no device profiles yet).
- Seats: the seats kit adopted with one seat, `lead` (`docs/seats/`, `.blueprints.toml`), its plugin
  pinned at v0.1.255 in `.claude/settings.json`; `docs/ROADMAP.md`, `docs/CHANGELOG.md` and
  `docs/DECISIONS.md` started (D1). The lead follows GlucoPhone's releases and the shared watch requirements (D2).
