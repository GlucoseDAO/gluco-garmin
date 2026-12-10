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
- Never commit the developer key or other secrets. Use one stable key to sign
  updates for your own installs and keep it outside the repository.
