# Lead seat — notes

First seated 2026-12-10 on the cluster's login node.

## Where things are

This machine's facts (SDK, Java, key path, container, display) are in `.git/info/lead-machine.md`, which is
untracked, because this notes file is public. Read it first on that machine.

## Plan order

RM5 first, as the owner asked for screenshots: the field showing a reading (Simulation > Phone App Message),
the forecast graph's faintness, then the other five targets. Then RM4 (tests on the other targets), RM8,
RM9, RM11 and RM12.

## What ran where

- Compiled: the app and the field, all six targets (2026-12-10).
- Simulator, fenix7: SDK tests 12/12, and screenshots of the glance, the full app and the field (in
  README).
- Watch: nothing yet.

## Inherited from the onboarding session (2026-12-10)

It is closed; everything open is this seat's. It left the SDK manager CLI, logged in as the owner, and
`imagemagick` and `xdotool` in `~/.pixi/bin` (unused). Kit issues it filed: #1086 (the adoption retro),
#1087 (the refused punch-in), #1095 (two sessions in one clone; this seat commented).

## Acting duties (since 2026-12-11)

- milestones (the pm's): the `state` post in `#gluco-garmin>state` is kept from `LEAD_STATE.md`
  (`watchdog.py keep lead state ...`); post one line in `#gluco-garmin>milestones` per landed result.
- upstream-index (the liaison's): nothing to watch, since the app has no package-index dependencies. Kept
  undeclared.

## GlucoPhone releases

Read through v0.1.33 and full-v0.1.33 (2026-12-13; 0.1.33 adds `scripts/garmin_sim_check.py`, glucowatch's tethered rig against this app in the simulator: phone to watch passes on the fr265, watch to phone hears nothing (answered 649674316: likely `registerForAppEvents` overriding per device), extra pin and spec unchanged; 0.1.30 the model list only; 0.1.31 pins extra fd72f39, a Wear OS ADB installer, `garmin/` and spec unchanged; 0.1.32 pins extra b0863b0, whose bridge (3807474) passes fresh data on at most once in 10 s, forces a reply at most once in 5 s unless its state changed, sends on a watch's connect, and sends off the main thread; the watch asks only on start, on a capability request, after a failed send and on Request update, and the app's and field's requests differ, so each is answered; spec unchanged). Spec synced at 9352aea (W14, optional, Wear OS only; not for Connect IQ).
full-v0.1.29 ships the Garmin bridge (glucowatch-extra d8e5aa1; RM7 done), read against this repository, not yet run.

## The owner's steps

- RM6: sideload onto a watch, once RM5 looks right.

## To file

- Seat-builder: LEAD.md says machine facts go in LEAD_NOTES.md, "never in a tracked file", but this
  notes file is tracked. Kept them in `.git/info` instead.
- Seat-builder: LEAD.md wants a W gap stated in `docs/WATCH_LINK.md`'s status, but that file is the
  pinned copy and is never edited here. The gaps live in the roadmap instead.
