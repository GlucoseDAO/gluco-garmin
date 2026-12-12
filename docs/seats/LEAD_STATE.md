**Gluco Garmin, where it stands** (2026-12-12)

The watch app, glance and data field compile for all six target watches and pass their tests in the Garmin simulator ✅. A phone message has been shown end to end in the simulator. GlucoPhone's full build carries the phone side from full-v0.1.29 ✅. Nothing has run on a real watch yet ⏳.

- Tests: 17 of 17 pass on each of the six watches, the shared watch-link vectors included (simulator only).
- Screenshots: all six watches are in the README: https://github.com/GlucoseDAO/gluco-garmin#screenshots
- Alarm and field text stays inside the round screen; it was cut off on the Forerunner 265 ✅ (RM5).
- Alarm storage is bounded, and the background service that takes phone data while the app is closed no longer crashes ✅ (RM9).
- An acknowledged alarm is resent while the app is closed, each time the phone sends data ✅ (RM8; tested, not yet seen on a watch).
- A fresh install waits for the phone instead of starting in demo, as the Wear OS app does; the demo is one menu item away ✅ (RM11).
- GlucoPhone v0.1.21 to v0.1.31: compatible on the wire; the spec's new W14 (packages from the phone) is Wear OS only.

Next:
1. Try it on a real watch with GlucoPhone full-v0.1.29, the owner's step; waits on a sideload.
2. Close the gaps against the shared watch requirements, by gluco-garmin/lead: acknowledgements tied to the phone they were sent to, the alarm on small glances and fields, the unit beside the value (RM12, RM10, RM13).
3. See the data field in multi-field layouts on screen, by gluco-garmin/lead (RM15).
