---
name: qs-dev
description: How to build, lint, run and visually verify code in this Quickshell shell repo. Load before writing or testing any QML here.
---

# Working on the Quickshell shell

## Loop for every change
1. Look up APIs: `grep -n 'name: "Foo"' -A40 /usr/lib/qt6/qml/Quickshell/**/*.qmltypes`
   (exactly 0.3.2). Context7 `/websites/quickshell` is a fallback and may
   describe a newer version.
2. Write the smallest plain QML that does the job. Imports: `import qs.config`,
   `import qs.services`, `import qs.components`, `import qs.modules.<x>`.
3. `tools/lint.sh <files>` (a hook also runs it after each edit).
4. `tools/run.sh <your worktree>`: starts your tree on the hidden headless
   monitor and fails on QML warnings, ReferenceErrors and binding loops.
5. Visible change? `tools/snap.sh --tree <worktree> --headless main --ipc "<target> <fn>" --out <png>`,
   then Read the PNG. Use `tools/pixel.sh` to assert colours from Theme and
   `tools/zoom.sh` to inspect fillets and edges. Compare with `refs/`.
6. Compact bar / HDMI: `--headless compact`.

## Events to trigger
- Workspaces: `hyprctl dispatch workspace N` (switch back afterwards).
- Volume/mute: `wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+` / `5%-`,
  `wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle` (always undo).
- Notifications: `notify-send -u low|normal|critical`, `-A act=Label`,
  `-i <icon>`, `-h int:value:40`. dunst owns the D-Bus name: `pkill -x dunst`
  first, `setsid dunst >/dev/null 2>&1 9>&- & disown`
  afterwards (in a trap, so it runs on failure too; never leave dunst down).
  `notify-send -A` blocks until the notification closes: background it.
- Keys: `tools/keys.sh` (wtype). Mouse: `tools/click.sh <x> <y> [left|right|scroll N]`
  (global coords; never click on the user's own windows, only on test
  windows you opened or on the shell itself). Panels: `qs ipc --pid <PID> call <target> <fn>`.

## Gotchas
- Import Hyprland types with `import Quickshell.Hyprland._Ipc` (qmllint
  can't resolve the umbrella `Quickshell.Hyprland`; runtime is the same).
- Debug surfaces and the `debug` IPC target exist only with `QS_DEBUG=1`
  (e.g. `QS_DEBUG=1 tools/snap.sh ... --ipc "debug edges all"`).
- Read `docs/contracts.md` before building: it is the API every module
  and service must keep.
- `/usr/bin/qmllint` and `/usr/bin/qmlformat` are **Qt5** and silently pass
  everything. Use `tools/lint.sh` (it uses `/usr/lib/qt6/bin/`).
- qmllint cannot resolve Quickshell value-type groups written as
  `margins { top: 5 }`; write `margins.top: 5` (lint.sh filters that form).
- Singletons must live in a subdirectory (`config/`, `services/`), never at
  the repo root, or lint reports false singleton errors.
- Hyprland dispatch with the Lua config takes Lua, e.g.
  `hyprctl dispatch 'hl.dsp.focus({monitor="DP-1"})'`; `hyprctl keyword` fails.
- Headless monitors each grab a free empty workspace while they exist; a
  workspace list on them will show it.
- Screenshots share one screen: only through `tools/snap.sh` (it locks).
- Multi-step tests (`run.sh --keep`, then ipc calls / events): wrap the whole
  session in `tools/locked.sh bash <script>` so parallel agents can't remove
  the shared headless monitors under you.
- Never leave instances or headless monitors running; the tools clean up.
- Read-only things: focus status, the night light tile during
  wind_down/bedtime, brightness until focus-display supports it.
