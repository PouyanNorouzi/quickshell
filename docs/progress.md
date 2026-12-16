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

## 2026-12-13 — Wave 2 (services)

Merged: Hypr + Focus, Audio + Media + OsdState triggers, Network +
Bluetooth + NightLight (KeepAwake and Brightness unchanged), then Notifs.
Fresh review (Sonnet 5.5 / high) found two real Audio bugs and smaller
issues; all fixed in a second round by the original builders, except a
missing `focus-display` logging a warning per poll (accepted: the wrapper
is installed).

Decisions and facts:
- Workspaces per monitor (rule in `Hypr.qml`): a monitor lists the
  workspaces Hyprland has on it; ids ≤ 5 always, higher ids only with
  windows or while active; DP-1 also lists 1–5 that don't exist yet.
  Today: DP-1 1–5, HDMI-A-1 9. Needs the user's OK at review.
- Hypr refreshes toplevels 300 ms after start (activeToplevel is null
  until the first focus event); `hasWindows` uses `ws.toplevels`
  (`lastIpcObject.windows` doesn't refresh).
- Focus: JSON has no `title`, so the card title is "" for now.
- Screen share comes from Hyprland's `screencast` event, not Pipewire
  (0.3.2 leaves video stream nodes Untracked with empty properties). Real
  format: `screencast>>1,region` / `screencastv2>>1,region,<output>`.
  Verified end to end with wf-recorder on the headless monitor (careful:
  wf-recorder ignores SIGINT while finalising; kill -9 it after). No app
  names (`screenApps` is "Screen"/"Window"); a share running before the
  shell starts is not detected.
- Mic privacy binds capture streams (properties are empty until bound).
  This PC has a mic but **no default source**, so mic volume/mute, the
  mic OSD and the Mute mic tile have no device; untested.
- Media ignores the `playerctld` proxy player.
- Network: Wi-Fi entries keep identity (fields update in place); `scan()`
  waits for Wi-Fi to be enabled; `stopScan()` added. Wi-Fi untested (no
  device). Bluetooth adapter exists and is on; toggling untested.
- NightLight tested against a fake `focus-display` (`QS_FOCUS_DISPLAY`);
  the real one reports unavailable today. Focus has `QS_FOCUS_BIN`.
- Notifs: sender `expireTimeout` ignored (6 s low/normal, critical
  sticky); toast expiry only hides the toast; every `-r` replacement
  counts as a fresh arrival; history capped at `Theme.maxHistory` (100);
  history + DND survive a reload (PersistentProperties). Notes for wave
  4a: icon from `notification.image`, progress from `hints.value`, the
  control center calls `markAllRead()`, bind actions to
  `notification.actions`.
- Singletons are lazy: Bluetooth and NightLight (and their `svc-*`
  targets) exist only once a module references them (control center).
- Tooling: `tools/locked.sh` for multi-step sessions (no longer leaks
  the lock to daemons), dunst restart recipe `setsid dunst ... 9>&-`,
  run/snap filter `playerctld` and notification-name-taken warnings,
  `.qmlls.ini` untracked. `dbus-run-session` gives a private bus for
  notification tests without stopping dunst.

Verified by the orchestrator: lint clean, run clean on both roles, real
DP-1 bar + OSD on a volume change (volume restored), real HDMI-A-1
compact bar, service workspace lists match hyprctl, screen-share
detection on/off with a real capture.

Side effects: a Hypr test left DP-1 on workspace 2 (was 3) with keyboard
focus on DP-1; dunst was restarted during Notifs tests (now a normal
setsid copy, autostart unchanged).

User review of wave 2 (2026-12-13):
- Workspaces: each monitor shows only its open workspaces (design.md
  and contracts updated, Hypr.qml changed and merged). Replaces the
  "always 1–5" rule above.
- History cap 100: OK.
- No default mic is the normal state: the default source is the
  headset mic, plugged in only sometimes (speakers now). Mic UI must
  treat "no source" as normal (disabled, not an error) and pick the mic
  up when it appears.
- Focus title: checked `~/Projects/focus`: `focus status --json` keys
  are fixed to text/alt/class/tooltip (asserted by its tests); the
  title is only inside `text`. Options put to the user (card headline =
  `text`, recommended; add a field in the focus project; parse text).
  User chose: add a `title` field to `focus status --json` in the focus
  project (separate agent, user installs it; null = no title). The
  shell's Focus service already reads `title` when present: no change
  here. Wave 4a builds the card for both title and null. Installed and
  verified the same day: `focus status --json` prints `"title": null`
  while open, and `svc-focus state` shows `title: ""`.

Brightness, same day (after the wave 2 review): `focus-display` gained
DDC brightness (`focus` commit `4da6203`): a `brightness` map in
`status --json` and `focus-display brightness OUTPUT PERCENT`, exit
codes 0-3. design.md (Brightness), contracts.md and the build plan
now carry the real contract instead of "disabled until".
- `services/Brightness.qml` is real (Sonnet 5.5 / medium, merged).
  It has no poll of its own: NightLight owns the one status poll and
  exposes `status`; Brightness reads `NightLight.status.brightness` and
  passes the JSON its sets print to `NightLight.apply()`. One worker
  per monitor coalesces sets to `Theme.anim.brightnessCoalesce`
  (latest wins, one in flight), clamps to `limit`, and ignores polls
  for a monitor until one interval after its last send (stale-poll
  race found in review). `adjusted` fires for own sets and outside
  changes, not for the first known value. Dev: `svc-brightness`
  (`state`, `set`, `step`). The `Instantiator` delegate calls
  `Brightness.refresh` by name: qmllint rejects `root` there.
- Tested against a fake `focus-display` (coalescing ~300 ms gaps,
  clamp to limit, revert on exit 2/3, OSD on outside change only,
  unavailable = no calls). Not tested against the real companion:
  `focus-display.service` still doesn't start at login
  (`ConditionEnvironment=HYPRLAND_INSTANCE_SIGNATURE` unmet, ordering
  cycle with `hyprsunset.service`). That fix belongs to the focus
  project and is still open; until it lands, night light and
  brightness show unavailable. A real end-to-end check needs the
  companion running (it applies the calendar lighting when started).
- Brightness keys: rebinding them to go through `focus-display` moved
  to the switch-over (wave 6), with the user's go-ahead.
- Real check (user asked: start it by hand, then turn it off): started
  `hyprsunset.service` and the daemon (`python -I -m focus.display`)
  by hand, phase was day. `svc-brightness state` on the real monitors
  showed DP-1 and HDMI-A-1 at 0.5, limit 1, both known. A shell
  `step DP-1 -0.1` reached the monitor (status 40 %) and set the OSD
  state to brightness 0.4. Restored DP-1 to 50 %, stopped the daemon,
  stopped hyprsunset (it segfaults on SIGTERM; `reset-failed` put the
  unit back to inactive). Both units inactive afterwards, as before.

Next: wave 3 (bar) in a new session, after the user's review.

## 2026-12-13 — Wave 3 (bar and components)

Merged: 3a bar left + centre + compact bar (Sonnet 5.5 / medium), 3b bar
right modules (Sonnet 5.5 / medium), 3c `components/` + `gallery.qml`
(Haiku 5.5 / high). The orchestrator appended `Theme.bar` first (shared
pill geometry, scroll steps 5 % volume / 10 % brightness as in Waybar).
Fresh review (Sonnet 5.5 / high): no blocking defects. A fix round by the
same builders fixed the slider selection outline (it was hidden under the
fill), Hypr's window choice (focused window first, memory per workspace),
a tray icon that failed to load (now a fallback glyph), wheel stepping
(reset on reversal, stale reset, max one step per event), and small
privacy/media/tooltip items. It also added the focus tooltip, and the
clock now uses `BarPill`.

Decisions and facts:
- Window title follows Waybar's `separate-outputs: true`: each bar shows
  the window on its own monitor (`Hypr.activeTitleOn(monitor)` etc.).
- Every clickable bar item gets the `Theme.panel` hover fill (design only
  says it for workspaces). Items that do nothing on click get none.
- Volume and brightness are icons only, as in design.md and the mockup;
  Waybar shows percentages today. Brightness click opens the control
  center even while the icon is disabled.
- Focus status: read-only, hover tooltip shows `Focus.tooltip`; in the
  open state "degraded" shows only in the text (no icon there).
- Slider track is 6 px (mockup); `controlSize.sliderTrack` (4) is unused.
- The control center (4a) must size the tile grid inside its own padding
  (mockup padding gives ~164 px tiles, the Tile default is 186).
- The double `brightness DP-1 40` seen in a 3b test was the fake
  `focus-display` not persisting the value; one wheel step is one send.
- Testing on a headless screen with role DP-1 shows two active workspace
  pills (real DP-1 and the test screen share the role). Test artefact.

Verified by the orchestrator: lint clean (57 files), run clean on both
headless roles and for `gallery.qml`, real DP-1 and HDMI-A-1 bars
(workspace pill, per-monitor title with icon, clock, "Open" focus, media,
volume, greyed-out brightness while focus-display is down, wired icon,
tray, bell, power; compact bar). Gallery compared with the mockup's
control center.

Not tested: slider drag (wlrctl can't press and hold; clicks tested),
privacy dot with a real mic or screen share (forced-visible only), Wi-Fi
states (no device), focus locked/degraded looks, the brightness icon with
the real companion running.

Tooling (fixed the same day, see below): the agents' test tools moved the
user's cursor. `tools/headless.sh` saves the cursor before creating a
test monitor and moves it back afterwards, so a mouse moved in between
jumps back; `tools/click.sh` moves it for every click. Agreed fix:
restore only if creating the monitor actually moved the cursor onto the
test monitor. Also from the agents: `click.sh` sometimes missed its
target, and `click.sh scroll N` gives about 8×N angleDelta (use
`scroll 15` for one notch, with `--stay` and a delay).

Side effects: DP-1 is on workspace 2 at the end (a 3a test switched it
and back to 3; it was on 2 afterwards, likely the user). dunst running,
no test monitors or qs instances left; stuck pipelines from a 3b test
were stopped by the orchestrator.

Next: user review of wave 3, then wave 4a (control center, popouts,
toasts + host change) in a new session: "Run wave 4a of
docs/build-plan.md. Read AGENTS.md, docs/progress.md and
docs/contracts.md first."

### After the wave 3 review: cursor fixes and the live-session rule

- Cause of the cursor jumps, found while testing the fix: removing a
  headless monitor makes Hyprland warp the cursor to the centre of DP-1
  and focus it, even when the cursor was elsewhere. Every `run.sh` /
  `snap.sh` did that at cleanup. Creation also restored a stale cursor
  position.
- `tools/headless.sh`: `up` puts cursor/focus back only if creation moved
  them onto the test monitor; `down [NAME...]` measures right before and
  after each removal and undoes the warp. `lib.sh` removes monitors
  through it. Verified: cursor and focus unchanged across `up`/`down` and
  a full `run.sh --headless both`.
- `tools/click.sh` (150 ms after the move, 300 ms after the event; `scroll
  N` = N notches) and `tools/keys.sh` refuse to run without
  `QS_ALLOW_INPUT=1`. click.sh's new timing is untested (it moves the
  cursor).
- User rule (2026-12-13): no mouse tests, and nothing else that touches
  the user's live session (keys, workspaces/focus on the real monitors,
  volume, real-monitor windows, dunst, `--real` snaps), without their
  go-ahead. Written into AGENTS.md (Safety), the qs-builder definition,
  the qs-dev skill and tools/README.md. Builders report live checks; the
  orchestrator asks the user once per wave. This also covers the
  end-of-wave real-monitor check.
- The wave 3 "not tested" list above is to be tested later, in a session
  the user arranges.

- User review of wave 3 (2026-12-13): the choices are approved (window
  title per monitor, hover fill on every clickable bar item, icons only
  for volume/brightness, 6 px slider track). Wave 3 is closed; the merged
  builder worktrees and branches are removed.

## 2026-12-13 — Wave 4a (control center, popouts, toasts + fullscreen host)

Merged: control center + `components/MediaPlayer.qml` + media popout
(Sonnet 5.5 / high), popouts mixer / Wi-Fi list / tray menu (Sonnet 5.5 /
medium), toasts + the host change for toasts/OSD over fullscreen windows
(Sonnet 5.5 / high). Fresh review (Sonnet 5.5 / high): no blockers; a fix
round by the same builders fixed a Wi-Fi list binding loop (also the
`extent` loop it caused in the host), a typed Wi-Fi password lost on
re-sort, the tray submenu path surviving a change of tray item, rich-text
parsing of untrusted strings (ListRow and MenuRow are PlainText now; the
history uses `Notifs.bodyText` as StyledText through `subtitleFormat`),
`bodyText` dropping `<br/>` and resolving `&constructor;`, the Wi-Fi scan
flag (now a counter), unread count for notifications arriving while the
control center is open, and toast/control-center overlap.

Decisions and facts (for the user's review):
- Focus card: locked -> "Focus locked · title" (title empty -> "Focus
  locked"), tooltip line in muted; open -> `Focus.text` (+ tooltip unless
  it repeats the text); unavailable -> hidden. No input handlers.
- Toasts are the frame-coloured surface itself (blocks separated by a
  hairline, `Theme.panel` buttons), critical = 2 px alert outline inset.
  Click on a toast runs "default"; time is HH:mm. While the control
  center is open on that screen the stack widens to 380 px so the panel's
  rows don't peek out beside it.
- Over fullscreen: two small `qs-frame-fullscreen` windows (layer
  Overlay, keyboard None, mask = card, mapped only while shown); stack =
  one rounded card with a 1 px outline; OSD = standalone pill. Dev env
  `QS_FAKE_FULLSCREEN`. A Hyprland `no_anim` layer rule for
  `^qs-frame-fullscreen$` may be wanted (hyprland.lua: user's go-ahead).
- Slider values are bare numbers (mockup); brightness sliders carry a
  "DP-1" / "HDMI" label under the value (mockup shows only the label).
- Mixer lists every sink/source, default as the accent row. Tray submenus
  drill in with a back row; tray menu 240 px wide.
- Wi-Fi list keeps its order while a password field is open.
- `debug tray <n>` (QS_DEBUG) opens the n-th tray item's menu; it logs an
  "Unable to assign [undefined]" warning when opened via `debug click
  tray` without a payload (dev path only).
- Private-bus tests leave `xdg-desktop-portal-kde` running on the dead
  bus, holding output pipes open (note added to the qs-dev skill). Three
  such portals from an earlier session (started 21:03-21:05) are still
  running; not stopped, they predate this session.

Verified by the orchestrator: lint clean (66 files), run clean on both
headless roles, control center + toasts + mixer screenshots, popouts at
x 2430/2540 with no binding loops, standalone fullscreen cards
(`QS_FAKE_FULLSCREEN`).

Not tested (needs the user's live session): every click, drag, hover and
key (tiles, sliders, rows, Clear all, media buttons, toast hover-pause,
actions, dismiss, tray item trigger and submenus, Wi-Fi password
Enter/Esc), real fullscreen (toasts/OSD above a game, switch while
shown, maximized vs fullscreen, scanout), Wi-Fi with a device, real
Bluetooth/keep-awake/night-light/brightness through the controls, the
mic tile with the headset, the real end-of-wave look on DP-1/HDMI-A-1.
Merged builder worktrees are kept until the user's review.

User review of wave 4a (2026-12-13): choices 1, 2, 4, 5 above approved
(focus card, toasts, slider values and brightness labels, mixer/tray).
Item 3 (a `no_anim` layer rule for the fullscreen toast/OSD windows) was
explained; waiting for the user's decision on editing hyprland.lua.
- User approved item 3: `hl.layer_rule` `qs-fullscreen-no-anim`
  (namespace `^qs-frame-fullscreen$`, `no_anim = true`) added to
  `~/.config/hypr/hyprland.lua` after the commented layer-rule example.
  Hyprland reloaded with no config errors. Still to see in the live
  fullscreen test.

## 2026-12-14 — Wave 4b (launcher, OSD, power menu + calendar)

Housekeeping first: the merged wave 4a worktrees and branches were
removed (review approved). `.claude/worktrees/notifs.bak` left alone.

Merged: launcher + `Apps` (Sonnet 5.5 / medium), OSD (Sonnet 5.5 / low),
power menu + `Session` + calendar month grid (Haiku 5.5 / medium). Only
conflict: the three appended Theme blocks (kept all). Fresh review
(Sonnet 5.5 / high): no blockers. Fix round by the same builders: power
menu Enter/Space ignore auto-repeat (a held Enter could arm and then run
Shut down) and the armed row clears when the panel starts closing; OSD
was ~3 px off-centre when attached (the host already offsets past the
frame strip); launcher rows no longer recreated on every ↑/↓, current
row clamped when results change, held Enter ignored, recents file
sanitised; calendar grid rebuilds once a day, not every minute; dry runs
(`QS_SESSION_DRYRUN`, `QS_APPS_DRYRUN`) need `QS_DEBUG=1` too.

Decisions and facts (for the user's review):
- Launcher: 6 results (scrolls past that), best match just above the
  field, accent row; empty query = recents newest first, then A-Z.
  Non-selected rows use `ListRow`'s panel fill (mockup: transparent).
  The mockup's "> cmd · = calc · : emoji" hint is left out (modes out of
  scope). Fuzzy matching is loose ("fire" also lists LibreOffice by
  subsequence, Firefox first). Recents get up to ~150 points, enough to
  lift a recent word-start match over an unused prefix match.
- Terminal apps launch as `uwsm-app -- kitty <command>` (`uwsm-app -T`
  needs `xdg-terminal-exec`, not installed).
- App set = wofi's drun set (120 entries, no differences), including
  KDE-only entries (Info Center etc.); Quickshell exposes no OnlyShowIn.
- Launcher open ~47-76 ms from the IPC call (incl. spawning `qs ipc`);
  no startup warming needed.
- OSD: integer percent at the top; muted volume = muted glyph, "mute" in
  muted text, fill at 40 %; mic = icon only (alert while muted); no
  monitor label on brightness.
- Power menu: keyboard selection = 2 px text outline; armed confirm row =
  2 px alert outline + "Press Enter again to confirm"; Space runs too
  (design Keyboard section). Glyphs lock/logout/sleep/restart/power_off.
- Calendar: week starts from `Qt.locale()` (Sunday here), adjacent-month
  days muted, today accent disc, no navigation.

Verified by the orchestrator: lint clean (67 files), run clean on both
headless roles, screenshots of launcher + OSD together, power menu, and
calendar on the compact role; OSD centring fix checked in a zoom crop.
Builders: dry-run argv for Firefox, a terminal app and power rows
(nothing real ran); recents persist across restarts.

Not tested (needs the user's live session): a real app launch (incl. a
terminal app via kitty) and focus return after close; typing, ↑/↓,
Enter, Esc in the launcher and the power menu through the real focus
chain (incl. held Enter); clicks and hover on rows; Super+R timing
(< 100 ms); the OSD from real volume keys, the mic mute key, a real
brightness change, its 1.2 s hide and slide, and over a real fullscreen
game; the calendar across midnight; the real look on DP-1 and HDMI-A-1.
No power action is ever run as a test. Merged builder worktrees are kept
until the user's review.

User review of wave 4b (2026-12-14): all choices above approved. The OSD
builder's agent task was still listed as running in the background after
its fix round (no qs process left); stopped by the orchestrator. Live
checks still waiting for the user's go-ahead.

### Wave 4b live test (2026-12-14, user's go-ahead, both monitors)

Test shell from main with `--real`, `QS_DEBUG=1 QS_SESSION_DRYRUN=1`
(power rows only logged), keys caught by a scratch kitty (`cat -v`) on
HDMI ws 9, focused before every key. PCSX2 was fullscreen on DP-1.
Passed:
- Launcher (keyboard-opened on HDMI): typing, ↑/↓ highlight, Esc closes
  and focus returns to the previous window. Real launches: Firefox
  (`app-Hyprland-firefox-*.scope`, window on HDMI) and btop in kitty
  (`uwsm-app -- kitty btop`); both closed afterwards.
- Power menu: Enter held 1.5 s with real auto-repeat on Shut down only
  arms it; a second Enter runs it (dry-run log). Esc while armed
  disarms and keeps the menu open; a second Esc closes it with no stray
  key in the window below. Click arms Reboot, second click runs it
  (dry run). Hover fill shows on rows.
- Calendar: click on the HDMI clock opens it; click outside closes it.
- OSD: volume step (95), mute look, hidden by ~1.8 s; brightness scroll
  on the HDMI icon took HDMI-A-1 to 40 % through focus-display and
  showed it, scroll back restored 50 %; standalone pill over the
  fullscreen PCSX2 on DP-1, and its `qs-frame-fullscreen` window
  unmapped after hiding.
Restored: volume 1.00 unmuted, brightness 50/50, focus and cursor.

Not tested: mic-mute OSD (no default mic, normal), calendar midnight
rollover, Super+R timing (bind comes in wave 5), the DP-1 bar look (the
fullscreen game covered it).

Follow-ups (small):
- `svc-osd` dev IpcHandler warns "registered but will not be used" when
  two real screens run (dev only, QS_DEBUG).
- The armed power row says "Press Enter again to confirm" also when it
  was armed by a click.
- Quickshell warns it was built against Qt 6.12.0 while the system has
  6.12.1 (`quickshell 0.3.2-1`, `qt6-base 6.12.1-2`): the package needs
  a rebuild (user's call; never sudo from here).

Test-tool lessons: `click.sh move` warps the cursor without motion
events, so hover only shows after a real relative move (`wlrctl pointer
move 4 0`). Separate `keys.sh -P` / `-p` calls don't auto-repeat (each
wtype run is its own virtual keyboard and can leave odd key state); hold
inside one call: `keys.sh -P Return -s 1500 -p Return`. Don't `pkill -f`
a pattern that appears in the same command line.

## 2026-12-14 — Wave 5 (keyboard)

One builder (Opus 5.5 / medium). Fresh review (Sonnet 5.5 / high): no
blockers, no foundation or service edits, Theme append-only. Fix round by
the same builder: keys the Wi-Fi password field doesn't use (Enter, ↑/↓,
Tab) no longer reach the network list (could connect another network or
close the field); a held →/←/Backspace in the tray menu no longer drills
through nested submenus or back several levels; selection after a
drill-in lands on the first entry even when rows load late; scrolling to
the first/last item reaches the very top/bottom; `brightness` section
with both sliders disabled selects nothing; a selected item that hides
(Clear all) hands the selection on.

Built: `components/KeyNav.qml` (shared selection helper; items offer
`keyActivate`, `keyStep`, `keyDismiss`, `navKey`), keyboard use in the
control center and the mixer, Wi-Fi, media and tray popouts; power menu
confirm text now "Click again to confirm" when armed by a click.
`Theme.keyNav.*` appended. Dev IPC `svc-keys` (`key`, `alt`, `state`) and
`svc-power click <i>` (QS_DEBUG=1 only). Details in contracts.md "Wave 5
notes".

Decisions (for the user's review):
1. Delete dismisses the selected notification.
2. Enter/Space on the volume or mic slider toggles mute; nothing on a
   brightness slider.
3. Letters W B D N K M work plain and with Alt held.
4. Letter shortcuts don't move the selection.
5. ←/→ don't wrap to the next row; Tab/Shift+Tab wrap.
6. Opened by keyboard: first tile selected (`notifications` section:
   newest notification; `brightness`: first enabled brightness slider).
   Opened by mouse (incl. every popout): nothing until the first key.
7. Power menu keeps its first row selected even when opened by mouse
   (not reworked).
8. Tray: → or Enter opens a submenu, ← or Backspace goes back.

Bind check (`hyprctl binds -j`, read-only): Super+A, Super+D, Super+N,
Super+Esc, Super+Shift+N are free; Super+R is only the wofi bind (the
intended takeover); no Alt binds. Binds not added yet: needs the user's
go-ahead for hyprland.lua.

Verified by the orchestrator: lint clean (68 files), run clean on both
headless roles after the merge, screenshots of selection, slider step,
Alt keycaps, notification selection and Clear all hand-off.

Not tested (needs the user's live session): every real key through the
real focus chain (Super+A/N/Esc open with first item selected once the
binds exist; arrows/Tab/Enter/Space/Delete after a mouse open + click);
real Alt hold and release (hints stuck if Alt is released outside the
panel?); held ←/→ on volume with real auto-repeat and the OSD; W B K M
on real services, N with manual night light; held → in a real tray
submenu; Wi-Fi password field keys (no Wi-Fi device here); "Click again
to confirm" after a real click.

Notes: nm-applet "VPN Connections" submenu shows no entries (likely
pre-existing); toasts can cover a notification selected near the bottom
of a tall control center (existing layout). Builder worktree kept until
the user's review.

### Wave 5 binds and live test (2026-12-14, user's go-ahead)

Binds added to `~/.config/hypr/hyprland.lua` (backup of the old file in
the session scratchpad), after the Super+V bind: Super+R =
`qs ipc call launcher toggle || wofi --show drun` (wofi fallback while the
shell isn't running: `qs ipc` exits 255 with no instance), Super+A
controlcenter, Super+D calendar, Super+N notifications, Super+Escape
power, Super+Shift+N dnd (all `toggle`). Reloaded: no config errors, one
bind per key.

Live test: test shell from main with `--real`, `QS_DEBUG=1
QS_SESSION_DRYRUN=1 QS_APPS_DRYRUN=1`, dunst stopped for the run, scratch
kitty (`cat -v`) catching stray keys. Passed:
- Control center opened by keyboard: first tile selected; ↓ and Tab move
  (real wtype keys through the real focus chain); Tab wraps.
- Alt held: keycaps shown (screenshot), hidden on release.
- Volume slider: held ← auto-repeats (1.00 -> 0.60), Shift+→ +1 %,
  Enter mutes, Space unmutes; OSD shows. Restored to 1.00.
- Letters D, B, N, K and Alt+the same changed the real DND, Bluetooth,
  night light (manual), keep awake, and back; selection unchanged.
- Notifications open (Super+N path): newest selected; Delete dismisses
  and selects the next; Enter ran the default action (sender got
  "default").
- Power menu by click: "Click again to confirm" on Reboot; Esc after the
  click disarms and keeps it open (OnDemand focus after a click works).
- Mixer by click: nothing selected; after a click on a label, ↓ walks the
  device rows; Enter on the current default kept it; Esc closes.
- Super+Escape bind reached the shell (opened the power menu by keyboard).
Fixed after the test: `KeyNav.qml:109` "usable is not a function" in an
invalid context, from `Qt.callLater` running after the panel content was
destroyed; now `KeyNav.later()` (a Timer the KeyNav owns).
Restored: volume, Bluetooth on, night light off, brightness 50/50, dunst,
focus and cursor.

Not tested: the other Super binds by real key press (wtype can't: its
virtual keymap gives its first key keycode 9, so Hyprland saw Super+a as
Super+Escape; the user can press them), Super+R timing, held → in a tray
submenu (no tray app here has submenus), Wi-Fi password keys (no Wi-Fi),
media prev/next (the player reports them unavailable).

Found (not wave 5): blueman's tray menu draws entries with a missing icon
as a magenta/black checker (the image fallback); "Could not load icon
bluetooth-symbolic ..." in the log. Tool bug: `run.sh --keep` leaks the
screen-lock fd into the qs it starts, so `flock` on that lock blocks
until that qs exits.

### Wave 5 follow-ups (2026-12-14)

- Tray menu: entries whose theme icon is missing (blueman asks for
  `*-symbolic` names only Adwaita has; the Qt theme is breeze-dark via
  qt6ct) drew Quickshell's magenta/black placeholder, which loads as
  Ready. `MenuRow` now checks `Quickshell.hasThemeIcon`, falls back to the
  name without `-symbolic`, else shows no icon. Left: rows without an icon
  start flush left while rows with one are indented (was so before).
- `tools/lib.sh` `start_qs` closes fd 9, so a `run.sh --keep` instance no
  longer holds the screen lock.
- Test lesson: `setsid kitty ... & echo $!` gives setsid's PID, not
  kitty's; close scratch windows by the window's own PID
  (`hyprctl clients -j`). A test kitty was left on DP-1 ws 2 until the
  user noticed.
- Quickshell/Qt mismatch warning: `quickshell` is from the extra repo;
  wait for Arch's rebuild (user's `pacman -Syu`) or rebuild locally.
- Wave 4a items now covered by the wave 5 live test: control center and
  mixer keys/clicks, real Bluetooth, keep awake, night light.
- Wave 6 note: no shell IPC for brightness keys exists yet (design:
  Brightness wants the keys through `focus-display`, OSD at once). Needs
  a small target (e.g. `brightness up|down` on the focused monitor via
  `Brightness.step`) before rebinding XF86MonBrightness*.
- Follow-ups done (user approved, 2026-12-14): toasts are hidden on a
  screen while its control center is open (design.md updated; the 380 px
  widening removed); tray menu rows reserve the icon slot when any entry
  of that level has an icon (`modules/popouts/MenuIcons.qml` resolves
  icons for both); dev `svc-osd` moved into `OsdState` (one handler, no
  more "registered but will not be used"). Not run: a toast coming back
  after the control center closes, a submenu level with icons.

## 2026-12-14 — Wave 6 (switch-over)

Housekeeping: wave 5 choices 1-8 approved by the user; the merged wave 5
and follow-up worktrees and branches were removed.

Brightness IPC (builder, Sonnet 5.5 / low): `qs ipc call brightness
up|down` steps the focused monitor (`Screens.roleOf(Screens.focused)`) by
`Theme.bar.brightnessStep` (10 %, same as the bar scroll) through
`Brightness.step`, so the OSD shows at once; in `services/Panels.qml`.
Headless tests against a fake companion: right output and percent,
three quick calls coalesced to one, OSD shown, no-op when the companion
is unreachable. Reviewed and merged by the orchestrator; lint clean (69
files), run clean on both headless roles.

Facts found for the switch-over:
- Waybar and wob start as systemd user units (`waybar.service`,
  `wob.service`, `wob.socket`, all enabled, WantedBy
  graphical-session.target), not from `hyprland.lua`. dunst starts from
  `hyprland.lua` and is also D-Bus activatable
  (`org.knopwob.dunst.service`, `SystemdService=dunst.service`).
- `wpctl-volume-wob.sh` is bound only in the unused legacy
  `~/.config/hypr/hyprland.conf` and in the Waybar config (rollback);
  `hyprland.lua` volume keys already call `wpctl` directly.
- Hyprland autoreloads `hyprland.lua` on write (`misc:disable_autoreload`
  false), so the edit is staged in the session scratchpad until the user
  has seen the diff.

Applied (user's go-ahead after seeing the diff, 2026-12-14):
- `~/.config/hypr/hyprland.lua`: `hl.exec_cmd("qs")` in the
  `hyprland.start` block instead of `dunst` (the commented `quickshell`
  line removed); `XF86MonBrightnessUp/Down` = `qs ipc call brightness
  up|down` (were `brightnessctl`), still `locked` + `repeating`. Backup of
  the old file: `~/.config/hypr/hyprland.lua.pre-quickshell`.
- `systemctl --user disable waybar.service wob.service wob.socket`;
  `systemctl --user mask dunst.service` (stops D-Bus activation of dunst
  grabbing `org.freedesktop.Notifications` before or between shell runs;
  running `dunst` by hand still works).
- `hyprctl reload`: no config errors, one bind per brightness key. The
  running Waybar, wob and dunst were left alone until the re-login.
- Untouched: `~/.config/waybar`, `~/scripts/wpctl-volume-wob.sh`, the
  legacy `hyprland.conf`.

Rollback: `systemctl --user enable waybar.service wob.service
wob.socket`, `systemctl --user unmask dunst.service`, restore
`hyprland.lua.pre-quickshell` (or put `hl.exec_cmd("dunst")` back), re-login.

Waiting for: the user's re-login, then check `qs` runs on both monitors
with no Waybar, wob or dunst; live test of the brightness keys (OSD, DDC
on the focused monitor), a real notification and the volume OSD.

Note for later sessions: with the shell as the live notification daemon,
AGENTS.md's "stop dunst for notification tests" no longer fits; a test
shell can't own `org.freedesktop.Notifications` while the live one does.

### Wave 6 re-login check (2026-12-14)

After the user's re-login: `qs` started from autostart; `qs-frame` and
`qs-reserve` layers on DP-1 and HDMI-A-1, reserved [6, 40, 6, 6] and
[6, 34, 6, 6]; no Waybar, wob or dunst.

Found: swaync (installed 2026-10-17 by a setup script, unused) owned
`org.freedesktop.Notifications`. dbus-broker had picked its service file
as the name's activator (dunst's and KDE's ignored as duplicates), and
something asked for the name ~1 s before the shell registered, so masking
dunst had not mattered. Quickshell logged "Could not register ... will be
attempted again if the active service is unregistered". The user removed
swaync (and dux-shell/dms, an older Quickshell shell, unused; quickshell
itself is explicitly installed and stays). Stopping the running swaync
(user's go-ahead) let the shell take the name at once, no restart. The
activator is now KDE's `plasma_waitforname`, which only waits for the name
and never owns it; dunst's file is still ignored and dunst stays masked.

Waiting for: the user's live test (brightness keys on each monitor, a
real notify-send, volume OSD).

Live test by the user (2026-12-14): a real notification (toast) and the
volume OSD from the volume keys work. This desktop keyboard has no
brightness keys (they're on the laptop, whose Hyprland config is
separate and keeps `brightnessctl`), so the XF86MonBrightness binds are
untested by key press; the IPC they call can be run by hand.

Brightness IPC live check (user's go-ahead): `qs ipc call brightness
up` on the focused HDMI-A-1 went 50 -> 60 with the OSD; `down` brought
the monitor back to 50 (user saw it), but `focus-display status` kept
saying 60, so a second `down` re-sent 50 and changed nothing. Cause is
in the companion, not the shell: `refresh()` in focus/display.py (the 30 s
DDC read) holds the monitor's lock during the ~1 s read and then stores
the value it read in `current`, overwriting a set accepted during the
read (`current` = the queued value). The writer then writes the queued
value, so the monitor is right but the status is stale until the next
read (up to 30 s); the shell steps from that stale value. Fix belongs in
~/Projects/focus (skip storing the read if `key in self.pending` after
the read); reported to the user, not changed from here. Both monitors
ended at 50.

Wave 6 wrap-up (2026-12-14): bug report for the focus companion's read
race written to `~/Projects/focus/docs/bugs/brightness-read-overwrites-accepted-set.md`
(uncommitted in that repo). Brightness builder worktree removed (no
worktrees left). AGENTS.md updated for the live shell: no more dunst test
steps; notification tests on a private bus; `qs ipc --pid` for test
shells; ask before stopping or reloading the live shell; the live shell
runs from this checkout and reloads on change, so edits happen only in
worktrees and merges to main go live.

Companion fix (2026-12-14): focus `cdc57fe` (merged `6cf35fb`) adds
`store_level()`, so a DDC read (or a failed one) no longer overwrites a
shell set waiting to be written. 38 display tests pass; installed to
/opt/focus and `focus-display.service` restarted 17:28:45. Not re-run
live (needs a set timed to land inside a 30 s read).

### Notification sound (2026-12-15)

The user picked Ocean `message-new-email.oga` (installed by
`ocean-sound-theme`) after previewing installed themes and Yaru, Pop!_OS,
elementary and Deepin sounds. Design: docs/design.md, Notifications,
"Sound" (984f281). Built by one qs-builder: `Notifs._playSound()` runs
`pw-play` from a Process on truly new arrivals only (not replacements or
the rebuilt history), silent under DND unless critical, silent with the
`suppress-sound` hint (added to `extraHints`), at most one per
`Theme.soundMinGap` ms. Tested headless on a private bus with a fake
`pw-play` first in PATH (no real audio); all cases passed.

Live problems on merge, both worth knowing:
- A new inline component in `config/Theme.qml` (`component SoundTokens`)
  fails the live shell's hot reload ("SoundTokens is not a type") and keeps
  failing on later reloads; fresh starts are fine. Fixed with plain
  properties (`soundFile`, `soundMinGap`); Theme.qml now carries a comment
  saying new tokens must be plain properties.
- After that, reloads failed with `module "qs.config" is not installed`:
  the live shell's generated module dir
  (`/run/user/1000/quickshell/vfs/<shell id>/qs/config`) held only a bare
  qmldir. Likely cause: a headless test shell run with `tools/run.sh .` from
  the main checkout shares the live shell's shell ID (hash of the config
  path) and damaged that dir on exit. Not proven. Rule from now on: test
  only worktrees or clones, never `tools/run.sh .` on the main checkout.
  The user restarted the shell (`qs kill && qs -d`, 17:43); it loaded
  cleanly. The restart cleared the notification history and DND.

### 12-hour time (2026-12-15)

The user asked for 12-hour time and picked `5:07 PM` (Qt `h:mm AP`) for the
bar clock and the toast timestamps. Changed `modules/bar/Clock.qml`,
`modules/notifications/Toasts.qml` and the Clock line in docs/design.md.
Lint clean; headless snaps show `6:28 PM  Tue 15 Dec` centred on the main
and compact bars, and a private-bus toast showing `6:28 PM`.

### Control center button (2026-12-15)

User decision: one dedicated control-center button instead of two bar icons
that both opened the control center. On the DP-1 (full) bar the bell is
replaced by `ControlCenterButton` (before Power): md-tune glyph
(`Theme.iconControlCenter`, U+F062E, appended to Theme.qml as a plain
property), the unread count beside it, the crossed-out bell while DND is
on. Click toggles the control center at the top (no section). The
brightness icon is gone from both bars (`NotifBell.qml` and
`BrightnessIcon.qml` removed); brightness stays in the CC sliders, the
`brightness up|down` IPC keys and the OSD. The HDMI-A-1 compact bar has no
right group any more (Super+A opens the CC there). The unused
`"brightness"` section is removed from ControlCenter/Sliders/Panels
comments; Super+N (`notifications` section) is unchanged. design.md and
contracts.md updated.

Tested headless: lint clean, `run.sh --headless both` no warnings; snaps
of both bars (tune before power, no brightness icon; compact bar left +
centre only); on a private bus two notify-sends show "2" beside the tune
glyph and `dnd enable` swaps it for the crossed-out bell;
`controlcenter toggle` opens at the top with the first tile selected,
`notifications toggle` (25 notifications) scrolls to the notifications
with the newest selected.

Live check left: clicking the button on DP-1 (opens/closes the CC at the
top), and the look on the real DP-1 and HDMI-A-1 bars.

### Bluetooth device page (2026-12-16)

User request: a Windows-style Bluetooth menu in the control center. Design
first: a canvas mockup (artifact "Bluetooth menu in the control center"),
approved by the user, written into design.md (Control center → Bluetooth
page, Keyboard, System integration → Bluetooth). User decisions: page swap
inside the CC; blueman-applet stays the pairing agent but its tray icon goes
(blueman `StatusIcon` plugin off, outside the repo, needs the user's OK);
a "More Bluetooth settings" row starts `blueman-manager`.

Built in two steps: `services/Bluetooth.qml` (device lists `connected`,
`paired`, `discovered` — `available` stays the adapter bool; actions,
per-address busy/failure state, fake mode `QS_BT_FAKE=1`), then the UI
(split `Tile`, `BluetoothPage`, `DeviceSection`, `PillButton`,
`GhostButton`, `Spinner`, ListRow `extras`, `Panels.clearSection()` and
IPC `controlcenter bluetooth`). A reviewer found a PowerRow regression
(ListRow default alias), full list rebuilds, and four BlueZ edge cases
(auto-connect after pair, failed disconnect, pair reply race, scan stop
race); all fixed. Lint clean, headless fake-mode snaps of every state.

Incidents: a reviewer drove the power menu of a headless test shell
without dry run, which locked and suspended the PC twice (12:11–12:13); a
test shell also turned the real night light on (turned off again). Fix on
main (e6ed86d): tools/lib.sh `safe_env` forces dry runs, a fake
focus-display and fake Bluetooth for every test shell unless
`QS_REAL_SIDE_EFFECTS=1`.

Live checks left: hover and clicks on the split tile and rows, real
scan/connect/disconnect/pair (incl. blueman PIN dialogs), the stopScan
race, a real failed disconnect, `blueman-manager` launching, the DP-1 look.

Merged 2026-12-16 (1e1bed9). Live: the page lists the real devices on
HDMI-A-1, scanning starts on open and stops on close (also a 0.15 s
open/close). blueman's StatusIcon plugin can't be disabled (its
dependencies are not unloadable), so the gsettings change was reverted and
the bar's tray hides `Theme.trayHiddenIds` (blueman) instead (0ecfe0b);
the real DP-1 bar shows no blueman icon. The user then clicked through
connect/disconnect and the rest and reported it OK. Not exercised: a real
failed disconnect and a PIN pairing.

### Power page in the control center (2026-12-16)

The user found the centred power menu (opened from the far-right bar icon)
weird. Options were drawn on the canvas "Power menu placement"
(https://claude.ai/artifact/RREpnRtVzwqPV8bjakQNyF): A corner drop, B icon
strip, C power inside the control center (variants C2–C6), D full-screen
session screen. The user approved **C3** as drawn: no bar power button; a
split Lock tile (always last; main part locks, power `›` opens the power
page); a power page in the control center like the Bluetooth page;
Super+Esc (same `power` IPC target) opens/swaps to it or closes it there;
L locks, Shift+L opens the page. design.md and contracts.md updated
(6ed516a), built by one qs-builder (2a5af5d).

A qs-reviewer found a double-click-through: a page swap is instant, so the
second click on the Lock tile's `›` landed on a page row (Suspend or
Reboot); the same applied to the Bluetooth `›` and `‹`. Fixed with a click
guard after every swap (373d152). Tested headless with dry-run Session
actions: all paths (keys, IPC toggle/swap/close, arming, Backspace, L),
guard timing via `svc-power state`. Lint clean, no warnings.

Live check left (DP-1, needs the user): real clicks on both halves of the
Lock tile, click-to-arm on Reboot/Shut down, a real double/triple-click on
the Lock and Bluetooth `›` and on `‹` (must be swallowed), a real
Super+Esc, one real lock, and the look of the tile and page.

### Power page: C2 instead of C3 (2026-12-16)

Right after the C3 merge the user said they had meant **C2**. design.md and
contracts.md now describe C2 (662cfad): no Lock tile; a right-aligned row
above the tiles with a round Lock `IconButton` (L, `L` keycap while Alt is
held) and a Power › pill that opens the same power page. A keyboard open
still selects the first tile; ↑ reaches the row; going back from the page
selects Power ›. Built by one qs-builder (9bac30e): `SessionButtons.qml`,
`IconButton` gains optional `text` / `trailingIcon`, `Tile.qml` back to its
pre-C3 form, `Theme.iconButtonPadX` / `iconButtonGap` appended (the C3
`tileSplitIcon*` tokens stay, unused). Power page, click guard, Super+Esc
and Shift+L unchanged. Headless tests passed (dry-run Session), lint clean,
no warnings.

Live check left (DP-1, needs the user): click Lock and Power ›, a real
double-click on Power › (second click swallowed), click-to-arm on Reboot /
Shut down, real Super+Esc, real Alt keycap, one real lock, the look on
DP-1 and HDMI-A-1.

Live check (2026-12-16, after the C2 merge a54fc72): the user tried the
Lock and Power › buttons, click-to-arm, the double-click on Power ›,
Super+Esc, the Alt keycap and the look on DP-1 and HDMI-A-1, and reported
everything good. The power page work is done.

### Network page in the control center (2026-12-16)

User request: a Wi-Fi menu in the control center like the Bluetooth page
instead of outside it, and no nm-applet tray icon. This PC has no Wi-Fi
hardware (only `eno1`), so every Wi-Fi control was hidden and nm-applet
was the only network menu. User decisions:
- a **Network page**: Ethernet always, Wi-Fi only with a device, "More
  network settings" → `nm-connection-editor`;
- nm-applet: **hide the icon only** (`Theme.trayHiddenIds` gains
  `nm-applet`); it keeps running as NM's secret agent; no autostart change;
- mockup first (canvas "Network menu in the control center",
  https://claude.ai/artifact/15EpzEVVfxtEWWX1VE2MfR).

On the mockup the user added one rule: an Ethernet port with no cable is
not shown at all. The other proposals were not objected to and were taken
as approved:
- the Ethernet row acts only through its Connect/Disconnect button;
- on a PC without Wi-Fi both parts of the tile open the page;
- the bar's network icon opens the page.

The `wifi` popout (`WifiList.qml`) is removed. design.md and contracts.md
were written first (1521485). `tools/lib.sh` `safe_env` now forces
`QS_NET_FAKE=1` (001d6f9): a test shell's Ethernet Disconnect would cut
the user's real network.

Built by one qs-builder:
- c4d98ef: service and fake mode;
- 30dcdf7: the UI — `NetworkPage.qml`, the split network tile,
  `Panels.toggleSection`, IPC `controlcenter network`, Shift+W,
  `Tile.iconWarning`.

The qs-reviewer found no high-severity bugs. The fix round (ee06bbd):
- password field only for PSK/SAE/WEP (EAP connects plainly so nm-applet
  prompts; OWE counts as open);
- connected beats an old failure;
- only this shell's attempts mark a row failed;
- re-sort by entry identity;
- submitting the field never disconnects;
- dev IPC actions limited to fake mode;
- hardware switch shown as off;
- W counts as a key;
- Wi-Fi tile "Not connected".

A read-only probe (a windowless qs reading `Quickshell.Networking`) showed
the real wired `network.name` is the interface (`eno1`). The connection
name is `network.nmSettings[0].id` ("Wired connection 1"). NMSettings is
missing from the installed qmltypes but readable untyped. The 0.3.2
source says the wired network exists while `hasLink`, so Connect works
after a Disconnect. The fake wired device now mimics this.

Tested headless in fake mode: lint clean, no warnings; snaps of every
state compared with the mockup; key and IPC paths. Merged 2026-12-16
(1044721); the live shell reloaded cleanly.

Live check left (DP-1, needs the user):
- the real Ethernet row reads "Wired connection 1 · Connected · 1 Gb/s";
- clicks on both parts of the tile;
- the network icon opens, swaps and closes;
- hovering the Ethernet row shows Disconnect, and a row click does
  nothing;
- a double-click on `›` is swallowed;
- "More network settings" opens nm-connection-editor;
- no nm-applet icon (the tray is empty, so it takes no space);
- the look on DP-1 and HDMI-A-1.

Real Ethernet Disconnect/Connect only if the user wants it (it cuts the
network). Never exercised (no Wi-Fi hardware): every real Wi-Fi path, EAP
prompting through nm-applet, the hardware switch.

Live check (2026-12-16, after the merge 1044721): the user went through
the checks below and reported all good. Real Ethernet Disconnect/Connect
was not exercised. Real Wi-Fi, EAP prompts and the hardware switch can't
be tested on this PC (no Wi-Fi hardware). The Network page work is done.
- the Ethernet tile and both of its parts;
- the page's real row ("Wired connection 1 · Connected · 1 Gb/s"),
  hovering it, and clicking the row;
- the network icon opening and closing the page;
- the `›` double-click;
- nm-connection-editor;
- the tray without nm-applet;
- the look on DP-1 and HDMI-A-1.
