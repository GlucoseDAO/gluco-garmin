# Changelog

Newest first.

## Unreleased

- Watch link: the pinned copy synced from the Android trunk (a6d2910), still version 1; it adds the
  paragraph on the phone's `PhoneWatchSession`. The vectors and the test catalog came out unchanged.
  `scripts/sync_spec.sh` runs its Python through uv instead of the system `python3`. Ran: the sync
  script against an export of that commit; not compiled, the vectors not run (no device profiles yet).
- Seats: the seats kit adopted with one seat, `lead` (`docs/seats/`, `.blueprints.toml`), its plugin
  pinned at v0.1.255 in `.claude/settings.json`; `docs/ROADMAP.md`, `docs/CHANGELOG.md` and
  `docs/DECISIONS.md` started (D1). The lead follows GlucoPhone's releases and the shared watch requirements (D2).
