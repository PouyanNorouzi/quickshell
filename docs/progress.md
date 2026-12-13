# Progress log

Handoff log between sessions. Newest entry last. Each wave session reads
this first and appends a short entry at the end: what merged, what was
decided, what is left, anything surprising.

## 2026-12-13 — Wave 0 (tooling), in progress

Decisions made with the user:
- Rendering: one overlay window per screen draws frame + all panels as one
  shape (design.md, Rendering).
- Network: `Quickshell.Networking`; Wi-Fi built but hidden while there is no
  Wi-Fi device (this PC is wired only, `eno1`).
- Cadence: review after every wave; a new session per wave from wave 2 on.
- Allowed during development: the git repo, hidden headless test monitors,
  stopping dunst during notification tests (restart after), test frames on
  the real screens alongside Waybar.
- The user will install `wtype` for keyboard tests.

Verified: `hyprctl output create headless <name>` + `hyprctl eval
'hl.monitor({...})'` (not `hyprctl keyword`, which the Lua config rejects)
give a hidden 2560×1440 test monitor that `grim -o` can capture.
`hyprctl output remove <name>` restores everything.
