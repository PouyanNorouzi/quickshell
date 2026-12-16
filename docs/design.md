# Quickshell shell design

One Quickshell shell that replaces Waybar, dunst, the wob volume script and
wofi on one Arch Linux + Hyprland desktop. This document is the source of
truth for how it looks and behaves. The [build plan](build-plan.md) breaks it
into milestones.

Approved mockups: https://claude.ai/artifact/PxsqXypXJqhyChPDxxp8jx
- **Palette 8 variants** page, board **8b**: the approved look (layout B with
  the 8b palette).
- **Shortlist** page, board **B · Attached frame**: the layout with labels.
- The mockups use Inter for convenience. The real shell uses the fonts in
  [Typography](#typography).

## Context

- Hyprland, configured in Lua (`~/.config/hypr/hyprland.lua`).
- Two monitors:
  - **DP-1:** 2560×1440 @ 144 Hz, 10-bit, at 0,0. This is the main screen.
  - **HDMI-A-1:** 1920×1080, at -1920,-220, to the left and a bit higher.
- Quickshell 0.3.2 (Arch package `quickshell`).
- The shell replaces these:

  | Today | Replaced by |
  |---|---|
  | Waybar (`~/.config/waybar`) | the bar and its popouts |
  | dunst (`hl.exec_cmd("dunst")`) | the notification daemon |
  | `~/scripts/wpctl-volume-wob.sh` | the OSD |
  | wofi (`Super+R`) | the launcher |

- These stay as they are: hyprlock, hypridle, hyprpaper or awww, cliphist,
  grim/grimblast and hyprsunset.
- `focus` (`~/Projects/focus`) is the user's calendar-driven distraction
  blocker. Its daemon `focusd` decides "locked" or "open" from Google Calendar
  focus blocks. The shell **only displays** its status (see [Focus](#focus)).

## Layout: attached frame

The shell draws a solid frame around each screen. The top edge of the frame
is the bar. Every panel grows out of the frame as one continuous shape, never
as a floating card.

- **Frame:** 6 px on the left, right and bottom edges. The usable screen area
  inside the frame has 20 px rounded corners.
- **Bar:** the top edge of the frame, 40 px tall on DP-1 and 34 px on
  HDMI-A-1. It is the same colour as the frame, with no border or gap.
- **Panels:** attached to the frame edge they come from.
  - A panel's corners on the frame side are square. Its other corners are
    rounded (20–24 px).
  - Where a panel meets the frame there is a **concave fillet** (20 px radius),
    so the frame looks like it bends into the panel.
  - Panels use the frame colour, not a separate card colour.
- **Reserved space:** Hyprland must not place windows under the frame. The
  frame reserves 40 (or 34) px at the top and 6 px on the other edges.
  Panels and the OSD overlay windows and reserve nothing.

### Rendering (decided 2026-12-13)

One transparent overlay layer window per screen draws the frame, the bar
background and every panel, popout, toast and the OSD as **one continuous
shape**. A panel and the frame are never two separately drawn shapes, so the
fillets have no seams and a panel can open by the frame visibly stretching
out of its edge.
- The overlay covers the whole screen. Its input mask covers only the frame,
  the bar and whatever is open, so clicks everywhere else reach the windows
  below.
- Reserved space comes from separate, invisible exclusive-zone windows (top
  40/34 px, 6 px on the other edges). The overlay itself reserves nothing.
- Each module supplies the content and the size of its panel; one host per
  screen owns the shape, the mask, the motion and keyboard focus.

### Where things live

| Element | Position | Grows from |
|---|---|---|
| Workspaces, window title | bar, left | — |
| Clock, focus status | bar, centre | — |
| Privacy, media, volume, network, tray, control center button | bar, right (DP-1 only) | — |
| Calendar popup | under the clock | bar, centre |
| Control center | under the right end of the bar | bar, top-right corner. Its right side merges with the right frame edge |
| Launcher | bottom centre | bottom frame edge, rising upward |
| Notification toasts | right side, lower half | right frame edge, sliding left |
| OSD (volume, brightness, mic) | left side, vertically centred | left frame edge, sliding right |
| Power page | a page inside the control center (decided 2026-12-16) | bar, top-right corner (it is the control center) |
| Network page | a page inside the control center (decided 2026-12-16) | bar, top-right corner (it is the control center) |

Popouts for single modules open under that module. These are the volume
mixer, the tray menu and the media card. (The Wi-Fi list popout was
removed on 2026-12-16: networks live on the control center's
[Network page](#network-page).) They attach to the
bar with fillets, the same way the calendar does.

### Monitors

- **DP-1:** the full bar and every panel.
- **HDMI-A-1:** the same frame with a **compact bar**:
  - left: workspaces
  - centre: clock and focus status
  - right: nothing (Super+A opens the control center here; decided
    2026-12-15)
- A panel opens on the monitor where it was triggered:
  - by a mouse click: the monitor that was clicked
  - by a keyboard shortcut: the monitor with the focused window
    (`Hyprland.focusedMonitor`)
- Toasts and the OSD appear on the focused monitor.
- If a monitor is unplugged, its frame and bar go away. Nothing else changes.

## Palette: Charcoal + violet (8b)

Dark only. Do not add a light theme or derive colours from the wallpaper
(no matugen).

| Role | Colour | Used for |
|---|---|---|
| `frame` | `#18181d` | frame, bar, every panel background |
| `panel` | `#232329` | cards inside panels: toggles, list rows, media card, inactive buttons |
| `text` | `#eaeaee` | primary text and icons |
| `muted` | `#9e9eaa` | secondary text, inactive workspaces, timestamps |
| `accent` | `#9d8cff` | active workspace, toggles that are on, slider fills, selected row, today in the calendar |
| `onAccent` (`Theme.textOnAccent`) | `#18181d` | text and icons on an accent fill |
| `warning` | `#ffc46b` | degraded states: no network, focusd degraded, low battery |
| `alert` | `#ff7a93` | needs attention: mic in use, screen share, urgent notification, critical battery |

Faint overlays for lines and tracks: white at 6–20 % opacity.
- slider track: `rgba(255,255,255,.12)`
- separators: `.08`
- outline buttons: `.16`
- hover fill: `.08`

Rules:
- Use the accent sparingly. At most one accent-filled control per row of toggles.
- Warning and alert are for state. Never use them for decoration.
- All colours live in one `Theme` singleton. No colour literals anywhere else.
- In code the `onAccent` role is `Theme.textOnAccent`: a QML property can't
  start with `on` + a capital letter (it would be read as a signal handler).

## Typography

These fonts are already installed and used by Waybar:
- **UI:** Adwaita Sans, 13 px, weights 400, 500, 600 and 700.
- **Numbers** (clock, percentages, times): JetBrainsMono Nerd Font, 600.
- **Icons:** Symbols Nerd Font, everywhere: workspaces, status icons,
  toggles and the OSD. The mockup draws plain line icons only as stand-ins.
  Use Nerd Font glyphs in the real shell.

Sizes:
- bar text: 13 px
- panel body: 13 px
- secondary text: 12 px
- section labels: 11 px, uppercase
- large clock in panels: 24–26 px

## Components

### Bar (DP-1)

- **Workspaces:** Nerd Font icons, using the icon map from
  `~/.config/waybar/modules/shared.jsonc`:

  | Workspace | Glyph | Codepoint |
  |---|---|---|
  | 1 | 󱆃 | U+F1183 |
  | 2 | 󰈹 | U+F0239 |
  | 3 | 󰅴 | U+F0174 |
  | 4 | 󰈙 | U+F0219 |
  | 5 | 󰓇 | U+F04C7 |
  | 6 | 󰇮 | U+F01EE |
  | 7 | 󰙯 | U+F066F |
  | 8 | 󰓓 | U+F04D3 |
  | 9 | 󰍹 | U+F0379 |
  | 10 | 󰉋 | U+F024B |
  | any other | `•` | |
  | urgent | 󰀨 | U+F0028 |

  - Each monitor shows only its open workspaces: the ones Hyprland has
    on that monitor (they have windows, or are active), sorted by number.
    Same as Waybar today (`all-outputs: false`, no persistent
    workspaces). No special workspaces. (Decided 2026-12-13; replaces
    "always 1–5".)
  - The active workspace is an accent-filled rounded pill with the icon in
    `onAccent`.
  - The others show their icon in `muted`. Hover gives a `panel` fill.
  - A workspace with an urgent window shows the urgent icon in `alert`.
  - Click to switch. Scroll does nothing (same as the current Waybar).
- **Window title:** the active window's title in `muted`, cut off with an
  ellipsis at about 40 characters. Show the app icon if one is available.
- **Clock:** `h:MM AM/PM` (12-hour, e.g. `5:07 PM`) in the mono font, then the date `Sat 5 Dec` in `muted`.
  Click to open the calendar.
- **Focus status:** next to the clock (see [Focus](#focus)).
- **Privacy:** a dot that appears only when the mic or screen capture is in
  use, in the `alert` colour. Hover shows which app is using it.
- **Media:** `Artist — Title`, cut off at about 32 characters.
  - Click to open the media card.
  - Hide it when no MPRIS player exists.
- **Volume:** an icon.
  - Scroll changes the volume by 5 %.
  - Click opens the mixer popout: output and input device, a slider for each
    app, and mute.
  - When muted, the icon turns `warning`.
- **Network:** an icon (Wi-Fi strength, wired or disconnected).
  - Click opens the control center on the [Network page](#network-page)
    (or swaps an open control center to it); if the control center is
    already on that page on this monitor, the click closes it (decided
    2026-12-16). Always clickable, also on a PC without Wi-Fi.
  - When disconnected, the icon turns `warning`.
- **Tray:** system tray icons. Left-click activates the app, right-click
  opens its menu as an attached popout.
- **Control center:** a tune icon (md-tune) with the unread notification
  count beside it, the last item on the right.
  - Click toggles the control center, opened at the top.
  - When do-not-disturb is on, it shows a crossed-out bell instead of the
    tune icon.
  - Decided 2026-12-15: it replaces the old bell and brightness icons,
    which both opened the control center. Brightness has no bar icon; it
    is set with the control center sliders and the brightness keys, and
    the OSD shows changes.
- No power button (removed 2026-12-16): the power actions moved into the
  control center (its Lock and Power buttons and the
  [power page](#power-page)). The
  old menu opened at the centre of the bar, far from the icon in the
  corner.

### Bar (HDMI-A-1, compact)

Workspaces and the clock with focus status, same behaviour as on DP-1.
No right group and no control center button (decided 2026-12-15):
Super+A opens the control center on this monitor.

### Control center

It grows from the top-right corner, 380 px wide.

At the very top, above the toggles, a short right-aligned row of
**session buttons** (decided 2026-12-16, option C2 of the canvas "Power
menu placement"; it replaced C3, a split Lock tile, the same day), in the
look of the pages' round header buttons:
- a round **Lock** icon button: locks the screen at once and closes the
  panel;
- a **Power ›** button (power icon, "Power", `›`): opens the
  [power page](#power-page).

A single click never shuts down, reboots or suspends.

Then, from top to bottom:

1. **Toggles**, in a 2-column grid of tiles:
   - Network (Ethernet or Wi-Fi)
   - Bluetooth
   - Do not disturb
   - Night light (through `focus-display`, see [Night light](#night-light))
   - Keep awake (idle inhibitor)
   - Mute mic

   A tile that is on uses the accent fill. Each tile has a letter shortcut
   (see [Keyboard](#keyboard)).
   - The Bluetooth tile is split (decided 2026-12-16): the main part
     turns Bluetooth on and off, a `›` part at its right end (behind a
     faint divider) opens the [Bluetooth page](#bluetooth-page).
   - The Network tile (decided 2026-12-16, replaces the Wi-Fi tile; first
     in the grid, always shown) is split the same way; its `›` opens the
     [Network page](#network-page).
     - Without a Wi-Fi device (this PC): label "Ethernet", sublabel the
       wired connection's name ("Wired connection 1") or "Not
       connected"; the wired glyph, or the disconnected glyph in
       `warning`; accent fill while wired is connected. Both parts open
       the page (there is nothing to toggle).
     - With a Wi-Fi device: label "Wi-Fi", sublabel the SSID (or "Off"
       while Wi-Fi is off); the Wi-Fi strength glyph or Wi-Fi off; accent
       fill while Wi-Fi is on. The main part turns Wi-Fi on and off.
2. **Sliders:** volume, microphone, DP-1 brightness, HDMI-A-1 brightness.
   Each shows its value. A brightness slider is disabled while
   `focus-display` can't report that monitor's brightness (see
   [Brightness](#brightness)).
3. **Focus status card.** Read-only (see [Focus](#focus)).
4. **Media card:** cover art, title, artist, a progress bar and
   play/pause/previous/next. Hidden when there is no player.
5. **Notifications:** a "Clear all" button, then the history, newest first.
   Each item can be dismissed. Clicking an item runs its default action.

#### Bluetooth page

Decided 2026-12-16, after the mockup "Bluetooth menu in the control
center" (canvas artifact, approved by the user). Windows 11 style: the
page **replaces the control center's content in place** (page swap, not an
inline list). The panel shape resizes to the page; the content fades as
on open (`Theme.contentFade`). Going back shows the control center at the
top again.

- **Header:** a round `‹` back button, the title "Bluetooth", and at the
  right a round on/off button (accent fill while on), the round
  `IconButton` look. No Windows-style switch.
- **Sections**, each with a small uppercase muted label (like the
  popouts' section labels), rows in the `ListRow` look (50 px, a 26 px
  icon box, name, one status line):
  1. **Connected:** connected devices, accent fill. Status:
     "Connected", plus " · battery N %" when the device reports one.
  2. **Paired:** paired devices that are not connected. Status "Paired".
  3. **Available:** unpaired devices found by scanning. Status
     "Not paired". The label has a muted "Searching" with a pulsing dot
     while the adapter is discovering. Devices without a real name (only
     an address) are hidden.
  A section with no devices is not shown. If all are empty and Bluetooth
  is on: a muted "No devices found" line under Available.
- **Device icons** by the BlueZ icon name: headset/headphones, gamepad,
  keyboard, mouse, phone, speaker, else the Bluetooth glyph.
- **Actions:**
  - Click on a connected row: disconnect. On a paired row: connect. On an
    available row: pair, trust, then connect.
  - On hover or keyboard selection a row shows its action as a small
    outline button ("Disconnect" / "Connect"; on the accent row the
    outline is in `textOnAccent`). Paired and connected rows also show a
    forget (trash) icon button.
  - Busy: "Connecting…", "Disconnecting…" or "Pairing…" with a small
    spinner in place of the buttons.
  - Failure: the status line says "Couldn't connect. Try again" (or
    "Couldn't pair. Try again", "Couldn't disconnect. Try again") in
    `warning`, for a few seconds (on an accent row it stays in
    `textOnAccent`).
- **Scanning** runs only while the page is shown, and stops when it is
  left or the panel closes.
- **Bluetooth off:** the sections are replaced by a card "Bluetooth is
  off" / "Turn it on to see your devices"; the header button turns it on.
  With no Bluetooth adapter the card says "No Bluetooth adapter" (muted)
  and the header button is disabled.
- **Footer:** under a separator, a "More Bluetooth settings" row with an
  open-external icon. It starts `blueman-manager` and closes the control
  center.
- **Pairing prompts** (PIN, passkey) come from blueman-applet, which stays
  running as the BlueZ agent. Its own tray icon is turned off (decided
  2026-12-16; see [Bluetooth](#bluetooth)).

#### Network page

Decided 2026-12-16, after the mockup "Network menu in the control center"
(canvas artifact, approved by the user). It replaces the Wi-Fi list
popout and nm-applet's menu. Same frame as the Bluetooth page: the page
replaces the control center's content in place, the panel shape resizes,
the content fades, going back shows the control center at the top.

- **Header:** a round `‹` back button, the title "Network", and at the
  right a round Wi-Fi on/off button (accent fill while on). The Wi-Fi
  button exists only while a Wi-Fi device exists.
- **Sections**, labelled like the Bluetooth page's, rows in the `ListRow`
  look:
  1. **Ethernet:** one row per wired device **with a cable plugged in**
     (decided by the user: an unplugged port is not shown at all). Title:
     the connection's name ("Wired connection 1"; the device name if it
     has none). Status: "Connected · 1 Gb/s" (link speed), "Not
     connected", "Connecting…", "Disconnecting…". Accent fill while
     connected. A section with no rows is not shown.
  2. **Wi-Fi** (only with a Wi-Fi device): the label has the muted
     "Searching" with a pulsing dot while scanning. The connected network
     first (accent fill), then by signal strength. Each row: the strength
     glyph, the name, and a status line: "Connected · Secured",
     "Saved · Secured", "Saved", "Secured" or "Open". Hidden networks
     (no name) are not listed. With nothing found: "No networks found".
- **Actions:**
  - **Ethernet acts only through its button** (decided 2026-12-16): on
    hover or keyboard selection the row shows "Disconnect" / "Connect"
    as a small outline button; a click on the row itself does nothing, so
    a stray click can't cut the wired network. Enter/Space on a selected
    Ethernet row runs the button.
  - Wi-Fi rows act on a click, like Bluetooth rows: a connected network
    disconnects; a saved or open network connects; a new secured network
    opens an inline password field under its row (Enter connects, Esc
    closes the field; while it is open the page takes the keyboard and
    rows keep their order). On hover or selection a Wi-Fi row shows its
    action button, and saved networks also a forget (trash) icon button.
  - Busy: "Connecting…" / "Disconnecting…" with a small spinner in place
    of the buttons. Failure: "Couldn't connect. Try again" (or "Couldn't
    disconnect. Try again") in `warning`, for a few seconds (on an accent
    row in `textOnAccent`).
- **Scanning** for Wi-Fi runs only while the page is shown.
- **Wi-Fi off:** the Wi-Fi section's rows are replaced by a card "Wi-Fi
  is off" / "Turn it on to see networks"; the header button turns it on.
  The Ethernet section stays.
- **Nothing to list** (no wired device with a cable, no Wi-Fi device):
  one muted line, "No network connections".
- **Footer:** under a separator, a "More network settings" row with an
  open-external icon. It starts `nm-connection-editor` and closes the
  control center.
- **Password prompts** for VPNs and enterprise Wi-Fi come from nm-applet,
  which stays running as NetworkManager's secret agent; its tray icon is
  hidden (see [Network](#network)).

Removed from Waybar on purpose:
- The CPU and RAM readouts in the utilities drawer. They are out of scope.
- The separate idle-inhibitor button. It is now the "Keep awake" toggle.

### Notifications

The shell is the notification server: it replaces dunst.
- **Toasts** slide out from the right frame edge in the lower half of the
  screen.
  - Up to 3 are visible at once, newest at the bottom, nearest the frame.
  - Each shows the app icon, app name, time, summary, body (2 lines at most)
    and up to 3 action buttons.
- **Timeout:**
  - low and normal urgency: 6 s, paused while hovered
  - critical: stays until dismissed, with an `alert` outline
- **While the control center is open** on a screen, no toasts show on
  that screen: its notification list already shows them. They come back
  when it closes (decided 2026-12-14).
- **Do not disturb:** no toasts. Everything still goes to the history.
  Critical notifications still show.
- **Over fullscreen windows:** toasts show on top of a fullscreen window
  (game, video). The frame is hidden there, so a toast is drawn as a
  standalone rounded card at the same place. Do not disturb is the way to
  silence them; there is no separate setting.
- **Sound** (decided 2026-12-15): a new notification plays
  `/usr/share/sounds/ocean/stereo/message-new-email.oga` (Ocean theme,
  `ocean-sound-theme`) with `pw-play`, the same sound for every urgency.
  - Do not disturb: silent, except critical notifications.
  - Silent when the sender sets the `suppress-sound` hint.
  - Silent for replacements (`replaces_id`, e.g. progress updates) and for
    the history rebuilt after a reload.
  - Bursts play once: at most one sound per second.
  - A missing file or a failed `pw-play` stays silent; no error toast.
  - No separate sound setting; Do not disturb is the way to silence it.
- **History:** kept in memory for the session. It is listed in the control
  center and keeps its contents across a Quickshell reload
  (`keepOnReload`). Do not save it to disk.
- **Supported:**
  - actions
  - images
  - body markup (rendered as plain text if the markup is unsafe)
  - the `value` hint, shown as a progress bar
- **Removing dunst:** delete `hl.exec_cmd("dunst")` from autostart. Only one
  notification server can own the D-Bus name at a time.

### OSD

- It slides out from the left frame edge when the volume, mic mute or DDC
  brightness changes. This includes changes made by media keys and keybinds,
  not only by the shell.
  - The brightness case needs `focus-display` to report brightness (see
    [Brightness](#brightness)). While it doesn't, the OSD shows only volume
    and mic mute.
- It is a vertical pill about 52×220 px:
  - the value at the top
  - a vertical fill bar in the middle
  - the icon at the bottom
  - mic mute shows only the icon, in `alert` while muted
- It hides 1.2 s after the last change.
- It also shows over fullscreen windows, as a standalone rounded pill.
- Do not disturb does not affect it: it only appears in response to the
  user's own key presses or changes.

### Launcher

- It rises from the bottom frame edge, centred, 560 px wide.
- The search field is at the bottom, next to the frame edge. Results stack
  above it, and the best match is just above the field.
- It does fuzzy search over desktop entries and ranks recently launched apps
  higher.
- **Modes:** decided later. The design reserves the prefixes `>` (command),
  `=` (calculator), `:` (emoji) and `/` (windows), but only app search is in
  scope for the first version.
- **Keys:** Enter launches, Esc closes, ↑/↓ move through the results.
- Apps launch through `uwsm-app --`. The current power menu already uses it.

### Calendar popup

> **Placeholder.** A separate agent is designing the calendar. The first
> mockup (canvas page **Later**) was too big. That agent's design will
> replace this section.

What is decided so far:
- It opens from the clock, as a popout attached under the bar.
- It has a **day** view and a **week** view, so the user doesn't need to open
  Google Calendar.
- It is read-only. Focus blocks (the events that lock) look different from
  ordinary events.
- Likely data source: the same private iCal link for the main calendar that
  `focusd` reads. The shell can ask `focusd`, or fetch the feed itself.
- Open: whether the Work calendar is shown. `focus` deliberately ignores it.
- Open: a "next event" chip in the bar, and reminders before events.

Until the design exists, clicking the clock or pressing Super+D opens a
minimal month grid with today highlighted.

### Power page

Decided 2026-12-16 (option C2 of the canvas "Power menu placement",
approved by the user). It replaces the separate power menu that dropped
from the centre of the bar.

A page of the control center, shown the same way as the
[Bluetooth page](#bluetooth-page): it replaces the content in place, the
panel shape resizes to it, and going back shows the control center at the
top again.

- **Header:** a round `‹` back button and the title "Power".
- **Rows**, in the `ListRow` look, each with its icon:

| Item | Runs |
|---|---|
| Lock | `hyprlock` |
| Log out | `hyprshutdown --no-exit -t 'Logging out...'` |
| Suspend | `systemctl suspend` |
| Reboot | `hyprshutdown -t 'Restarting...' --post-cmd 'systemctl reboot'` |
| Shut down | `hyprshutdown --post-cmd 'systemctl poweroff'` |

- Lock, Log out and Suspend run on one click or Enter. Reboot and Shut
  down arm first: an `alert` outline and "Press Enter again to confirm"
  (or "Click again to confirm"); the second press on the same row runs
  them. Moving to another row or Esc disarms.
- Running an action closes the panel.
- Opened from the control center's Power › button, Shift+L, or
  Super+Esc (see [Keyboard](#keyboard)).

## Focus

The focus module shows status. **It is never a toggle.** The calendar decides
the lock, and the existing Hyprland binds (`Super+Shift+F` to turn focus on,
`Super+Ctrl+F` to turn it off) stay as they are.

- **Source:** `focus status --json` at `/usr/local/bin/focus`, polled every
  15 s.
- **Output fields:**
  - `text`, for example "Deep work until 3:30 PM" or "Open, locks 4:00 PM"
  - `class`: `locked`, `open` or `unavailable`
  - `tooltip`: the full status line
  - `title`: the current block's title, or null (added to `focus` on
    2026-12-13 for the control center card)
- **States:**
  - `locked`: a lock icon in `text` and the text in the bar
  - `open`: the text in `muted`, with no icon
  - `unavailable`: hide it
  - If the text contains `· degraded`, the icon turns `warning`
- **Card in the control center:** "Focus locked · ‹title›", then the tooltip
  line in `muted`.
- A YouTube override, if active, is part of the text. The shell doesn't parse
  it.

## Keyboard

Global binds go in `hyprland.lua` and call the shell over IPC
(`qs ipc call <target> <function>`). Each panel defines an `IpcHandler`.

| Key | Action | Note |
|---|---|---|
| Super+R | Toggle launcher | replaces the current `wofi --show drun` bind |
| Super+A | Toggle control center | |
| Super+D | Toggle calendar | |
| Super+N | Open control center at notifications | |
| Super+Esc | Toggle the control center on its power page | same `power` IPC target, so the bind is unchanged |
| Super+Shift+N | Toggle do-not-disturb | the only global quick action |

These keys are free in the current config, except Super+R, which is
deliberately taken over. Media keys, volume keys and mic mute keep their
existing binds. The brightness keys will be rebound to go through `focus-display`
(see [Brightness](#brightness)); editing
`hyprland.lua` for that needs the user's go-ahead. The OSD reacts to the
change all these keys make.

**Inside an open panel**, the panel takes keyboard focus:
- Arrows and Tab move the selection, which is drawn as a 2 px `text`
  outline.
- Enter or Space toggles or activates the selection.
- ←/→ move a selected slider by 5 %. Shift+←/→ move it by 1 %.
- Esc closes the panel. Clicking outside it also closes it.
- **Letter shortcuts** in the control center: W the network tile (does
  what a click on its main part does), B Bluetooth,
  D do-not-disturb, N night light, K keep awake, M mute mic, L lock. Each letter acts
  straight away, except N while night light follows the calendar (see
  [Night light](#night-light)).
  - Key hints (small keycaps on the tiles) appear **only while Alt is held**.
- **Bluetooth page** (decided 2026-12-16): Shift+B in the control center
  opens it; the tile's `›` part is its own selection stop (→ from the
  tile), Enter on it opens the page. On the page: arrows and Tab move over
  the back button, the on/off button, the rows and the settings row;
  Enter/Space runs a row's action; Delete forgets a paired device;
  Backspace or `‹` goes back to the control center (the Bluetooth tile
  selected). Esc closes the panel, as everywhere. B still toggles
  Bluetooth on the page too.
- **Network page** (decided 2026-12-16): Shift+W in the control center
  opens it; the network tile's `›` part is its own selection stop. On the
  page: arrows and Tab move over the back button, the Wi-Fi button, the
  rows and the settings row; Enter/Space runs a row's action (on an
  Ethernet row: its Connect / Disconnect button); Delete forgets a saved
  Wi-Fi network; Backspace or `‹` goes back (the network tile selected).
  W toggles Wi-Fi on the page (with a Wi-Fi device); other letters do
  nothing there. Esc closes the panel; while the password field is open,
  Esc closes only the field.
- **Power page** (decided 2026-12-16): Shift+L in the control center or
  Super+Esc opens it. The Lock and Power › buttons come first in the
  selection order (↑ from the first tile reaches them); opening the
  control center by keyboard still selects the first tile. Super+Esc closes the control center if it is
  already on the power page on that monitor, and otherwise opens it there
  (or swaps an open control center to the page), with Lock selected. On
  the page: ↑/↓ and Tab move over the back button and the rows; Enter or
  Space runs a row (a held key never runs or arms: auto-repeat is
  ignored); Esc disarms an armed row, else closes the panel; Backspace or
  `‹` goes back (the Power › button selected). Other letters do nothing
  there. While Alt is held, the Lock button shows an `L` keycap.
- Only one panel is open at a time. Opening another closes the first.

## Behaviour and motion

- Panels grow out of their edge: the shape extends from the frame, and the
  content fades in after it.
  - opening: 180 ms, ease-out
  - closing: 140 ms
  - No bounce.
- Toasts slide in from the right edge over 200 ms. Dismissing one slides it
  back out.
- The OSD slides in from the left edge over 120 ms.
- While a panel is open, clicking outside it closes it. The desktop is not
  dimmed.
- Panels never steal focus unless they were opened with the keyboard or need
  typing (the launcher, the Wi-Fi password field).

## System integration

| Area | Source |
|---|---|
| Workspaces, windows, monitors | `Quickshell.Hyprland` |
| Audio (volume, devices, per-app streams, mic) | `Quickshell.Services.Pipewire` |
| Media | `Quickshell.Services.Mpris` |
| Tray | `Quickshell.Services.SystemTray` |
| Notifications | `Quickshell.Services.Notifications` (`NotificationServer`) |
| DDC brightness | `focus-display status --json` (the `brightness` field) and `focus-display brightness OUTPUT PERCENT` (see [Brightness](#brightness)) |
| Network | `Quickshell.Networking` (built into 0.3.2). The Network tile and page always exist; their Wi-Fi parts (the Wi-Fi button and section, the tile's Wi-Fi state, the icon's Wi-Fi state) only while a Wi-Fi device exists. This PC is wired only today. See [Network](#network). |
| Bluetooth | `Quickshell.Bluetooth` (0.3.2 has it). Pairing agent: blueman-applet (see [Bluetooth](#bluetooth)) |
| Night light | `focus-display status --json` and `focus-display night-light on\|off\|toggle` (see [Night light](#night-light)). The shell never calls `hyprctl hyprsunset` |
| Keep awake | an idle inhibitor (`Quickshell.Wayland` `IdleInhibitor`) |
| Focus | `focus status --json` |

### Bluetooth

- The shell reads and drives BlueZ through `Quickshell.Bluetooth`: power,
  discovery, connect, disconnect, pair, trust, forget.
- 0.3.2 has no pairing-agent API, so `blueman-applet` stays running as the
  agent and shows PIN/passkey prompts in its own dialogs (decided
  2026-12-16).
- blueman's tray icon is hidden by the bar: blueman's `StatusIcon` plugin
  cannot be disabled (its dependencies are not unloadable), so the tray
  hides items whose id is in `Theme.trayHiddenIds` (blueman) (decided
  2026-12-16).
- "More Bluetooth settings" starts `blueman-manager`.

### Network

- The shell reads and drives NetworkManager through
  `Quickshell.Networking`: Wi-Fi on/off, scanning, connect (with a
  password for a new network), disconnect, forget, and connect /
  disconnect of the wired connection.
- `nm-applet` stays running (it starts from
  `/etc/xdg/autostart/nm-applet.desktop`) as NetworkManager's secret
  agent for VPN and enterprise Wi-Fi prompts. Its tray icon is hidden by
  the bar: `nm-applet` is in `Theme.trayHiddenIds` (decided 2026-12-16).
  With blueman's and nm-applet's icons hidden, this PC's tray is empty
  and takes no space.
- "More network settings" starts `nm-connection-editor`.

### Brightness

DDC brightness goes through `focus-display`, like night light (see
[Night light](#night-light), Ownership). The shell both reads and sets
brightness through it, and so do the brightness keys. It never talks to
the displays itself: it doesn't
call `ddcutil`, `~/.config/waybar/waybar-ddc-module.sh` or any other DDC
script, not even to read.

`focus-display` reads and sets DDC brightness since 2026-12-13 (`focus`
commit `4da6203`). The monitors it handles are the ones with an `output`
in `~/.config/focus/display.toml` (DP-1 and HDMI-A-1 today). The shell
doesn't edit that file.

**Read.** Brightness is part of the night-light status the shell already
polls (see [Night light](#night-light), Status). One poll serves both:
the shell does not run a second `status --json` loop.

- `brightness` maps each output to `{"percent": P, "limit": L}`, and is
  `{}` when the companion is unreachable. A status without `brightness`
  (an older companion) counts as `{}`.
- `percent`: the current brightness, 0 to 100, or `null` while unknown
  (not read yet, or the last DDC call failed).
- `limit`: the highest percent a set may ask for. 100 by day, the preset
  level during wind-down and bedtime, or `null` when no set is possible
  yet.
- The companion reads each monitor every 30 s (`brightness_read_seconds`),
  so a change made with the monitor's buttons shows up that long after it
  happens. A value set through `focus-display` is in the status at once.
- `ddc_unavailable` lists monitors whose last DDC call failed. Their
  `percent` is `null` too, so the shell needs only `percent`.

**Set**, for the sliders and the brightness keys:

```
/usr/local/bin/focus-display brightness DP-1 45   # output, whole percent 0-100
```

- It prints the resulting status as the same one-line JSON. An accepted
  value is in it at once; the companion writes it to the monitor within
  about a second, and only the latest value when several arrive while one
  is being written.
- Send at most one request every 300 ms per monitor
  (`Theme.anim.brightnessCoalesce`), always the latest value.
- Exit codes:

  | Code | Meaning |
  |---|---|
  | 0 | accepted |
  | 1 | companion unreachable (the unavailable status is printed) |
  | 2 | refused: a calendar preset is active and the value is above `limit` |
  | 3 | not accepted: bad percent, unknown output, brightness not known yet, or the companion is busy. Retry is safe |

- During wind-down and bedtime the preset wins, but the shell may dim
  further: values up to `limit` are applied and kept until the next change
  of lighting phase. The shell clamps a set to `limit` instead of sending a
  value that would be refused.

**What the shell shows**
- A monitor's brightness slider in the control center is enabled while
  its `percent` and `limit` are both known, and disabled otherwise (there
  is no bar icon since 2026-12-15). While the companion is down every
  brightness slider is disabled and the OSD has no brightness case.
- The OSD shows brightness when it changes from anywhere: the shell's own
  sets at once, outside changes when the next poll sees them. The first
  value after startup or after the companion comes back is not a change.
- Brightness keys: `XF86MonBrightnessUp/Down` call `qs ipc call
  brightness up|down`, which steps the focused monitor by
  `Theme.bar.brightnessStep` through `focus-display` (since the wave 6
  switch-over, 2026-12-14).

### Night light

The control center's Night light tile works through `focus-display`, the
bedtime-lighting companion from the `focus` project (`~/Projects/focus`),
which runs as a systemd user service.

**Ownership**
- `focus-display` is the only program that writes the Hyprsunset
  temperature, the gamma and the DDC brightness.
- The shell never calls `hyprctl hyprsunset` and never changes the display
  temperature in any other way. It only reads and toggles night light
  through the two commands below.

**Status.** Poll every few seconds. The call is cheap and never waits on the
display.

```
/usr/local/bin/focus-display status --json
```

- It always exits 0 and prints one JSON line, for example:
  `{"available": true, "phase": "day", "night_light": "manual", "temperature": 4000}`
- `available`: `false` when the companion isn't running or Hyprsunset can't
  be reached.
- `phase`: `"day"`, `"wind_down"`, `"bedtime"`, or `null` when `focusd` or
  its calendar data is unavailable. `null` behaves like `"day"`.
- `night_light`: `"off"`, `"manual"`, `"wind_down"` or `"bedtime"`.
- `temperature`: the applied colour temperature in kelvin, or `null` when
  the display is neutral.
- When the companion is down it prints:
  `{"available": false, "phase": null, "night_light": "off", "temperature": null}`
- If the command itself is missing (the updated focus package or the
  `/usr/local/bin/focus-display` wrapper isn't installed yet), treat that as
  unavailable.

**Change**, on a tile click:

```
/usr/local/bin/focus-display night-light on|off|toggle
```

- The change takes effect before the command returns. It prints the
  resulting status on stdout as the same one-line JSON, so the shell can
  redraw the tile right away without waiting for the next poll. When it
  fails it also prints a short message on stderr.
- Exit codes:

  | Code | Meaning |
  |---|---|
  | 0 | applied |
  | 1 | companion unreachable (the unavailable JSON is printed) |
  | 2 | refused because a calendar preset (`wind_down` or `bedtime`) is active |
  | 3 | not applied because Hyprsunset is unavailable or the companion is busy |

- Exits 2 and 3 never change anything, so retrying is safe.
- Prefer `on`/`off` over `toggle` when the shell knows the state it wants:
  then a repeated request can't flip the light back.
- After exit 1, don't retry automatically. Poll the status again.

**Drawing the tile**

| Status | Tile |
|---|---|
| `available: false` | unavailable, shown disabled |
| `night_light: "off"` | off |
| `night_light: "manual"` | on (manual) |
| `night_light: "wind_down"` or `"bedtime"` | on because of the calendar. A click can't turn it off (exit 2), so the tile is read-only and shows a hint such as "Following bedtime". Click, Enter/Space and the N shortcut do nothing in this state |

**Behaviour the shell expects but does not enforce**
- Manual night light changes only the colour temperature, never the
  brightness or gamma. Its temperature is `night_light_temperature` in
  `~/.config/focus/display.toml` (default 4000 K). The shell doesn't edit
  that file.
- During wind-down and bedtime the calendar preset wins.
- Manual night light turns itself off at the next change of lighting phase.
  After the Wake up event the day starts neutral, even if it was left on the
  night before. On a night with no Wind-down event it stays on until the
  next phase change.
- Manual night light is not kept across a companion restart, and stopping
  the companion restores neutral lighting. The tile therefore always follows
  the polled status, never its own remembered state.

Before using any service type, agents verify its name and API against the
Quickshell 0.3.2 docs.

## Out of scope (for now)

- Calendar design (see the placeholder above)
- Launcher modes other than app search
- Clipboard history
- Workspace overview
- Wallpaper picker
- Lock screen (hyprlock stays)
- CPU, RAM and temperature readouts
- Battery (desktop)
- Theming that changes with the time of day
- A light theme

## Open questions

1. **Calendar:** a separate agent is handling it. Open: the design, the data
   source (`focusd` socket or direct iCal), whether to include the Work
   calendar, and the next-event chip and reminders.

## Resolved

- **DDC brightness ownership:** brightness goes through `focus-display`
  too, both reading and setting. `focus-display` has had both since
  2026-12-13 (see [Brightness](#brightness)).
- **Night light vs. bedtime lighting:** night light goes through the
  `focus` display companion (see [Night light](#night-light)).
- **Workspace indicators:** Nerd Font icons from the Waybar icon map.
- **Toasts and OSD over fullscreen:** shown, as standalone cards; do not
  disturb silences toasts, never the OSD (decided 2026-12-13).
- **Clicking outside an open panel** closes it and the click does not reach
  the window below. Tested 2026-12-13: Hyprland's focus grab swallows the
  click too, so pass-through isn't reliably possible.
- **Rendering:** one overlay window per screen draws the frame and all
  panels as one shape (see [Rendering](#rendering-decided-2026-12-13)).
- **Network and Wi-Fi:** `Quickshell.Networking` instead of `nmcli`. The
  Wi-Fi parts are built but hidden while there is no Wi-Fi device; the
  Network page and tile always show (decided 2026-12-16).
- `focus-display status --json` may print extra fields (for example
  `ddc_unavailable`). The shell ignores fields it doesn't use.
