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

## How to work
- Do one milestone from `docs/build-plan.md` at a time, then stop for
  review.
- Test by running `qs -p ~/.config/quickshell` alongside Waybar until the
  switch-over milestone. Check both monitors.
- Prefer small, plain QML over clever code. If something in the design is
  unclear or seems wrong, ask instead of guessing.
