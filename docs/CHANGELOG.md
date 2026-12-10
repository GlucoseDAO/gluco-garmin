# Changelog

Newest first.

## Unreleased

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
