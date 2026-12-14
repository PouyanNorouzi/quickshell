# Quickshell shell build plan

Build the shell described in [the design](design.md), one milestone at a
time. Stop for review after each milestone. Follow [AGENTS.md](../AGENTS.md).

## Current handoff

- The design for layout, palette, monitors and keyboard is approved. The
  calendar design is a placeholder.
- No shell code exists yet beyond an early experiment:
  `Bar.qml`, `Time.qml`, `DateAndTimeWidget.qml`, `PowerWidget.qml` and
  `PowerMenu.qml`. Replace it; nothing in it needs to be kept.
  `PowerMenu.qml` has the correct power commands.
- Waybar and dunst are still running. Quickshell is not started at login:
  `hl.exec_cmd("quickshell")` is commented out in `hyprland.lua`.
- `mockups/` holds the design canvas sources. Do not ship it and do not edit
  it.

## Execution waves

The milestones below say *what* to build. The waves say *in what order*, and
which pieces run in parallel. The user reviews after every wave. Each wave
after wave 1 starts in a fresh session that reads `docs/progress.md` first.

| Wave | Pieces (∥ = parallel, own worktree) | Model / effort | Milestone |
|---|---|---|---|
| 0 Tooling | git, `tools/`, mockup refs, lint hook, agent definitions | Sonnet 5.5 / medium (tools); orchestrator does the config | — |
| 1 Foundation | 1a `config/Theme.qml` | Haiku 5.5 / low | 1 |
| | 1b frame, reserved space, overlay host and shape, `AttachedPanel`, `Panels` + IPC, open/close/motion/click-outside, stubs for every service and module, `shell.qml` | Opus 5.5 / high | 1, 3 (infra) |
| 2 Services | ∥ `Hypr` + `Focus` | Sonnet 5.5 / low | 2 |
| | ∥ `Audio` + `Media` | Sonnet 5.5 / medium | 2 |
| | ∥ `Network` + `Bluetooth` + `NightLight` + `KeepAwake` + `Brightness` (disabled) | Sonnet 5.5 / medium | 2, 4 |
| | later: `Brightness` through `focus-display`, once it had the commands | Sonnet 5.5 / medium | 2 |
| | then `Notifs` | Sonnet 5.5 / high | 5 |
| 3 Bar | ∥ bar left + centre, compact HDMI bar | Sonnet 5.5 / medium | 2 |
| | ∥ bar right modules | Sonnet 5.5 / medium | 2 |
| | ∥ `components/` + gallery | Haiku 5.5 / high | — |
| 4a Panels | ∥ control center | Sonnet 5.5 / high | 4 |
| | ∥ popouts: mixer, Wi-Fi, media card, tray menu | Sonnet 5.5 / medium | 3 |
| | ∥ toasts, plus the host change that shows toasts and the OSD over fullscreen windows as standalone cards (design: Notifications, OSD). It touches `modules/frame/`, so this agent owns the frame for the round | Sonnet 5.5 / high | 5, 6 |
| 4b Panels | ∥ launcher | Sonnet 5.5 / medium | 7 |
| | ∥ OSD | Sonnet 5.5 / low | 6 |
| | ∥ power menu + calendar month grid | Haiku 5.5 / medium | 3 |
| 5 Keyboard | selection, navigation, letter shortcuts, Alt hints (one agent) | Opus 5.5 / medium | 8 |
| 6 Switch-over | orchestrator, with the user's go-ahead | — | 9 |

Every wave ends with a fresh reviewer (Sonnet 5.5 / high) that gets the
diff and `design.md`, a visual check on both real monitors, then the user's
review. Merge conflicts: trivial ones (Theme additions) Haiku 5.5 / low,
real ones Sonnet 5.5 / medium.

## Target layout

```
shell.qml                 ShellRoot: loads services and one Shell per screen
config/Theme.qml          singleton: palette, fonts, sizes, radii, durations
services/                 singletons, no UI
  Hypr.qml  Audio.qml  Brightness.qml  Network.qml  Bluetooth.qml
  NightLight.qml  KeepAwake.qml  Focus.qml  Notifs.qml  Media.qml  Panels.qml
modules/frame/            frame, bar shape, fillet helper, reserved-space windows
modules/bar/              bar widgets (workspaces, clock, status icons, tray…)
modules/controlcenter/
modules/notifications/    toasts
modules/osd/
modules/launcher/
modules/calendar/         placeholder month grid for now
modules/power/
components/               shared: Tile, Slider, IconButton, ListRow, Keycap, AttachedPanel
```

`Panels.qml` holds which panel is open and on which screen. It also holds
the `IpcHandler`s. Only one panel can be open at a time.

## 1. Skeleton, theme and frame

- [ ] `config/Theme.qml` with every colour, font, size, radius and duration
  from the design. No colour literals anywhere else.
- [ ] A frame on each screen:
  - 6 px on the left, right and bottom
  - the bar edge on top: 40 px on DP-1, 34 px on HDMI-A-1
  - 20 px rounded corners on the inner screen area
- [ ] Reserved space set so Hyprland tiles windows inside the frame.
- [ ] One reusable `AttachedPanel` component that draws a panel joined to a
  frame edge: square corners on the frame side, rounded corners elsewhere,
  and 20 px concave fillets where it meets the frame. Every later panel uses
  it.
- [ ] **Done when:** Quickshell runs alongside Waybar with
  `qs -p ~/.config/quickshell`, the frame looks like the 8b mockup on both
  monitors, windows don't go under it, and a test panel attached to each edge
  shows correct fillets.

## 2. Bar

- [ ] Workspaces: Nerd Font icon map, active pill, urgent, click to switch. Clock with date.
  Window title.
- [ ] `Focus` service and the focus status in the bar (design: Focus).
- [ ] Volume, DDC brightness, network, privacy, media title, tray, bell
  (count only for now) and the power icon. Each reads its service.
- [ ] The compact bar on HDMI-A-1.
- [ ] Brightness is read and set only through `focus-display` (design:
  Brightness), never a DDC script, not even to read. The icons read the
  `Brightness` service and are disabled while it can't report their
  monitor.
- [ ] **Done when:** the bar shows the same information Waybar shows today
  on both monitors, and it updates live (switch workspace, change volume,
  play media, unplug the network, scroll the brightness).

## 3. Panels, popouts and IPC

- [ ] `Panels` service with `IpcHandler`s: `launcher`, `controlcenter`,
  `calendar`, `notifications`, `power`, `dnd`.
- [ ] Popouts attached to the bar:
  - volume mixer (devices, per-app sliders)
  - Wi-Fi list
  - media card
  - tray menu
  - power menu (with confirm for Reboot and Shut down)
- [ ] Calendar placeholder: a month grid with today highlighted.
- [ ] Click outside or Esc closes the open panel. Opening one panel closes
  any other.
- [ ] Open and close motion as described in the design.
- [ ] **Done when:** every popout opens from its bar module on the clicked
  monitor, and `qs ipc call <target> toggle` works for each target.

## 4. Control center

- [ ] Toggles: Wi-Fi, Bluetooth, DND, night light, keep awake, mute mic.
- [ ] Sliders: volume, mic, DP-1 and HDMI-A-1 brightness. The brightness
  sliders read and set brightness through the `Brightness` service, and a
  slider is disabled while its monitor's level is unknown (design:
  Brightness).
- [ ] Focus card, media card, notification list (from milestone 5's
  service; show it empty until then).
- [ ] Night light: `services/NightLight.qml` polls
  `/usr/local/bin/focus-display status --json` every few seconds and runs
  `focus-display night-light on|off` on a click, redrawing from the JSON it
  prints (design: Night light). The tile follows the polled status, is
  read-only during `wind_down`/`bedtime`, and is disabled when the status
  is unavailable or the command is missing. Do not call
  `hyprctl hyprsunset` or change the display temperature any other way.
- [ ] **Done when:** every control changes the real system state and shows
  changes made from outside the shell. The exception is the night light
  tile during `wind_down`/`bedtime`, which is read-only by design.
  Brightness changes from outside show up within about 30 s (the
  companion's read interval).

## 5. Notifications

- [ ] `NotificationServer` with actions, images and the value hint
  supported. `keepOnReload` on.
- [ ] Toasts from the right edge: at most 3, timeouts by urgency, hover
  pauses the timeout.
- [ ] Do not disturb (critical notifications still show) and the in-memory
  history in the control center.
- [ ] Remove `hl.exec_cmd("dunst")` **only with the user's go-ahead**.
- [ ] **Done when:** `notify-send` with each urgency level, with an action
  (`-A`), with an image (`-i`) and with `-h int:value:40` displays correctly,
  and DND behaves as designed.

## 6. OSD

- [ ] Left-edge vertical OSD for volume, mic mute and DDC brightness. It
  also reacts to changes from keybinds and media keys, and to brightness
  changes the `Brightness` service reports (design: Brightness).
- [ ] **Done when:** `wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+` and the
  mute keys show the OSD, a brightness scroll shows it too, and
  `wpctl-volume-wob.sh` is no longer needed.

## 7. Launcher

- [ ] Rises from the bottom edge. Fuzzy app search with recent apps ranked
  higher. Enter, Esc and ↑/↓ work.
- [ ] Launches apps with `uwsm-app --`.
- [ ] **Done when:** it finds and launches the same apps wofi does, and
  opens in under 100 ms after the keybind.

## 8. Keyboard

- [ ] Selection outline, arrows and Tab, Enter or Space, ←/→ and
  Shift+←/→ on sliders, inside every panel.
- [ ] Letter shortcuts in the control center (W B D N K M). Keycap hints
  appear only while Alt is held.
- [ ] Add the binds from the design's Keyboard table to `hyprland.lua`
  **only with the user's go-ahead**. Super+R replaces the wofi bind.
- [ ] **Done when:** everything in the control center can be used without
  the mouse, and the binds don't collide with any existing bind.

## 9. Switch-over

Do this only with the user's go-ahead.

- [ ] Start Quickshell from `hyprland.lua` and remove the Waybar start.
- [ ] Remove dunst from autostart (if not already done in milestone 5).
- [ ] Rebind the brightness keys so they go through `focus-display` (for
  example through a shell IPC call, so the OSD shows at once) instead of
  the current DDC script (design: Brightness).
- [ ] Leave `~/.config/waybar` in place so the user can roll back by hand.
- [ ] **Done when:** after a re-login, the shell starts on both monitors
  with no Waybar, dunst or wob.

## Later

- The calendar popup, once its design replaces the placeholder in
  `design.md`.
- Launcher modes (`>` command, `=` calculator, `:` emoji, `/` windows).
