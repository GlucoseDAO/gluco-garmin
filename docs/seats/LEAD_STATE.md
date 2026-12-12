**Gluco Garmin, where it stands** (2026-12-12)

The watch app, glance and data field compile for all six target watches and pass their tests in the Garmin simulator ✅. A phone message has been shown end to end in the simulator. Nothing has run on a real watch yet ⏳, and no GlucoPhone release carries the phone side yet ⏳.

- Tests: 12 of 12 pass on each of the six watches, the shared watch-link vectors included (simulator only).
- Screenshots: all six watches are in the README: https://github.com/GlucoseDAO/gluco-garmin#screenshots
- GlucoPhone v0.1.21 to v0.1.27: compatible on the wire (the watch link is unchanged since our sync).

Next:
1. The Garmin bridge in GlucoPhone's full build, by glucowatch/builder (the owner wants it in the next full release); waits on that build.
2. Try it on a real watch, the owner's step; waits on a sideload.
3. Check for clipped text in narrow fields and in alarm states, by gluco-garmin/lead (RM5).
4. Close the gaps against the shared watch requirements, by gluco-garmin/lead: acknowledgements retried while the app is closed, bounded alarm storage, and demo off by default (RM8, RM9, RM11).
