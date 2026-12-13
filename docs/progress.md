# Progress log

Handoff log between sessions. Newest entry last. Each wave session reads
this first and appends a short entry at the end: what merged, what was
decided, what is left, anything surprising.

## 2026-12-13 — Wave 0 (tooling)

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

Tooling merged (`tools/`, `refs/`, see `tools/README.md`). Verified by the
orchestrator: lint catches unknown properties and unknown Theme members;
`snap.sh` + `pixel.sh` matched `#9d8cff` exactly; nothing left running.
- `import qs.config` style works in 0.3.2 with no qmldir files.
- `/usr/bin/qmllint` is Qt5 and useless; tools use `/usr/lib/qt6/bin/`.
- Mockup renders in `refs/` (native canvas 1440×810, plus ×1.78 scaled to
  2560×1440). Palette in `refs/palette.txt` matches design.md.
- `.claude/settings.json`: a PostToolUse hook runs `tools/lint.sh --fix` on
  every edited `.qml` (auto-formats, feeds lint errors back), plus an
  allowlist for the dev commands. Verified live.
- Next: wave 1 (1a Theme with Haiku 5.5 / low, then 1b foundation with
  Opus 5.5 / high), in this session.

## 2026-12-13 — Wave 1 (foundation), in progress

- 1a merged: `config/Theme.qml` (Haiku 5.5 / low). Names differ from the
  brief in two places, both forced by QML: `font.iconSize` /
  `font.osdIconSize` (the family is `font.icon`), and `textOnAccent`
  (`onAccent` is parsed as a signal handler).
- Lint fixes: the mirror copies files (symlinks hid the qmldir, causing a
  false singleton warning), and a new `on-property` check catches
  `property ... onFoo` names, which qmllint misses.
- 1b running: Opus 5.5 / high builds the frame, the overlay host, Panels +
  IPC, all stubs and `docs/contracts.md`.
