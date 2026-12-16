# Contracts

What each file promises to the others. Wave 2+ agents fill in their own stub
files and keep these APIs. If an API must change, or you need something from
a file you don't own, report it instead of editing that file. The design is
in [design.md](design.md); this file only says how the pieces connect.

Foundation files (do not edit in later waves): `shell.qml`,
`modules/frame/*`, `services/Panels.qml`, `services/Screens.qml`.
`config/Theme.qml` is append-only.

## How the shell is put together

```
shell.qml                  Variants over Screens.list -> one ScreenShell per screen
modules/frame/ScreenShell  4 x ReservedSpace (exclusive zones) + Overlay
modules/frame/Overlay      full-screen transparent layer: FrameShape, bar,
                           one AttachedPanel per surface, mask, focus, Esc
modules/frame/AttachedPanel  one surface: shape + fillets + motion + content
modules/frame/Fillet       concave corner piece (also the frame's inner corners)
modules/frame/DebugSurfaces  dev-only test surfaces (QS_DEBUG=1)
```

- Everything is drawn in one window per screen (`qs-frame`, layer Top) in
  `Theme.frame`, so the frame and every surface are one continuous shape.
- Reserved space: four invisible `qs-reserve` windows on the Bottom layer,
  empty input mask. Hyprland reserves 40/34 px top and 6 px elsewhere.
- Layer choice: Top, like Waybar. A fullscreen window covers the frame,
  the bar and the panels. Toasts and the OSD are the exception (wave 4a):
  while `Screens.focused` has a fullscreen window, they move to two small
  `FullscreenSurface` windows on that screen (layer Overlay, namespace
  `qs-frame-fullscreen`, keyboard None, no exclusive zone, input only on
  the visible card, mapped only while the card shows), drawn as standalone
  rounded cards at the same place. The attached twin is `suspended` then,
  so only one copy of each module's content is live. `ScreenShell` owns
  these windows; modules don't change.
- Fullscreen: `Panels.open` does nothing on a screen whose active
  workspace has a fullscreen window (`Screens.hasFullscreen(screen)`), and
  an open panel closes when its screen goes fullscreen. Tested: otherwise a
  keybind-opened launcher is hidden under the fullscreen window yet takes
  the keyboard, and focus does not return to the window after it closes.

### Surfaces the host already has

Every surface is declared in `Overlay.qml`. Modules only supply content.

| Surface | Module | Edge / place | Open when | Motion |
|---|---|---|---|---|
| control center | `controlcenter/ControlCenter` | top-right corner (merges into the right edge) | `Panels.current === "controlcenter"` on this screen | grow |
| calendar | `calendar/Calendar` | top, centred | `"calendar"` | grow |
| launcher | `launcher/Launcher` | bottom, centred | `"launcher"` | grow |
| mixer, media card, tray menu | `popouts/{Mixer,MediaCard,TrayMenu}` | top, centred on `Panels.anchorX` | `"mixer"`, `"media"`, `"tray"` | grow |
| toasts | `notifications/Toasts` | right edge, bottom end | module's `wantShown`, focused screen only | slide (Theme.anim.toast) |
| OSD | `osd/Osd` | left edge, vertically centred | module's `wantShown`, focused screen only | slide (Theme.anim.osdSlide) |

- One panel at a time (control center, calendar, launcher, popouts).
  Toasts and the OSD coexist with it.
- Placement: a surface keeps `innerRadius + fillet` (40 px) away from the
  frame's inner corners, so popouts near the screen edge are clamped
  inward. Toasts end 40 px above the bottom frame edge.
- Surfaces on the same edge must not overlap. If the control center grows
  tall enough to reach the toasts, the toast surface is drawn on top.

### Module contract (what a surface's content must look like)

```qml
Item {
    required property ShellScreen screen   // set by the host
    required property int maxWidth         // set by the host: the most space
    required property int maxHeight        //   this surface can get (px)
    implicitWidth: ...                     // full open size; the host
    implicitHeight: ...                    // animates towards it
    // optional:
    property bool needsKeyboard: true      // overlay takes keyboard focus (launcher; the Network page's password field, through the control center)
    readonly property bool wantShown: ...  // toasts and OSD only: host shows the surface while true
}
```

- Size limit: a surface never reaches the opposite frame edge or the bar;
  it keeps `innerRadius + fillet` (40 px) from them and from the frame's
  inner corners. `maxWidth`/`maxHeight` say how much that is on this
  screen. The host clips anything bigger, so keep your implicit size
  within them and scroll inside (the control center's notification list).
- The content is created when the panel opens and destroyed once it has
  closed, so state resets on every open (toasts and OSD stay loaded on the
  focused screen). Opening must be cheap.
- Size changes while open apply immediately (no animation from the host).
  Animate your own implicit size if you want it smooth.
- `grow` surfaces: content is hidden while the shape grows, then fades in
  over `Theme.contentFade`. `slide`: content moves with the leading edge.
- Clicks inside the surface never close it. The surface eats clicks that
  your content does not handle.
- Keyboard: the host gives the open panel's Loader active focus. Put
  `focus: true` on the item that should receive keys (e.g. the search
  field). Esc bubbles up to the host and closes the panel; accept it
  yourself first if Esc should do something else (e.g. cancel a confirm).
- Never run commands in a module. Call service functions.

### Input mask and click outside

- No panel open: the mask is the frame strips (incl. the bar) plus shown
  toasts/OSD. Clicks anywhere else reach the windows below.
- A panel open (on any screen): the mask covers the whole screen on every
  screen. A press outside the panel closes it and is consumed (it does not
  reach the window under it, so it cannot trigger anything there). Bar
  clicks still work (e.g. clicking another bar module switches panels).
- Fillets and the frame's inner corners are not in the mask; they are tiny
  and the window below gets those clicks. This is accepted on purpose.

### Keyboard focus

| Situation | Overlay `keyboardFocus` |
|---|---|
| no panel open on this screen | None |
| opened by keybind (IPC) or module `needsKeyboard` | Exclusive |
| opened by mouse | OnDemand (focus after the user clicks into the panel; Esc works from then on) |

## Panels (`services/Panels.qml`)

Properties (read-only for UI): `current` (panel name or ""), `screen`,
`anchorX`, `byKeyboard`, `section` ("", "notifications", "bluetooth",
"network" or "power"),
`payload` (e.g. the SystemTrayItem of the open tray menu), `anyOpen`,
`altHeld` (Alt held while a panel has keyboard focus; set by the host,
for Keycap hints).
Dev: `debugEnabled` (QS_DEBUG=1), `debugEdges`, `demo`.

Panel names: `controlcenter`, `calendar`, `launcher`, `mixer`, `media`,
`tray`. (`power` was a panel until 2026-12-16; it is now the control
center's power page. `wifi`, the Wi-Fi list popout, was removed on
2026-12-16; it is now the control center's Network page.)

Functions:
- `isOpen(name, screen): bool`
- `open(name, screen, opts)`, `toggle(name, screen, opts)`, `close()`;
  `opts = { keyboard, x, section, payload }`. Opening another panel closes
  the open one. `toggle` closes if that panel (same payload) is open on
  that screen. It ignores `section` on purpose: Super+A or the bar's
  control center button closes the control center whatever section it
  shows. Only the
  `notifications` IPC target compares the section (it scrolls an open
  control center to the notifications, and closes it only if already
  there).
- `togglePopout(name, screen, item, payload)`: from a bar module; the
  popout centres under `item`.
- `toggleSection(name, screen, section)` (2026-12-16): from a bar module
  (mouse). Closes if `name` is open on `screen` and `section` is the
  current section; otherwise opens it there with that section (an open
  control center swaps to the page). The network icon uses
  `toggleSection("controlcenter", root.screen, "network")`.
- `toggleFromKeyboard(name, section)`, `openFromKeyboard(name, section)`:
  on `Screens.focused`, with keyboard focus.

Bar widgets: mouse = the widget's own `screen`. Examples:
`Panels.toggle("calendar", root.screen, {})`,
`Panels.togglePopout("mixer", root.screen, root, null)`,
`Panels.toggle("controlcenter", root.screen, {})`.

IPC (`qs ipc call <target> <fn>`):

| Target | Functions |
|---|---|
| `launcher`, `controlcenter`, `calendar` | `toggle`, `open`, `close` |
| `power` | `toggle` (closes only if the control center is already on the power page on the focused screen, else opens it there or swaps an open one to the page), `open`, `close` (closes only while on the power page) |
| `notifications` | `toggle` (closes only if already at notifications), `open`, `close` |
| `controlcenter` (extra) | `bluetooth`, `network` (open the control center on that page, with keyboard focus) |
| `brightness` | `up`, `down` (step the focused monitor by `Theme.bar.brightnessStep`) |
| `dnd` | `toggle`, `enable`, `disable` (call Notifs) |
| `debug` (dev, only with `QS_DEBUG=1`) | `edges <list>` (`top,corner,right,bottom,left`, `all`, `none`), `demo <bool>` (show toast + OSD stubs), `click <panel> <x>` (open like a mouse click at x on the first shell screen), `clickSection <panel> <section>` (like a bar module's `toggleSection` click on the first shell screen, e.g. `clickSection controlcenter network` = the network icon), `state` (JSON) |

Debug mode: the `debug` IPC target and the five test surfaces
(`modules/frame/DebugSurfaces.qml`) exist only when the shell runs with
`QS_DEBUG=1`, e.g. `QS_DEBUG=1 tools/snap.sh --tree . --ipc "debug edges
all" ...` (the tools pass the environment through). Off by default.

## Screens (`services/Screens.qml`)

- `list`: screens that get a shell (honours `QS_SCREENS`; with it unset, `QS-TEST-*` headless monitors are left out).
- `focused`: shell screen of Hyprland's focused monitor (by name, then by
  role, else the first).
- Dev: env `QS_FAKE_FULLSCREEN=<screen names>` (read once) makes
  `hasFullscreen` true for those screens, to test the standalone toasts/OSD.
- `roleOf(screen)`: real monitor name it acts as (`QS_SCREEN_ROLES`), else
  its own name. `isCompact(screen)`: role is `HDMI-A-1`.
- `hasFullscreen(screen)`: its active workspace has a fullscreen window.
- Services that work per monitor (Brightness, Hypr workspaces) take the
  role name, never the raw screen name.
- UI decides "which screen" with `Screens.focused` (keyboard, toasts,
  OSD) or its own `screen` (mouse), never with `Hypr.focusedMonitor`
  directly: `Screens.focused` maps headless test screens through
  `QS_SCREEN_ROLES` and falls back to a screen that has a shell.

## Services

All are singletons in `services/`. The stub files carry a comment per
member; this is the summary.

- **Hypr**: `activeTitle`, `activeAppId`, `activeIcon`, `focusedMonitor`;
  `workspacesOn(monitor)` -> `[{ id, name, icon, active, focused, urgent,
  hasWindows }]` (per monitor: only the workspaces Hyprland has open on
  that monitor, sorted by id, no special workspaces; design: Bar);
  `activate(id)`. Per monitor (role name), like Waybar's
  `separate-outputs`: `activeTitleOn(monitor)`, `activeAppIdOn(monitor)`,
  `activeIconOn(monitor)` give the window shown on that monitor ("" for an
  empty workspace): the focused window if it is on that monitor's active
  workspace, else the last window focused on that workspace, else the
  lowest `focusHistoryID` there. Reactive when bound.
- **Focus** (read-only, never a toggle): `text`, `cls` (`locked` / `open` /
  `unavailable`), `tooltip`, `title`, `degraded`, `locked`, `visible`.
- **Audio**: `ready`, `volume`, `muted`, `micVolume`, `micMuted`, `sink`,
  `source`, `sinks`, `sources`, `streams`; privacy `micInUse`, `micApps`,
  `screenShared`, `screenApps`; signal `adjusted(kind)` (`"volume"` /
  `"mic"`, not on startup); `setVolume`, `changeVolume(delta)`,
  `toggleMute`, `setMicVolume`, `toggleMicMute`, `setDefaultSink`,
  `setDefaultSource`, `setStreamVolume(node, v)`, `toggleStreamMute(node)`.
- **Media** (ignores the `playerctld` proxy player): `available`, `player`, `title`, `artist`, `album`, `artUrl`,
  `playing`, `position`, `length` (s), `canPlay`, `canNext`,
  `canPrevious`; `playPause`, `next`, `previous`.
- **Brightness** (through `focus-display`; design: Brightness):
  `available` (the companion reports at least one monitor), `monitors`,
  `levels`, `limits` (0..1 per monitor, missing = unknown),
  `level(monitor)` and `limit(monitor)` (-1 unknown), `known(monitor)`
  (level and limit both known: enable that monitor's controls),
  `setLevel(monitor, v)` (clamped to 0..limit, rounded to a whole percent,
  coalesced to one call per `Theme.anim.brightnessCoalesce` ms per monitor,
  latest value wins; no-op while not `known`), `step(monitor, delta)`;
  signal `adjusted(monitor, value)` (the shell's own sets at once, outside
  changes when a poll sees them; not for the first known value). It reads
  NightLight's status poll (`NightLight.status`) instead of polling
  `focus-display` itself.
- **Network** (reworked 2026-12-16 for the Network page): `connected`,
  `wired`, `hasWifi`, `wifiEnabled`, `wifiHardwareOff`, `wifiConnected`,
  `ssid`, `strength`, `scanning`; `setWifiEnabled`, `toggleWifi`, `scan`,
  `stopScan`
  (scanning runs from `scan()` until `stopScan()`: the Network page calls
  them on show / hide). Hide the Wi-Fi parts while `hasWifi` is false.
  - `wiredEntries`: one entry per wired device **with a link** (cable
    plugged in); unplugged devices are left out. Entry `{ device, name,
    connected, linkSpeed (Mb/s, 0 if unknown), hasProfile, status, busy,
    failed }`. `name` is the connection profile's name, read as
    `WiredDevice.network.nmSettings[0].id` ("Wired connection 1";
    `nmSettings` is untyped, not in the qmltypes; `network.name` is only
    the interface name), else the device name. `hasProfile`: `network` is
    not null and `nmSettings` is not empty (without one there is nothing
    to connect, and the row shows no Connect button). `WiredDevice.network`
    exists while `hasLink` and stays after a disconnect. `wiredName`: the
    tile's sublabel (the connected wired entry's name, else "").
  - `networks`: Wi-Fi entries, connected first, then by strength, kept
    stable while the page's password field is open (the page re-sorts).
    Entry `{ network, name, strength (0-100), secured, known, connected,
    needsPassword, status, busy, failed }`. `secured`: anything but Open
    and Owe. `needsPassword`: a pre-shared or WEP key type (Wpa2Psk,
    WpaPsk, Sae, StaticWep), not known, not connected; only these get the
    page's password field. Enterprise types (EAP, Leap, DynamicWep,
    Wpa3SuiteB192) and unknown ones connect with a plain `connect()` and
    nm-applet, NetworkManager's secret agent, asks for credentials.
  - `status` is the row's status line (design: Network page), including
    "Connecting…", "Disconnecting…" and the failure texts; `busy` while
    an operation runs, `failed` for `Theme.btErrorShowMs` after one this
    shell started fails (Wi-Fi: `connectionFailed`; both: the state going
    back; a `connectionFailed` with no operation of ours is ignored). An
    entry that connects after a failed connect (or disconnects after a
    failed disconnect) drops the failure at once.
  - `wifiHardwareOff`: a hardware switch (`Networking.wifiHardwareEnabled`
    false) has Wi-Fi off; `wifiEnabled` is false then and
    `setWifiEnabled` does nothing. The tile's main part is read-only, the
    page's Wi-Fi button disabled, the off card says "Turned off by a
    hardware switch".
  - `activate(entry, password)`: a Wi-Fi row's action (connected →
    disconnect; else connect, with the password for a new secured
    network). `activateWired(entry)`: connect or disconnect the wired
    connection. `forget(entry)`: forget a saved Wi-Fi network.
    `openSettings()`: starts `nm-connection-editor` detached. Busy
    entries ignore actions. Pages never call the Networking objects
    directly.
  - Dev: with `QS_DEBUG=1` and `QS_NET_FAKE=1` (forced by `tools/lib.sh`
    `safe_env`) everything comes from fake devices and **no
    NetworkManager call is made**. The fake wired device mimics the real
    one (its network is named "eno1", the name comes through a fake
    `nmSettings`). `svc-network` gains `fakeWifi <bool>` (a Wi-Fi device
    exists; fake networks include an EAP one), `fakeCable <bool>` (the
    wired link), `fakeWifiEnabled <bool>`, `fakeWifiHardwareOff <bool>`,
    `fakeFail <bool>` (the next operation fails), `fakeExternal <name>
    <bool>` (NetworkManager (dis)connects a network by itself),
    `fakeFailSignal <name>` (a `connectionFailed` nobody asked for), and
    the action helpers `activate <name> <password>`, `activateWired
    <device>`, `forget <name>`, `settings`, which refuse outside fake
    mode.
- **Bluetooth**: `available`, `enabled`, `connectedCount`,
  `connectedName`; `setEnabled`, `toggle`. Device page (2026-12-16):
  `connected`, `paired` (paired, not connected), `discovered` (unpaired
  with a real name) — arrays of entries sorted by name, rebuilt when
  devices come and go; `scanning`; `scan()` / `stopScan()` (the page
  calls them on show / hide, like the Network page); `activate(entry)`
  (connect, disconnect, or pair + trust + connect, by section);
  `connectDevice(entry)`, `disconnectDevice(entry)`,
  `pairAndConnect(entry)`, `forget(entry)`; `openSettings()` (starts
  `blueman-manager` detached). Entry = `{ device, address, name, kind
  (headset/gamepad/keyboard/mouse/phone/speaker/other), status (the
  status line text), busy, failed, battery (-1 if none) }`; `busy` while
  connecting/disconnecting/pairing, `failed` for
  `Theme.btErrorShowMs` after a failed attempt. Pages never call
  the device objects directly. Dev: with `QS_DEBUG=1` and
  `QS_BT_FAKE=1` the lists come from fake devices (no adapter calls), and
  `svc-bluetooth` gains `fake <bool>` helpers for tests.
- **NightLight**: `available`, `state` (`off` / `manual` / `wind_down` /
  `bedtime`), `phase`, `temperature`, `active`, `readOnly`, `hint`,
  `busy`; `setOn(bool)` (no-op while `readOnly`, unavailable or busy).
  It owns the one `focus-display status --json` poll: `status` is the last
  parsed status object (`{}` when unreadable), and `apply(text)` takes
  status JSON printed by any `focus-display` command (Brightness passes
  the output of its sets).
  Dev: env `QS_FOCUS_DISPLAY` replaces the command path, for testing
  against a fake script.
- **KeepAwake**: `active`; `setActive`, `toggle`. The overlay owns the
  `IdleInhibitor` (it needs a window) and binds it to `active`.
- **Notifs**: `history` (newest first), `toasts` (oldest first, max
  `Theme.size.maxToasts`), `unread`, `dnd`; signal `received(entry)`;
  `toggleDnd`, `setDnd`, `dismiss(entry)`, `clear`, `invoke(entry,
  identifier)` (`"default"` for a click on the entry), `expireToast(entry)`,
  `markAllRead`, `setToastHovered(entry, bool)`, `bodyText(entry)` (the body
  made safe for `Text.StyledText`: only b/i/u kept, other tags stripped to
  their text, entities re-escaped, newlines as `<br>`; use it wherever a
  body is shown). Entry = QtObject
  `{ notification, time, read }`. Notifs owns the toast timeouts (low and
  normal: `Theme.anim.toastTimeout`, paused while hovered; critical:
  until dismissed). The Toasts module only renders `toasts` and reports
  hover.
- **OsdState**: `shown`, `kind` (`volume` / `mic` / `brightness`), `value`
  (0..1), `muted`, `monitor`; `show(kind, value, muted, monitor)` restarts
  the `Theme.anim.osdHide` timer, `hide()`. The Osd module only renders it
  (`wantShown: OsdState.shown`). Wave 2 calls `show()` from
  `Audio.adjusted` / `Brightness.adjusted`. (Named OsdState because the
  module is called Osd.)
- **Dev state (QS_DEBUG=1)**: each wave 2 service has an IpcHandler
  `svc-<name>` (`svc-hypr`, `svc-focus`, `svc-audio` (incl. OsdState),
  `svc-media`, `svc-network`, `svc-bluetooth`, `svc-nightlight`, `svc-brightness`,
  `svc-notifs`) with `state()` returning JSON. Some have small dev
  functions (e.g. `svc-nightlight set <bool>`). Singletons are created on
  first use, so a target exists only once some module references its
  service (Bluetooth and NightLight: from the control center on).
- **Session**: `actions` (`[{ id, label, command, confirm }]`, the power
  menu in order); `run(id)` (detached). Dev: with `QS_DEBUG=1` and
  `QS_SESSION_DRYRUN=1` it only logs the argv (both needed, so a stray
  export can't disable real power actions).
- **Apps**: `search(text)` -> DesktopEntry list, best first (empty text:
  recents newest first, then A-Z); `launch(entry)` (through `uwsm-app --`;
  terminal apps as `uwsm-app -- <Apps.terminal> <command>`, kitty; records
  recents); `recents`, `terminal`, `argvFor(entry)`. Recents persist in
  `Quickshell.statePath("apps-recents.json")` (env `QS_APPS_STATE`
  overrides). Dev: `QS_DEBUG=1` + `QS_APPS_DRYRUN=1` logs the argv instead
  of launching; `svc-apps` target (`state`, `search`, `all`, `argv`,
  `launch`) once the launcher has opened; `QS_LAUNCHER_QUERY` pre-fills
  the field.

## Bar (`modules/bar/`)

- `Bar` (full) and `CompactBar` get `screen` and `role`; the host sizes
  them to the bar strip (40 / 34 px).
- Full bar: left `Workspaces`, `WindowTitle`; centre `Clock`,
  `FocusStatus`; right `Privacy`, `MediaTitle`, `Volume`,
  `NetworkIcon`, `Tray`, `ControlCenterButton` (no `PowerButton` since
  2026-12-16).
  Compact: `Workspaces`; `Clock`, `FocusStatus`; no right group
  (2026-12-15).
- Every widget: `required property ShellScreen screen`. `Workspaces`
  and `WindowTitle` also `required property string monitor` (the role);
  `WindowTitle` takes `maxWidth` from `Bar.qml` so the left group never
  reaches the centre group.
- Shared helpers (wave 3): `BarPill` is the clickable bar item (pill of
  `Theme.bar.itemHeight`, `itemPadX` padding, `Theme.panel` hover):
  `interactive`, `buttons`, `contentSpacing`, `stepWheel`; signals
  `clicked(button)`, `scrolled(dx, dy)`, `stepped(direction)` (one step
  per 120 units of wheel, at most one per event, reset on reversal and
  after `Theme.wheelStaleMs`). `BarTooltip` (`text`, `shown`) is a small
  card drawn below the bar inside the overlay window; it takes no input.
  Privacy and FocusStatus show one after `Theme.bar.tooltipDelay`.
- Each stub already wires its click to `Panels` as the design says; keep
  those calls.
- Tooltips and hover popups (privacy apps, focus tooltip, window title)
  are drawn by the bar widget itself inside the bar, e.g. a small item
  or PopupWindow owned by the widget. There are no host surfaces for
  them and none will be added; ask before you need one.

## Components (`components/`)

Visuals built in wave 3; `gallery.qml` at the repo root (dev only, not
loaded by `shell.qml`) shows every component in every state:
`tools/snap.sh --tree gallery.qml --headless main --out <png>`. All have
`selected` (keyboard selection, 2 px `Theme.text` outline around the whole
control) and use the built-in `enabled`.
Sizes come from `Theme.controlSize`, glyphs from `Theme.icons`.

Keyboard navigation inside panels (the selection outline moving with
arrows/Tab, Enter/Space, ←/→ on sliders, letter shortcuts) is built in
wave 5. Until then components only expose `selected` and draw the
outline when it is true; panels don't manage selection yet.

- **Tile**: `icon`, `label`, `sublabel`, `checked`, `readOnly`,
  `shortcut`, `showHint`; signal `activated`.
- **Slider**: `value` (0..1), `icon`, `valueText`; signal `moved(value)`.
- **IconButton**: `icon`, `checked`, `tooltip`; signal `clicked`.
- **ListRow**: `icon`, `image`, `title`, `subtitle`, `trailing`,
  `highlighted`, `dismissable`; signals `activated`, `dismissRequested`.
- **Keycap**: `letter`, `shown`.
- Sizing: `Tile`'s default width is half the control center minus a gap;
  the owner's grid should set the width inside its own padding.
  `Slider` never sets its own `value`: bind it and write back on `moved`.

## AttachedPanel additions (wave 4a)

`standalone` (draw as a rounded card without the frame, for the fullscreen
windows), `suspended` (never open, content unloaded; the twin that is not
in use), `animateResize` (default true; off for toasts, which animate their
own stack height). Defaults keep the old behaviour.

## Wave 4b notes

- Dev IPC (QS_DEBUG=1 only): `svc-osd put <kind> <value> <muted>` (one
  handler in services/OsdState.qml; `debug demo true` first keeps the OSD up),
  `svc-power` (`key <up|down|enter|esc>`, `state`), `svc-apps` (above).
- Power menu: ↑/↓ + Enter/Space (auto-repeat ignored), click runs a row;
  confirm rows arm on the first press, run on the second; moving or Esc
  disarms (Esc accepted only then); closing clears the armed row.
- qmllint flags outer ids read inside a delegate as "unqualified": pass
  state through the model, or wrap one property in `// qmllint disable
  unqualified`.

## Theme additions (wave 4b)

`Theme.launcher.*` (rows, field, paddings, `maxResults` 6, placeholder
texts, fallback icon), `Theme.osd.*` (paddings, track, muted text and
fill opacity), `Theme.powerIcons` (glyph per action id),
`Theme.calendar.*` (cell and weekday heights).

## Theme additions (wave 4a)

`Theme.toast.*` (toast geometry), `Theme.popout.*` (menu glyphs, tray menu
row/width, Wi-Fi field), `Theme.controlCenter.*` (padding, section gap,
media cover and progress, time widths, `timeTick`), `Theme.coverFallbackIcon`.
Shared media card: `components/MediaPlayer.qml` (control center and the
media popout). Dev IPC: `debug tray <index>` opens the tray menu of the
n-th tray item on the first shell screen.

## Theme additions (wave 3)

- `Theme.bar.{itemHeight, itemRadius, itemPadX, activePadX, itemGap,
  trayIconSize, tooltipDelay, volumeStep, brightnessStep}`.
- Top-level: `cardRadius`, `hairline`, `sliderTrackHeight` (6, the
  mockup's track; `controlSize.sliderTrack` (4) is unused and stays only
  because Theme is append-only), `sliderValueWidth`, `rowIconSize`,
  `rowIconRadius`, `keycapRadius`, `closeIcon`, `wheelStaleMs`,
  `privacyDotSize`, `tooltipGap`, `tooltipZ`.

## Theme additions (wave 1b)

- `Theme.surface.{popoutWidth, calendarWidth, powerMenuWidth, toastWidth,
  placeholderHeight}` and `Theme.contentFade`.
- Lint: `Theme.font`, `Theme.size` and `Theme.anim` are typed as plain
  `QtObject`, so qmllint reports `Member "x" not found on type "QObject"`
  for every use. Correct code; see `docs/progress.md` for the fix that is
  waiting for approval. New groups are typed inline components (see
  `Theme.surface`) so lint checks them.
- qmllint does not know `UntypedObjectModel.values` (Pipewire nodes,
  Mpris players, Networking devices, Bluetooth devices, ...). Read it
  through a small untyped helper, e.g. `function listOf(model: var): var
  { return model.values; }`, as the wave 2 services do.
- `import Quickshell.Hyprland` fails in qmllint (the umbrella module's
  qmltypes is empty). Import `Quickshell.Hyprland._Ipc` (exports
  `Hyprland`, `HyprlandMonitor`, ...) or `Quickshell.Hyprland._FocusGrab`
  instead; both work at runtime.

## Wave 5 notes (keyboard)

- `components/KeyNav.qml` is the one selection helper. A panel lists its
  selectable items in reading order (`collect: () => [...]`), sets
  `flick` (kept scrolled to the selection) and `live` (true while open),
  takes the keys on its root (`focus: true`, `Keys.onPressed: event =>
  event.accepted = nav.handle(event.key, event.modifiers,
  event.isAutoRepeat)`) and routes `onKeyFed` the same way. KeyNav sets the
  items' `selected` itself; don't bind `selected` on items it manages.
- Item protocol (all optional): `keyActivate()` (Enter/Space; Tile,
  IconButton, ListRow, Slider, MenuRow, VolumeRow), `keyStep(dir, fine):
  bool` (←/→; Slider, VolumeRow), `keyDismiss()` (Delete; ListRow with
  `dismissable`), `navKey` (a value that survives a Repeater rebuild, to
  find the selection again; else the same position is kept). Hidden or
  disabled items are skipped (disabled sliders, the mic tile without a
  mic); read-only tiles are selectable but do nothing.
- Keys: ↑/↓ nearest item above/below (closest row, then column), ←/→ same
  row (or step a selected slider: `Theme.keyNav.sliderStep` 5 %, Shift
  `sliderFineStep` 1 %, rounded to a whole percent), Tab/Shift+Tab list
  order with wrap, Enter/Space activate, Delete dismiss. Auto-repeat moves
  and steps but never activates or dismisses. Unused keys bubble (Esc
  closes in the host).
- Start: opened by keyboard (`Panels.byKeyboard`) the control center
  selects its first tile, or the newest notification for the
  `notifications` section (nothing if the list is empty); opened by
  mouse (all popouts) nothing is selected until the first key, which selects the first item (↑ and
  Shift+Tab: the last). `KeyNav.afterShown(fn)` runs `fn` once the
  growing surface is visible (hidden items can't be selected).
- Additions: `Slider.activated` (Enter/Space; the control center mutes
  volume / mic with it), `MediaPlayer.navItems` (the three buttons),
  `MenuRow.selected` / `hasSubmenu`, `VolumeRow.selected`.
- Dev IPC (QS_DEBUG=1, exists while a KeyNav panel is open): `svc-keys key
  <up|down|left|right|tab|backtab|enter|space|delete|backspace|letter>
  <shift:bool>` (returns the selection as JSON), `svc-keys alt <bool>`
  (sets `Panels.altHeld`, stands in for holding Alt), `svc-keys state`.
  `svc-power click <index>` acts like a click on a power row.
- A selection that becomes hidden or disabled moves to a usable item
  (same entry by `navKey`, else the same position). The first and last
  items scroll the list fully to its top / bottom.
- Network page: while the password field is open the page ignores every
  key (Esc closes the field). Tray: held ←/→/Backspace never drill in or out.
- Power menu: an armed row says `Theme.keyNav.confirmByKey` when armed by
  Enter/Space and `confirmByClick` when armed by a click.

## Bluetooth page (2026-12-16)

- `modules/controlcenter/BluetoothPage.qml`: the page (design: Control
  center, Bluetooth page). `ControlCenter.qml` holds `page` (`""` or
  `"bluetooth"`), shows the page in a Loader (it exists only while shown:
  `Bluetooth.scan()` on creation, `stopScan()` on destruction), fades the
  content on a swap (`Theme.contentFade`), and its implicit size follows the
  shown page. `Panels.section === "bluetooth"` opens on the page (a later
  change of `section` swaps while open: to "bluetooth" opens the page, to
  anything else goes back). `controlcenter bluetooth` (IPC) = open with
  keyboard on the page. Going back calls `Panels.clearSection()` (sets
  `section` to "", the control center ignores that one change), so asking
  for the page again works.
- Keys: Shift+B opens the page; Backspace or the ‹ button goes back (the
  Bluetooth tile is selected if a key was used or the panel was opened by
  keyboard); B toggles Bluetooth on the page, other letters do nothing
  there; Enter/Space = a row's action (`Bluetooth.activate`), Delete =
  forget (paired and connected rows). KeyNav items on the page, in order:
  back, on/off, the rows (`navKey` = address), the settings row.
- `components/Tile.qml`: optional split. `property bool split` shows the
  `›` part (`Theme.tileSplitWidth`, faint divider); `signal expanded`
  fires on a click on it or Enter on `Tile.expandItem`, a separate KeyNav
  item (`selected` outline, `keyActivate()`). `Toggles.navItems` lists
  `bluetoothTile.expandItem` right after the tile, `Toggles.bluetoothExpanded`
  is the signal for the control center, `Toggles.bluetoothItem` the tile.
- `components/ListRow.qml` additions (all optional, old rows unchanged):
  `extras` (a named list, not the default property: `extras: [PillButton
  {...}]`) puts items at the right end, `extrasWidth` reserves their width
  (0 = none), `hovered`, `dismissOnDelete` (Delete emits `dismissRequested`
  without a dismiss button), `subtitleWarning`.
- `modules/controlcenter/DeviceSection.qml`: a Column with `rowRep`, one
  section of the page.
- Bluetooth service (fix round): `connected` / `paired` / `discovered` are
  reassigned only when their content (address, name, kind, status, busy,
  failed, battery) changes, so rows are not rebuilt on unrelated changes;
  they and `connectedCount` / `connectedName` are empty while `!enabled`.
  Entry `status` may be "Couldn't disconnect. Try again" (failed
  disconnect, found by the state going back to Connected); a pair that
  ends without `paired` is re-checked after `Theme.btPairRecheckMs`; a pair
  or connect on an already connected device just ends; `scanWanted` and a
  pending stop make `stopScan()` win over a late discovery start. Dev:
  `svc-bluetooth fakeAdapter <bool>` (no adapter), `scanWanted` in `state`.
- New components: `PillButton` (outline text button, `accentRow` for an
  accent row), `GhostButton` (fill-less round icon button), `Spinner`.
- Theme (appended, plain properties): `iconBt*` device glyphs, `iconForget`,
  `iconOpenExternal`, `tileSplitWidth`, `tileSplitInset`,
  `tileDividerOnAccent`, `pillHeight`, `pillPadding`, `pillOutlineOnAccent`,
  `btPulseDot`, `btPulseMinOpacity`, `btPulseMs`, `spinnerSize`,
  `spinnerStroke`, `spinnerMs`, `spinnerStartAngle`, `spinnerSweepAngle`,
  `btPairRecheckMs`, `btRowActionsWidth`, `btOffCardHeight`, `btFooterRowHeight`,
  `btFooterGap`; `btErrorShowMs` from the service (no new inline
  components: they break hot reload).
- The Available section shows while searching even with no devices (so
  "Searching" is visible); "No devices found" shows under it only when all
  three lists are empty.

## Network page (2026-12-16)

Design: Control center (Network tile), Network page, Keyboard, System
integration → Network. It replaces the `wifi` popout
(`modules/popouts/WifiList.qml`, removed) and nm-applet's tray menu.

- `modules/controlcenter/NetworkPage.qml`: the page, built like
  `BluetoothPage.qml` (which stays as it is): header, a scrolling body
  with the Ethernet and Wi-Fi sections (`DeviceSection`), the Wi-Fi off
  card, the "No network connections" line, the footer row. It takes the
  inline password field and the order-keeping re-sort from the old
  `WifiList.qml`. `Network.scan()` on creation, `stopScan()` on
  destruction. `needsKeyboard` is true while the password field is open.
  KeyNav items, in order: back, the Wi-Fi button (if any), the rows
  (`navKey`: wired = the device name, Wi-Fi = the network name), the
  settings row. The Ethernet row's KeyNav item is a wrapper around its
  `ListRow` (a row click does nothing; Enter/Space runs its button).
  Submitting the password field only connects, and only while the entry
  still `needsPassword`; otherwise it just closes the field. The page
  re-sorts on every replacement of `Network.networks` (and on a
  (dis)connect), so it never shows a destroyed entry.
  Dev (`QS_DEBUG=1`, fake mode only): `svc-netpage password <text>` fills
  the open field and submits it like Enter, `svc-netpage esc` acts like
  Esc in the field, `svc-netpage state` (pendingName, needsKeyboard,
  fieldFocus, clickGuard, row order).
- `ControlCenter.qml`: `page` gains `"network"` (same mechanism as
  "bluetooth": Loader, fade, click guard, `Panels.section`,
  `clearSection()` on going back). Shift+W opens it; back selects the
  network tile. Without a Wi-Fi device W opens the page too, as a
  keyboard action. On the page W toggles Wi-Fi (with a Wi-Fi device). It
  exposes `needsKeyboard` (the page's), which the overlay reads; while it
  is true, keys the field does not use stop in the control center.
- `Toggles.qml`: the Wi-Fi tile becomes the split network tile, first in
  the grid, always visible. `navItems` lists `networkTile.expandItem` right
  after it; `Toggles.networkExpanded` is the signal for the control
  center, `Toggles.networkItem` the tile. Its main part toggles Wi-Fi with
  a Wi-Fi device, else emits `networkExpanded` like the `›` part.
  Sublabel with Wi-Fi: the SSID, "Not connected" (on, no network), "Off".
- `components/Tile.qml`: optional `property bool iconWarning` draws the
  glyph in `Theme.warning` while the tile is enabled and not lit (the
  network tile's disconnected glyph). Default false: no change.
- `services/Panels.qml`: `toggleSection(name, screen, section)` (see
  Panels) and the dev `debug clickSection`.
- `modules/bar/NetworkIcon.qml`: always interactive;
  `Panels.toggleSection("controlcenter", root.screen, "network")`.
- `modules/frame/Overlay.qml`: the `wifi` AttachedPanel is gone.
- Theme: `trayHiddenIds` becomes `["blueman", "nm-applet"]` (the one edit
  to an existing token, approved 2026-12-16). No new tokens: the page
  reuses the `bt*` metrics and `popout.fieldHeight`.

## Power page (2026-12-16)

Design: Control center (session buttons) and Power page. Option C2
(2026-12-16) replaced the first build, C3 (a split Lock tile), the same day. It replaces the
`power` panel (`modules/power/PowerMenu.qml`, centred under the bar) and
the bar's `PowerButton`.

- `modules/controlcenter/PowerPage.qml`: the page. It keeps the old menu's
  behaviour (Session.actions in order; confirm rows arm on the first
  Enter/Space/click and run on the second on the same row; moving or Esc
  disarms, Esc accepted only then; auto-repeat never arms or runs; the
  armed hint is `Theme.keyNav.confirmByKey` / `confirmByClick`; running
  calls `Session.run(id)` then `Panels.close()`). Rows reuse `PowerRow`
  (moved next to the page). Header like the Bluetooth page: a `‹` back
  button and the title "Power". Its width is the control center's.
- `ControlCenter.qml`: `page` is `""`, `"bluetooth"` or `"power"`;
  `Panels.section === "power"` opens on (or swaps to) the power page, the
  same way as "bluetooth", including `Panels.clearSection()` on going back.
  Shift+L opens the page. Backspace or `‹` goes back (the Power ›
  button selected if a key was used or the panel was opened by keyboard). On the
  page letters do nothing. Opened by keyboard on the page, Lock (row 0) is
  selected. KeyNav items on the page: back, then the rows.
  While open, the control center keeps `Panels.section` naming the shown
  page: a page opened from inside (a `›`, the Power › button, Shift+B / Shift+L) calls
  `Panels.setSection(name)` (ignored by its own section handler), so the
  `power` toggle also closes a page opened that way. Shift+B / Shift+L act
  only in the main view (on a page they do nothing). The page is set from
  `Panels.section` once on creation, then only by `showPage()` (no binding,
  so a later section change always selects the page's start).
- Session buttons (C2): a right-aligned row at the top of the main view,
  above `Toggles`: `modules/controlcenter/SessionButtons.qml`, owned by
  `ControlCenter.qml` (`navItems` [lock, power], `powerItem`, `lock()`,
  signal `powerRequested`). An `IconButton` Lock
  (`Theme.powerIcons.lock`, tooltip "Lock") runs `Session.run("lock")`
  then `Panels.close()`; a Power › button (`IconButton` with `icon:
  Theme.icons.power`, `text: "Power"`, `trailingIcon:
  Theme.icons.chevronRight`) opens the power page through the same
  `showPage("power", …)` path. `components/IconButton.qml` (optional, old
  uses unchanged): `property string text` and `property string
  trailingIcon` turn it into a pill of the same height and fill (side
  padding `Theme.iconButtonPadX`, glyph/text gap `Theme.iconButtonGap`,
  both appended). Both are KeyNav items, first
  in the main view's order (before the tiles); a keyboard open still
  selects the first tile. The L key runs the Lock button; Alt shows an
  `L` keycap on it. `Toggles.qml` has no Lock tile; `Tile.expandIcon` is
  removed (`Theme.tileSplitIconExtra` / `tileSplitIconGap` stay, unused:
  Theme is append-only).
- Click guard (review fix): after every page swap (to a page or back),
  `ControlCenter.qml` swallows mouse presses, clicks, double-clicks and
  wheel over its content for `Qt.styleHints.mouseDoubleClickInterval` (at
  least `Theme.contentFade`), so the second click of a double-click on a
  tile's `›`, the Power › button or `‹` can't land on the new page. Keys are
  not affected; opening directly on a page starts no guard. `clickGuard`
  is in `svc-power state`.
- `services/Panels.qml`: the `power` IPC target maps to the control center
  with section "power" (see the IPC table). The `power` panel name is gone.
  New `setSection(name)` (used by the control center only, see above).
- `PowerRow` wraps a `ListRow` (it is not one): KeyNav sets its own
  `selected` and calls its `keyActivate()`, and `picked(byClick)` tells the
  page whether a click or Enter/Space armed the row. Any selection change
  on the page (a row or the back button) disarms. A click on a row moves a
  keyboard selection there first (only if one is shown).
- Removed: `modules/bar/PowerButton.qml`, the power surface in
  `Overlay.qml`, `modules/power/` (the page and row live in
  `modules/controlcenter/`). `Theme.surface.powerMenuWidth` stays
  (Theme is append-only) but is unused.
- Dev IPC (QS_DEBUG=1): `svc-power` (`key <up|down|enter|space|esc>`,
  `state`, `click <index>`) exists while the page is shown in an open
  control center. `key` goes through the control center's key handling
  (KeyNav); `esc` only disarms ("disarmed", else "bubble": it never
  closes). `state.current` is the selected row's index, -1 for none or
  the back button. Test shells run
  Session actions for real unless `QS_DEBUG=1 QS_SESSION_DRYRUN=1`
  (tools/lib.sh forces both).
