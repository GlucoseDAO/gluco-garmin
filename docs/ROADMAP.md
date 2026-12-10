# Roadmap

Open work only, in order. Each item is a section `## RMn — name` with a line saying its state and its
owner. A done item leaves this file; `docs/CHANGELOG.md` says what landed.

Gaps against the spec's W1 to W13 come from a code-only read on 2026-12-10 (nothing compiled yet); each
cited line was checked against the source before it was written here.

## RM4 — SDK tests on the simulator, every target

State: unattended. Owner: lead. Passed on `fenix7` on 2026-12-10, the shared vectors included (12 of 12);
the other five targets are still to run.

## RM5 — Screenshots of the app, glance and field on the smallest screen

State: unattended. Owner: lead. On `fenix7` the simulator opens the glance (captured, demo data), not the
full app: reaching the app needs a key press, and the image has no input tool. The data field's capture
shows a blank band where "Waiting for phone" should be; find whether the field needs a running activity
in the simulator or does not draw. Then check clipped unit, age and alarm text and the forecast layout.
No drawing path is tested today: these screenshots are the check for W3, W5, W7 and W8 on screen.

## RM6 — On a watch

State: after RM5. Owner: the owner. Sideload, then what `README.md` lists for hardware: millisecond Longs
through native dictionaries, snapshot order and alarm receipts across source switches and restarts.

## RM7 — GlucoPhone's Garmin adapter

State: built in the Android repository by its lead. Owner: glucowatch/lead. This seat
answers questions on `docs/phone-adapter.md` and runs the shared vectors against each spec change.

## RM8 — Acknowledgements retried while the app is closed (W10)

State: unattended. Owner: lead. `GlucoApp.tick` (`source/watch/GlucoApp.mc:78`) sends pending
`alarm_ack`s only while the view is shown and demo is off, so an acknowledgement waits until the app is
next opened. W10: kept until the phone confirms it.

## RM9 — Bounded alarm state in storage (W9, W10)

State: unattended. Owner: lead. The `prompted` map (`source/shared/WatchState.mc:173-180`) and the alarm
history (`recordSnapshot`, `:116-134`) are never pruned. Keep the newest few IDs, at least the spec's
eight receipts.

## RM10 — Alarm shown on two-row glances and narrow fields (W9)

State: unattended, after RM5. Owner: lead. The glance draws the alarm label only with three rows
(`source/watch/GlucoView.mc:132`), the field likewise (`source/field/GlucoFieldApp.mc:104-109`). W9 says
show it; a compact marker where text does not fit.

## RM11 — Demo on by default on a fresh install (W4, W11)

State: unattended. Owner: lead. `demoEnabled()` reads true until the user chooses phone data
(`source/shared/WatchState.mc:195`), and `README.md` says so on purpose. W11 asks for an explicit
demo; the Wear OS app's behaviour is read first, and a difference either fixed here or proposed to the
Android repository's lead as a spec change.

## RM12 — Acknowledgements and alarm IDs scoped to the pairing (W10)

State: unattended. Owner: lead. The spec scopes them to the pairing (`docs/WATCH_LINK.md`, under
`ack_ids`); nothing in `source/` names one. On Connect IQ the app's storage belongs to one watch and the
phone app it talks to; write down whether that is the pairing, or what clears the state on a new phone.

## RM13 — Watch app: unit beside the value (W6)

State: unattended, after RM5. Owner: lead. The app draws the unit on the age line
(`source/watch/GlucoView.mc:61-62`); W6 says next to the reading.

## RM14 — Optional light palette (W7)

State: waits until a light surface is wanted. Owner: lead. The spec's light variant is optional and no
surface here is light.
