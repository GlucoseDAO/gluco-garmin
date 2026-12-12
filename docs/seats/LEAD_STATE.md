**Gluco Garmin, where it stands** (2026-12-12)

The watch app, glance and data field compile for all six target watches and pass their tests in the Garmin simulator ✅. A phone message has been shown end to end in the simulator. Nothing has run on a real watch yet ⏳, and no GlucoPhone release carries the phone side yet ⏳.

- Tests: 14 of 14 pass on each of the six watches, the shared watch-link vectors included (simulator only).
- Screenshots: all six watches are in the README: https://github.com/GlucoseDAO/gluco-garmin#screenshots
- Alarm and field text stays inside the round screen; it was cut off on the Forerunner 265 ✅ (RM5).
- GlucoPhone v0.1.21 to v0.1.28: compatible on the wire (the watch link is unchanged since our sync).

Next:
1. The Garmin bridge in GlucoPhone's full build, by glucowatch/builder (the owner wants it in the next full release); waits on that build.
2. Try it on a real watch, the owner's step; waits on a sideload.
3. Close the gaps against the shared watch requirements, by gluco-garmin/lead: acknowledgements retried while the app is closed, bounded alarm storage, and demo off by default (RM8, RM9, RM11).
4. See the data field in multi-field layouts on screen, by gluco-garmin/lead (RM15).
