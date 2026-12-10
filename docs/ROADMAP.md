# Roadmap

Open work only, in order. Each item is a section `## RMn — name` with a line saying its state and its
owner. A done item leaves this file; `docs/CHANGELOG.md` says what landed.

Gaps against the spec's W1 to W13 come from a code-only read on 2026-12-10 (nothing compiled yet); each
cited line was checked against the source before it was written here.

## RM1 — Device profiles on the build machine

State: blocked: the owner's step, asked in the session 2026-12-10. Owner: the owner. The six targets'
profiles (`fenix7`, `fenix847mm`, `fr265`, `fr965`, `venu3`, `vivoactive5`) come only through Garmin SDK
Manager with a Garmin account. Sign in on a desktop, download them, copy the folders into
`~/.Garmin/ConnectIQ/Devices/` on the build machine. Everything compiled waits on this.

## RM2 — First compile of the app and the field, every target

State: after RM1. Owner: lead. `scripts/build.sh` for `all`; fix what breaks, each fix with what ran.

## RM3 — Simulator scripts that find the simulator

State: unattended, checked after RM1. Owner: lead. SDK 9.3.1's simulator titles its window "CIQ
Simulator", which `start_simulator` (`scripts/common.sh`) does not match. Where the host's C library is
too old for the simulator, the scripts need a way to run it in a container (a `CIQ_CONTAINER`-style
switch with a default of none), and that container needs `xdotool`.

## RM4 — SDK tests on the simulator, smallest screen

State: after RM2, RM3. Owner: lead. `scripts/test.sh` on `fenix7` (260 × 260), the shared vectors
included; then every target.

## RM5 — Screenshots of the app, glance and field on the smallest screen

State: after RM4. Owner: lead. `scripts/sim.sh`; check clipped unit, age and alarm text and the forecast
layout. No drawing path is tested today: these screenshots are the check for W3, W5, W7 and W8 on screen.

## RM6 — On a watch

State: after RM5. Owner: the owner. Sideload, then what `README.md` lists for hardware: millisecond Longs
through native dictionaries, snapshot order and alarm receipts across source switches and restarts.

## RM7 — GlucoPhone's Garmin adapter

State: after RM4; built in the Android repository by its lead. Owner: glucowatch/lead. This seat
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
