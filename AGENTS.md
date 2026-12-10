# Gluco Garmin

- Read [the watch link](docs/WATCH_LINK.md) before changing any wire or display behavior.
- `SPEC_VERSION` pins the Android repository's watch-link spec. Make and
  review a spec change in the Android repository first. Then sync this copy,
  the pin, fixtures, and the implementation as one change.
- Use only the bundled SDK documentation and samples for Garmin API behavior
  when working offline. Record the SDK version and source files in
  [Garmin facts](docs/garmin-facts.md).
- Keep protocol and display decisions testable without UI. Run the SDK tests
  and check the smallest screen when device profiles are available. Record
  separately what passed on the simulator and on hardware.
- Demo data must be synthetic and must work without an account or a network.
  Keep credentials and health data out of logs, fixtures, screenshots, and git.
- Screenshots are JPGs under `docs/images/screenshots/<device>-<surface>.jpg`, demo
  data only, embedded in `README.md`'s Screenshots table in the commit that adds them
  (DECISIONS D3).
- After landing anything the Android repository's seats use (screenshots, compatibility
  with a GlucoPhone release, a spec proposal), post a line in `#glucowatch>gluco-garmin`
  saying what landed and where. They cannot see sessions here (the owner, 2026-12-10).
- Never commit the developer key or other secrets. Use one stable key to sign
  updates for your own installs and keep it outside the repository.

## Seats

- Standing agent roles (seats) run here through the seats kit (agent-seat-blueprints), pinned in
  `.claude/settings.json` and declared in `.blueprints.toml`. Each seat's job description is under
  `docs/seats/`; the one seat is `lead`.
- `docs/ROADMAP.md` holds open work only, `docs/CHANGELOG.md` what landed, `docs/DECISIONS.md` the
  calls settled with the owner. Update them in the commit that changes what they describe.
- Never track `.leak_words` or `.leak_allow`, and never commit with `--no-verify`: the kit's leak gate
  reads them on each machine where seats commit.
