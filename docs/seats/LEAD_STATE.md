**Gluco Garmin, where it stands** (2026-12-12)

The watch app, glance and data field compile for all six target watches and pass their tests in the Garmin simulator ✅. A phone message has been shown end to end in the simulator. GlucoPhone's full build carries the phone side from full-v0.1.29 ✅. Nothing has run on a real watch yet ⏳.

- Tests: 18 of 18 pass on each of the six watches, the shared watch-link vectors included (simulator only).
- Screenshots: all six watches are in the README: https://github.com/GlucoseDAO/gluco-garmin#screenshots
- Alarm and field text stays inside the round screen; it was cut off on the Forerunner 265 ✅ (RM5).
- Alarm storage is bounded, and the background service that takes phone data while the app is closed no longer crashes ✅ (RM9).
- An acknowledged alarm is resent while the app is closed, each time the phone sends data ✅ (RM8; tested, not yet seen on a watch).
- A fresh install waits for the phone instead of starting in demo, as the Wear OS app does; the demo is one menu item away ✅ (RM11).
- A new phone's alarms are no longer mistaken for the old phone's, which reuse the same IDs ✅ (RM12; tested; within four hours of a switch still possible).
- The app shows the unit beside the reading, as the shared requirements ask ✅ (RM13; README screenshots retaken).
- Short glances and fields show a current alarm too, in place of the age or as "High!" ✅ (RM10).
- The data field fits every multi-field layout of the fēnix 7, two to six fields ✅ (RM15; a clipped alarm in the bottom quarters fixed).
- GlucoPhone v0.1.21 to v0.1.33: compatible on the wire; the spec's new W14 (packages from the phone) is Wear OS only.

Next:
1. Try it on a real watch with GlucoPhone full-v0.1.29, the owner's step; waits on a sideload.
2. See an alarm acknowledged on the touch watches, by gluco-garmin/lead (RM15).
3. With glucowatch/builder, get the simulator's messages to the phone: phone to watch already works in their run; watch to phone is not heard yet (RM16).
