# tools/ - dev tooling for the Quickshell shell

Plain bash, `set -euo pipefail`; every script prints usage with `-h`. All take paths relative to cwd.
Always `/usr/lib/qt6/bin/qmllint|qmlformat` (the ones in /usr/bin are Qt5 and useless); the scripts do this.

## lint.sh
`tools/lint.sh [--fix] [--tree DIR] [files...]` - qmlformat diff check + qmllint (Qt 6.12). Output `file:line: msg`.
Exit 1 on format diffs and real lint problems (import, unresolved-type, unqualified, missing-property, syntax...).
`--fix` rewrites files with qmlformat. `LINT_ALL=1` also shows non-failing categories as `note`.
`import qs.config` style works: lint builds a temp mirror of the tree (`qs/<dir>/` with symlinks and a
generated qmldir per directory, `pragma Singleton` files become `singleton`) and passes it with `-I`.
Known gaps (filtered/ignored): `uncreatable-type` (PanelWindow) is ignored; lines starting with
`anchor.`/`margins.` (Quickshell value-type groups) are ignored. Singletons directly in the repo root give
false "not declared as singleton" warnings - put singletons in subdirs (config/, services/).
Format config: `.qmlformat.ini` (4 spaces).

## headless.sh
`tools/headless.sh up [main|compact|both]` / `down` - virtual monitors `QS-TEST-MAIN` (2560x1440 @ x=6000)
and `QS-TEST-COMPACT` (1920x1080 @ x=9000). Idempotent; prints `created NAME` / `exists NAME`.
Each grabs a free empty workspace while it exists. Creating or removing them leaves the user's cursor
and focus where they are (Hyprland warps the cursor on removal; the script undoes that). `down NAME...`
removes only those.

## Safe defaults (every test shell)
`run.sh` and `snap.sh` start qs through `safe_env` (lib.sh): `QS_DEBUG=1`, `QS_SESSION_DRYRUN=1` (power page
and Lock button only log), `QS_APPS_DRYRUN=1` (launcher only logs), `QS_BT_FAKE=1` (fake Bluetooth devices), `QS_NET_FAKE=1`
(fake wired and Wi-Fi devices: no NetworkManager calls, so a test can't disconnect the real network) and
`QS_FOCUS_DISPLAY=tools/fake-focus-display` (night light and DDC brightness kept in
`$XDG_RUNTIME_DIR/qs-fake-focus-display.state`, never the real ones). Headless monitors do not isolate commands:
without these a test really locked and suspended the PC and turned the real night light on (2026-12-16).
`QS_DEBUG=0` or a real `focus-display` path is refused. `QS_REAL_SIDE_EFFECTS=1` turns all of it off: only with
the user's go-ahead for that test. Still real: volume and mic (Pipewire) and the keep-awake inhibitor.

Fake network (`svc-network`, QS_DEBUG only). Fake mode starts like this PC: a wired `eno1` / "Wired
connection 1" at 1000 Mb/s, connected, and no Wi-Fi device. Fake operations show their busy state and
resolve after `Theme.btFakeStepMs`. Check `svc-network state` reports `"fake":true` before any action.
```
qs ipc --pid PID call svc-network state                  # JSON: fake, wiredEntries, networks, ...
qs ipc --pid PID call svc-network fakeWifi true          # a fake Wi-Fi device with 6 networks (1 hidden, 1 EAP)
qs ipc --pid PID call svc-network fakeCable false        # pull the cable: no Ethernet row
qs ipc --pid PID call svc-network fakeWifiEnabled false  # Wi-Fi radio off
qs ipc --pid PID call svc-network fakeWifiHardwareOff true # a hardware switch has Wi-Fi off
qs ipc --pid PID call svc-network fakeFail true          # the next operation fails
qs ipc --pid PID call svc-network fakeExternal HomeNet-5G true # NM connects a network by itself
qs ipc --pid PID call svc-network fakeFailSignal Neighbour # a connectionFailed nobody asked for
qs ipc --pid PID call svc-network activate HomeNet-5G "" # a Wi-Fi row's action (fake mode only)
qs ipc --pid PID call svc-network activateWired eno1     # the Ethernet row's button (fake mode only)
qs ipc --pid PID call svc-network forget HomeNet-5G      # forget a saved network (fake mode only)
qs ipc --pid PID call svc-network settings               # "More network settings" (fake mode only: logs)
```
While the Network page is shown (fake mode): `svc-netpage password <text>` fills the open password field and submits it
like Enter, `svc-netpage esc` acts like Esc in the field, `svc-netpage state` (pendingName, needsKeyboard,
fieldFocus, clickGuard, row order). `debug clickSection controlcenter network` clicks like the bar's network
icon (on the first shell screen).

## run.sh
`tools/run.sh tools/fixtures [--headless main|compact|both] [--real] [--seconds N] [--keep]`
Starts `qs -p <tree>` (QS_SCREENS / QS_SCREEN_ROLES set), waits N s (3), prints only WARN/ERROR/ReferenceError/
TypeError/binding-loop lines, exit 1 if any or qs died. `--keep` leaves qs + monitors up and prints `PID=` and
`LOG=`; then use `qs ipc --pid PID call target fn`, `kill PID`, `tools/headless.sh down`. Takes the screen lock
while running (not after `--keep` returns).

## snap.sh
```
tools/snap.sh --tree . --out /tmp/a.png --ipc "bar open" --ipc "test setColor #ff0000" \
    --cmd "sleep 1" --wait 400 --crop 800x80+0+0 [--headless main|compact] [--real DP-1]
```
Under `flock $XDG_RUNTIME_DIR/qs-dev-screen.lock`: start, wait loaded, run `--ipc`/`--cmd` in order with
`--wait` ms between (default 500), grim the monitor, crop, stop qs, remove monitors it created.
Exit 2 = image written but QML warnings printed. `--real` also shows Waybar over the top ~40 px of DP-1.

## pixel.sh / zoom.sh / sidebyside.sh
```
tools/pixel.sh shot.png 100 10 '#18181d' [2]        # OK/FAIL actual vs expected, exit 1 on mismatch
tools/zoom.sh shot.png 40x40+0+30 10 /tmp/z.png     # nearest-neighbour magnify (fillets, AA)
tools/sidebyside.sh refs/pal8b-2560x1440.png shot.png /tmp/cmp.png
```

## keys.sh
`tools/keys.sh -k Escape` - wrapper for `wtype` (types into the focused window). If wtype is missing it
says so and exits 127 (install: `sudo pacman -S wtype`, the user does that).
Refuses (exit 3) unless `QS_ALLOW_INPUT=1`: set it only when the user approved keyboard tests.
To hold a key (auto-repeat), do it in one call: `keys.sh -P Return -s 1500 -p Return`. Separate `-P` and
`-p` calls don't repeat (each wtype run is its own virtual keyboard) and can leave odd key state.

## refs/ and fixtures
`refs/` holds mockup renders and `palette.txt`. Re-render (mockups are static HTML in a custom `<x-dc>` tag, no
runtime needed; copy to scratch because `support.js` is absent and Google Fonts is offline):
`google-chrome-stable --headless=new --no-sandbox --user-data-dir=$(mktemp -d) --hide-scrollbars
--force-device-scale-factor=1.7777778 --window-size=1440,810 --screenshot=out.png file://<copy>.dc.html`
`tools/fixtures/` is a tiny shell (frame-coloured strip, IpcHandler `test setColor <color>`, honours
QS_SCREENS) used to test the scripts. Contracts for the real shell: env `QS_SCREENS` (comma list, windows only on
those screens) and `QS_SCREEN_ROLES` (`QS-TEST-MAIN=DP-1,...`).

## Editor / qmlls
Quickshell writes `<config>/.qmlls.ini` (symlink into `/run/user/1000/quickshell/vfs/<hash>/`) only if the file
already exists (`touch .qmlls.ini`) and an instance is running; it is gitignored. The lint script does not use it.

## click.sh — synthetic mouse input

Moves the user's real cursor: refuses (exit 3) unless `QS_ALLOW_INPUT=1`, which you may set only
when the user approved mouse tests for this session (AGENTS.md, Safety). `scroll N` is N whole wheel
notches (120 angleDelta each); the script waits 150 ms after moving and 300 ms after the event.

```
tools/click.sh 1600 900            # left click at global layout coords
tools/click.sh 2400 20 right       # right click
tools/click.sh 2400 20 scroll 1    # scroll down one step
tools/click.sh 1600 900 move       # only move
```

Moves the cursor with Hyprland (`hl.dsp.cursor.move`) and clicks with
`wlrctl`'s virtual pointer (no root). The cursor is restored afterwards
(add `--stay` to leave it). A `move` is a warp and sends no motion events, so hover
doesn't update; follow it with a small real move (`wlrctl pointer move 4 0`) to test hover. Coordinates are global: DP-1 starts at 0,0,
HDMI-A-1 at -1920,-220, headless test monitors at 6000,0 / 9000,0.

To see whether a click reached a window, open a scratch QML window that
logs presses and run it with `QT_FORCE_STDERR_LOGGING=1` (otherwise Qt
logs to the journal and you see nothing).

## locked.sh — multi-step sessions
`tools/locked.sh bash session.sh` runs a whole test session under the screen lock. Use it whenever you
`run.sh --keep` and then trigger events / call ipc: otherwise another agent's run can create or remove the
shared headless monitors in between. Inside, run.sh and snap.sh skip the lock (`QS_DEV_LOCK_HELD=1`).
Keep sessions short (others wait up to 300 s) and clean up inside them.
