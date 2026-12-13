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

## RM14 — Optional light palette (W7)

**State:** waits until 2027-03-01, to ask whether a light surface is wanted. **Owner:** lead. The spec's light variant is optional and no
surface here is light.

## RM15 — Acknowledging an alarm on the touch watches, on screen

**State:** unattended. **Owner:** lead. The acknowledgement in the full app on the Venu 3 and vívoactive 5: since
RM11 the alarm reaches their screens (its labels fit), but Return does not acknowledge it there and a simulator
dialog stays over the middle; a key cannot pick a menu item there either, which takes a tap (`sim.sh` sends keys
and clicks on the simulator's menus, not on the watch screen). Also still unseen: a two-row field, which none of
the fēnix 7's nine layouts gives (each slot has three rows or one line).
