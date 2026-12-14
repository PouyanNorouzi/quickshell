# AGENTS.md

## What this is
A Quickshell desktop shell for one user on Arch Linux and Hyprland, with two
monitors: DP-1 at 1440p (main) and HDMI-A-1 at 1080p. It replaces Waybar,
dunst, the wob volume script and wofi.
- Full design: `docs/design.md`. Read it before changing anything, and do not
  contradict it.
- Milestones: `docs/build-plan.md`.

## Rules that matter
- **The design is decided:**
  - layout "attached frame": the bar is the top edge of a 6 px screen frame,
    and panels grow out of the frame with concave fillets
  - palette "Charcoal + violet (8b)"
  - Do not restyle, add a light theme, or derive colours from the wallpaper
    (no matugen).
- All colours, fonts, sizes, radii and durations come from
  `config/Theme.qml`. No literals in components.
- **Focus is read-only.** Show `focus status --json`. Never add a control
  that turns focus on or off.
- The calendar design is a placeholder. Build only the minimal month grid
  until the design is updated.
- Quickshell 0.3.2. Check every type and property against the 0.3.2 docs
  before you use it. Do not guess API names.
- Keep services (state, processes, D-Bus) separate from UI. Components read
  services and never run commands themselves.
- DDC brightness is slow. Coalesce calls, at most one every 300 ms per
  monitor.

## Safety
- **Ask the user first before you:**
  - edit `~/.config/hypr/hyprland.lua`
  - change autostart
  - remove dunst or Waybar
- Do not delete `~/.config/waybar`. It is the rollback.
- Do not touch `mockups/`. It holds design sources, not shell code.
- Never run anything with sudo.
- **Don't disturb the user's live session.** The user works on this desktop
  while agents test. Without the user's go-ahead for that test session, do
  not:
  - move or click the mouse (`tools/click.sh`) or type keys
    (`tools/keys.sh`); both refuse to run without `QS_ALLOW_INPUT=1`, which
    only the user's go-ahead allows you to set
  - switch workspaces or focus on the real monitors
  - change volume, mute, brightness or night light
  - open windows on the real monitors
  - stop dunst, or send notifications to the real daemon
  - show test frames on the real DP-1/HDMI-A-1 (`--real`)

  Fine without asking: headless test monitors (`tools/run.sh`,
  `tools/snap.sh`, `tools/headless.sh` leave the cursor and focus alone),
  `qs ipc` calls, a private bus (`dbus-run-session`), fake companions
  (`QS_FOCUS_DISPLAY`). Builders don't ask the user themselves: report
  the live checks you could not do, and the orchestrator batches them into
  one request to the user.

## How to work
- Work goes in **waves** (see `docs/build-plan.md`, Execution waves). Agents
  inside a wave run in parallel in their own git worktrees. Stop for the
  user's review after each wave. `docs/progress.md` is the handoff log:
  read it first, append to it last.
- **File ownership:** an agent edits only the files its brief names. Shared
  files (`shell.qml`, the panel host, `services/Panels.qml`) belong to the
  foundation; later agents fill in their own stub files. `config/Theme.qml`
  is append-only after wave 1: add new tokens at the end, never edit others.
- Imports use Quickshell's module root: `import qs.config`,
  `import qs.services`, `import qs.components`.
- **Dev tools** (`tools/README.md`): `tools/lint.sh` before every commit;
  `tools/run.sh` and `tools/snap.sh` to run and screenshot your worktree.
  Test on the hidden headless monitors (`QS_SCREENS`, `QS_SCREEN_ROLES`).
  End-of-wave checks run on the real DP-1 and HDMI-A-1, alongside Waybar.
- Screenshots share one screen: always go through `tools/snap.sh`, which
  takes a lock. Look at the PNG yourself before claiming a visual result.
- Notification tests may stop dunst (`pkill -x dunst`) for the test and must
  restart it afterwards (`setsid dunst >/dev/null 2>&1 9>&- & disown`). Autostart stays unchanged.
- Check Quickshell APIs in `/usr/lib/qt6/qml/Quickshell/**/*.qmltypes`
  (exactly 0.3.2) before Context7 or the web.
- Prefer small, plain QML over clever code. If something in the design is
  unclear or seems wrong, ask instead of guessing.
