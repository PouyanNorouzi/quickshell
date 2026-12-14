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

## 2026-12-13 — Wave 1a (theme) and lint fixes

- 1a merged: `config/Theme.qml` (Haiku 5.5 / low). Names differ from the
  brief in two places, both forced by QML: `font.iconSize` /
  `font.osdIconSize` (the family is `font.icon`), and `textOnAccent`
  (`onAccent` is parsed as a signal handler).
- Lint fixes: the mirror copies files (symlinks hid the qmldir, causing a
  false singleton warning), and a new `on-property` check catches
  `property ... onFoo` names, which qmllint misses.

## 2026-12-13 — Wave 1b (foundation)

Built: `shell.qml`, `modules/frame/` (Overlay, ReservedSpace, FrameShape,
Fillet, AttachedPanel, ScreenShell, DebugSurface), `services/Panels.qml` +
`Screens.qml`, stubs for every service, bar widget, panel module and
component, and `docs/contracts.md` (read that before building anything).
Old experiment files at the repo root are deleted.

Decisions:
- Shape: plain pieces in one window, all in `Theme.frame`: strips,
  Rectangles with per-corner radii for surfaces (extended under the frame),
  and `Fillet` (Shape, CurveRenderer) for the concave corners. Integer
  geometry, so pieces meet on whole pixels without seams. Radii clamp to
  half the current extent, so a growing panel starts as a smooth bump.
- Overlay on layer Top (fullscreen windows cover it, like Waybar).
  Reserve windows on layer Bottom, empty masks.
- Click outside: while a panel is open, every screen's mask is the whole
  screen and a press outside closes it. The press is consumed (it does not
  reach the window below). No HyprlandFocusGrab: it would take keyboard
  focus, which mouse-opened panels must not do.
- Keyboard: None / OnDemand (mouse-opened) / Exclusive (keybind or
  `needsKeyboard`). Esc closes.
- `KeepAwake`'s IdleInhibitor lives in the overlay (it needs a window).
- Extra stubs not in the brief: `Session` (power actions) and `Apps`
  (launcher search), so modules never run commands.

Verified: reserved [6,40,6,6] on the headless main screen; frame colour
exact; fillets and corners zoomed (smooth, no seams); motion mid-frame;
mask by warping the cursor (no pointer events outside the frame when
idle, whole screen while a panel is open); Esc and typing reach a
keyboard-opened launcher; zero CPU ticks over 10 s idle; real DP-1 and
HDMI-A-1.

Open for the orchestrator:
- **Lint vs Theme:** `Theme.font/size/anim` are `QtObject`-typed, so
  qmllint fails on every `Theme.size.x` (161 lines now, all this one
  category). Fix (type only, no token changes): for each group,
  `readonly property SizeTokens size: SizeTokens {}` +
  `component SizeTokens: QtObject { ...same members... }`. Tested in a
  scratch copy: whole tree lints clean. This wave was not allowed to edit
  existing Theme lines.
- `import Quickshell.Hyprland` fails in qmllint (empty umbrella qmltypes);
  use `Quickshell.Hyprland._Ipc`. lint.sh could special-case it instead.
- Not verified: focus going back to the previous window after an
  OnDemand/Exclusive panel closes (no window on the headless screen, no
  click injection). Check at the end-of-wave review on a real window.

### Wave 1b fix round (after review)

- Theme groups typed as inline components (user-approved); whole tree
  lints clean. Appended `Theme.icons` (glyphs checked against the
  installed font) and `Theme.controlSize`.
- Host: surfaces capped to the screen (40 px from the opposite edge and
  the inner corners), `maxWidth`/`maxHeight` passed to every module; size
  latched while closing (toasts/OSD slide out whole); size changes while
  open animate; popouts slide to a new anchor.
- Fullscreen: tested with a fullscreen kitty on a headless monitor. Before
  the fix a keybind-opened launcher was hidden yet took the keyboard, and
  focus did not return after it closed. Now panels don't open on a
  fullscreen screen and close when their screen goes fullscreen. Focus
  return after close is verified for normal windows.
- Debug surfaces and the `debug` IPC need `QS_DEBUG=1`.
- New `services/OsdState.qml`; `Notifs.setToastHovered`; `Panels.altHeld`.

## 2026-12-13 — Wave 1 complete (orchestrator)

- Fresh review (Sonnet 5.5 / high): no blocking defects. Its findings were
  fixed in a second round by the foundation agent: grow-axis clamp
  (`maxWidth`/`maxHeight`), size latched while closing, no panel opening
  under a fullscreen window (it used to grab the keyboard invisibly),
  debug behind `QS_DEBUG=1`, `Theme.icons` + `Theme.controlSize`, typed
  Theme groups (user-approved exception to append-only), service-owned
  toast timers (`Notifs.setToastHovered`), `services/OsdState.qml`,
  `Panels.altHeld`, contracts clarified.
- Orchestrator verified: whole tree lints clean; runs warning-free on both
  headless roles; real DP-1 (control center) and HDMI-A-1 (calendar) look
  right; keyboard focus test with wtype + a scratch terminal: keys typed
  while a keybind-opened launcher is open go to it, and go back to the
  window after it closes.
- `import Quickshell.Hyprland._Ipc` is the accepted pattern (qmllint can't
  resolve the umbrella module; a qmldir shim didn't help).
- Open questions for the user (see wave 1 review): toasts/OSD over
  fullscreen windows; whether a click that closes a panel should also
  reach the window below.
- Next: wave 2 (services) in a new session. Start it with: "Run wave 2 of
  docs/build-plan.md. Read AGENTS.md, docs/progress.md and
  docs/contracts.md first."

## 2026-12-13 — Click tooling and the outside-click experiment

- `wlrctl` installed (AUR); `tools/click.sh` gives agents real mouse
  clicks/scrolls via Hyprland's virtual pointer, no root.
- Experiment (real DP-1, scratch window logging clicks and keys):
  - Current shell: a click outside an open panel closes it and does not
    reach the window (confirmed).
  - `HyprlandFocusGrab`: also swallows the outside click (grab cleared,
    window got nothing), and it takes the keyboard even for a panel that
    never asked for focus. Keyboard returns to the window afterwards.
  - So pass-through is only possible by watching Hyprland focus/workspace
    events, which can't detect a click on the already-focused window.
- User decisions: toasts and the OSD **show over fullscreen** windows; no
  separate toggle, do-not-disturb is the way to silence toasts.
- OSD keeps showing while do-not-disturb is on (user, 2026-12-13).
  design.md and the wave 4a row of build-plan.md are updated.
