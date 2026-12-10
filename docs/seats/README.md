# Seats

The standing roles agent sessions take in this repository, run by the seats kit
(agent-seat-blueprints). A seat is a standing job one session holds, with a written job description
(its priming, below) and a notes file it keeps between sessions. A session takes a seat with
`/seats:seat NAME`, one session per seat.

The kit is tracked here: `.blueprints.toml` declares the seats and `.claude/settings.json` pins the
kit's plugin, so every clone loads it. Who may instruct the seats is the team file on the
organisation's desk, not in this public repository.

| Seat | Role (the kit's) | Owns | Priming | Notes |
|---|---|---|---|---|
| `lead` | `lead` | `docs/ROADMAP.md`, `docs/DECISIONS.md`, the app, its tests, scripts and docs | [LEAD.md](LEAD.md) | [LEAD_NOTES.md](LEAD_NOTES.md) |

The lead pushes `main` as a fast-forward, never a force. Nobody but the owner tags, releases or
uploads to the Connect IQ store.
