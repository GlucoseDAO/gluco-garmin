# Decisions

The calls settled with the maintainer, one section each, `## Dn — the call (date)`, newest last: what
was decided, why, and the alternative it rejected. A call is never edited after the fact; a later one
that changes it says which it amends.

## D1 — Adopt the seats kit with one seat, `lead`, tracked (2026-12-10)

The owner adopted the seats kit at v0.1.255 with one seat, `lead`: "lead only". Rejected: a
`correspondence` seat beside it, while the app has no users and no store listing; to be added then.
The kit's files are tracked (every clone loads the plugin), since the owner is the only author;
rejected: an overlay as the Android repository runs, which keeps the kit off other people's clones.
The seat runs on the cluster's login node, in the owner's organisation, its team file on the desk.
Its grant includes pushing `main` as a fast-forward, as the Android repository's lead has. The team
is open to the organisation's people at the standing the desk gives one who joins, since the seat
works on synthetic demo data, not one person's records. `AGENTS.md` stays the rules file; the kit's
`CLAUDE.md` template was not laid.

## D2 — The lead follows GlucoPhone's releases and shares the Wear OS watch requirements (2026-12-10)

The owner: the lead "has to be compatible with latest glucophone releases and it should share the same
requirements to the watch with wearos". The lead is woken by the Android repository's lead and
correspondence seats, and watches its tags and its spec's commits. The spec's W1 to W13 hold for the
Garmin app as for Wear OS; a requirement Garmin cannot meet is a spec change proposed there. Rejected:
a Garmin-only requirement list here, which would drift from the Wear OS app's. Landing goes straight to
`main`: "push to main, no prs".

## D3 — Screenshots are JPGs in the repository, embedded in README (2026-12-10)

The owner: "If I ask to have screenshots in readme they must be on the repo as jpg-s and inserted in
markdowns". Every simulator capture is saved as `docs/images/screenshots/<device>-<surface>.jpg` with
demo data only, and is added to `README.md`'s Screenshots table in the same commit, which is pushed to
`main`. Rejected: PNGs, and images kept only in a session's scratch space or linked from elsewhere.
