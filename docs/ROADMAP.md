# Roadmap

Open work only, in order. Each item is a section `## RMn — name` with a line saying its state and its
owner. A done item leaves this file; `docs/CHANGELOG.md` says what landed.

Gaps against the spec's W1 to W13 come from a code-only read on 2026-12-10 (nothing compiled yet); each
cited line was checked against the source before it was written here.

## RM6 — On a watch

**State:** waits until 2026-12-19, to ask the owner whether it ran on a watch. **Owner:** the owner. Sideload, with GlucoPhone
full-v0.1.29 or later on the phone (its Garmin bridge) and Garmin Connect Mobile, then what `README.md` lists for hardware: millisecond Longs
through native dictionaries, snapshot order and alarm receipts across source switches and restarts, and an
acknowledgement resent by the background service with the app closed (RM8; not reachable in the simulator).

## RM16 — Phone bridge against the simulator, tethered

**State:** waits until 2026-12-15, for glucowatch/builder's node and the emulator's adb serial (asked in
`#glucowatch>gluco-garmin`, 2026-12-12). **Owner:** lead, with glucowatch/builder. GlucoPhone's debuggable full
build with `files/garmin-tethered` uses Connect IQ's ADB route: `adb forward tcp:7381 tcp:7381` on the
simulator's host, then the simulator's Connection > Start (Ctrl-F1) with the watch app loaded. A snapshot from the
phone shown, an acknowledgement received by it; a step short of RM6, not a substitute.

## RM10 — Alarm shown on two-row glances and narrow fields (W9)

**State:** unattended. **Owner:** lead. The glance draws the alarm label only with three rows
(`source/watch/GlucoView.mc:148`), the field likewise (`source/field/GlucoFieldApp.mc:113`). W9 says
show it; a compact marker where text does not fit (`AlarmLogic.labels` gives the shortest, "High!").

## RM12 — Acknowledgements and alarm IDs scoped to the pairing (W10)

**State:** unattended. **Owner:** lead. The spec scopes them to the pairing (`docs/WATCH_LINK.md`, under
`ack_ids`); nothing in `source/` names one. On Connect IQ the app's storage belongs to one watch and the
phone app it talks to; write down whether that is the pairing, or what clears the state on a new phone.

## RM13 — Watch app: unit beside the value (W6)

**State:** unattended. **Owner:** lead. The app draws the unit on the age line
(`source/watch/GlucoView.mc:68-69`); W6 says next to the reading.

## RM14 — Optional light palette (W7)

**State:** waits until 2027-03-01, to ask whether a light surface is wanted. **Owner:** lead. The spec's light variant is optional and no
surface here is light.

## RM15 — Data field in multi-field layouts, on screen

**State:** unattended. **Owner:** lead. RM5 fitted each field line to the round screen by the field's place,
read from its obscurity flags, and tested the widths against the layouts in the device profiles
(`simulator.json`). Still to see on the simulator: the field in the two-, three- and four-field layouts
(Data Fields menu), and an alarm in a full-screen field after the label steps down. Also the acknowledgement
in the full app on the touch watches (Venu 3, vívoactive 5): since RM11 the alarm reaches the Venu 3's screen
(its labels fit), but Return does not acknowledge it there and a simulator dialog stays over the middle.
