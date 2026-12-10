# Lead seat — notes

First seated 2026-12-10 on the cluster's login node.

## Where things are

This machine's facts (SDK, Java, key path, container, display) are in `.git/info/lead-machine.md`, which is
untracked, because this notes file is public. Read it first on that machine.

## Plan order

RM1 (owner: device profiles) gates RM2, RM4 and RM5. Meanwhile, while unattended: RM3, RM8, RM9, RM11 and
RM12, written now and compiled once RM1 lands.

## What ran where

- Parser only: the whole app (before adoption).
- Compiled, simulator, watch: nothing yet.
- The spec sync was run 2026-12-10 against glucowatch a6d2910. The vectors came out unchanged and were not run.

## The owner's steps

- RM1: device profiles through Garmin SDK Manager.

## To file

- Seat-builder: LEAD.md says machine facts go in LEAD_NOTES.md, "never in a tracked file", but this
  notes file is tracked. Kept them in `.git/info` instead.
- Seat-builder: LEAD.md wants a W gap stated in `docs/WATCH_LINK.md`'s status, but that file is the
  pinned copy and is never edited here. The gaps live in the roadmap instead.
