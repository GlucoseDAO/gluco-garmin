# Roadmap

Open work only, in order. Each item is a section `## RMn — name` with a line saying its state and its
owner. A done item leaves this file; `docs/CHANGELOG.md` says what landed.

Gaps against the spec's W1 to W13 come from a code-only read on 2026-12-10 (nothing compiled yet); each
cited line was checked against the source before it was written here.

## RM6 — On a watch

**State:** waits until 2026-12-19, to ask the owner whether it ran on a watch. **Owner:** the owner. Sideload, then what `README.md` lists for hardware: millisecond Longs
through native dictionaries, snapshot order and alarm receipts across source switches and restarts.

## RM7 — GlucoPhone's Garmin adapter

**State:** waits until 2026-12-15, to read glucowatch/builder's progress on the Garmin bridge, which the owner wants in GlucoPhone's next full release (2026-12-12); it is built in glucowatch-extra, not here. **Owner:** glucowatch/lead. This seat
answers questions on `docs/phone-adapter.md` and runs the shared vectors against each spec change.

## RM8 — Acknowledgements retried while the app is closed (W10)

**State:** unattended. **Owner:** lead. `GlucoApp.tick` (`source/watch/GlucoApp.mc:78`) sends pending
`alarm_ack`s only while the view is shown and demo is off, so an acknowledgement waits until the app is
next opened. W10: kept until the phone confirms it.

## RM9 — Bounded alarm state in storage (W9, W10)

**State:** unattended. **Owner:** lead. The `prompted` map (`source/shared/WatchState.mc:173-180`) and the alarm
history (`recordSnapshot`, `:116-134`) are never pruned. Keep the newest few IDs, at least the spec's
eight receipts.

## RM10 — Alarm shown on two-row glances and narrow fields (W9)

**State:** unattended. **Owner:** lead. The glance draws the alarm label only with three rows
(`source/watch/GlucoView.mc:141`), the field likewise (`source/field/GlucoFieldApp.mc:113`). W9 says
show it; a compact marker where text does not fit (`AlarmLogic.labels` gives the shortest, "High!").

## RM11 — Demo on by default on a fresh install (W4, W11)

**State:** unattended. **Owner:** lead. `demoEnabled()` reads true until the user chooses phone data
(`source/shared/WatchState.mc:195`), and `README.md` says so on purpose. W11 asks for an explicit
demo; the Wear OS app's behaviour is read first, and a difference either fixed here or proposed to the
Android repository's lead as a spec change.

## RM12 — Acknowledgements and alarm IDs scoped to the pairing (W10)

**State:** unattended. **Owner:** lead. The spec scopes them to the pairing (`docs/WATCH_LINK.md`, under
`ack_ids`); nothing in `source/` names one. On Connect IQ the app's storage belongs to one watch and the
phone app it talks to; write down whether that is the pairing, or what clears the state on a new phone.

## RM13 — Watch app: unit beside the value (W6)

**State:** unattended. **Owner:** lead. The app draws the unit on the age line
(`source/watch/GlucoView.mc:61-62`); W6 says next to the reading.

## RM14 — Optional light palette (W7)

**State:** waits until 2027-03-01, to ask whether a light surface is wanted. **Owner:** lead. The spec's light variant is optional and no
surface here is light.

## RM15 — Data field in multi-field layouts, on screen

**State:** unattended. **Owner:** lead. RM5 fitted each field line to the round screen by the field's place,
read from its obscurity flags, and tested the widths against the layouts in the device profiles
(`simulator.json`). Still to see on the simulator: the field in the two-, three- and four-field layouts
(Data Fields menu), and an alarm in a full-screen field after the label steps down. Also the alarm in the
full app on the touch watches (Venu 3, vívoactive 5), where neither Return nor a click picked "Use phone
data" in the simulator's menu.
