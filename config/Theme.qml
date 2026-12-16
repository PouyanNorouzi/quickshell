pragma Singleton

import QtQuick
import Quickshell

// Single source of design tokens. Values come from docs/design.md.
// Append new tokens at the end only. Token groups are typed inline
// components (not plain QtObject) so qmllint can check member names.
Singleton {
    // Colours
    readonly property color frame: "#18181d"
    readonly property color panel: "#232329"
    readonly property color text: "#eaeaee"
    readonly property color muted: "#9e9eaa"
    readonly property color accent: "#9d8cff"
    readonly property color textOnAccent: "#18181d"
    readonly property color warning: "#ffc46b"
    readonly property color alert: "#ff7a93"
    readonly property color track: Qt.rgba(1, 1, 1, 0.12)
    readonly property color separator: Qt.rgba(1, 1, 1, 0.08)
    readonly property color outline: Qt.rgba(1, 1, 1, 0.16)
    readonly property color hover: Qt.rgba(1, 1, 1, 0.08)
    readonly property color transparent: "transparent"

    // Fonts: families, sizes (px) and weights
    readonly property FontTokens font: FontTokens {}
    component FontTokens: QtObject {
        readonly property string ui: "Adwaita Sans"
        readonly property string mono: "JetBrainsMono Nerd Font"
        readonly property string icon: "Symbols Nerd Font"

        readonly property int bar: 13
        readonly property int body: 13
        readonly property int secondary: 12
        readonly property int label: 11
        readonly property int clockLarge: 25
        readonly property int iconSize: 16
        readonly property int osdIconSize: 18

        readonly property int regular: 400
        readonly property int medium: 500
        readonly property int semibold: 600
        readonly property int bold: 700
    }

    // Sizes (px)
    readonly property SizeTokens size: SizeTokens {}
    component SizeTokens: QtObject {
        readonly property int frame: 6
        readonly property int barMain: 40
        readonly property int barCompact: 34
        readonly property int innerRadius: 20
        readonly property int panelRadius: 22
        readonly property int fillet: 20
        readonly property int selectionOutline: 2
        readonly property int controlCenterWidth: 380
        readonly property int launcherWidth: 560
        readonly property int osdWidth: 52
        readonly property int osdHeight: 220
        readonly property int spacing: 8
        readonly property int padding: 12
        readonly property int titleMaxChars: 40
        readonly property int mediaMaxChars: 32
        readonly property int maxToasts: 3
    }

    // Animation durations (ms) and easing
    readonly property AnimTokens anim: AnimTokens {}
    component AnimTokens: QtObject {
        readonly property int panelOpen: 180
        readonly property int panelClose: 140
        readonly property int toast: 200
        readonly property int osdSlide: 120
        readonly property int osdHide: 1200
        readonly property int toastTimeout: 6000
        readonly property int focusPoll: 15000
        readonly property int nightLightPoll: 3000
        readonly property int brightnessCoalesce: 300

        readonly property int easeOpen: Easing.OutCubic
        readonly property int easeClose: Easing.InCubic
    }

    // Workspace icons (Nerd Font glyphs), workspaces 1-10
    readonly property var workspaceIcons: ["\u{F1183}", "\u{F0239}", "\u{F0174}", "\u{F0219}", "\u{F04C7}", "\u{F01EE}", "\u{F066F}", "\u{F04D3}", "\u{F0379}", "\u{F024B}"]
    readonly property string workspaceIconOther: "•"
    readonly property string workspaceIconUrgent: "\u{F0028}"

    // Appended by wave 1b (foundation): surface sizes (px) the host and the
    // panel stubs use. Modules may replace a placeholder size with their own
    // implicit size; append new tokens below rather than editing these.
    // Typed as an inline component (not plain QtObject) so qmllint can check
    // member names such as Theme.surface.popoutWidth.
    readonly property SurfaceTokens surface: SurfaceTokens {}
    component SurfaceTokens: QtObject {
        readonly property int popoutWidth: 320
        readonly property int calendarWidth: 280
        readonly property int powerMenuWidth: 240
        readonly property int toastWidth: 360
        readonly property int placeholderHeight: 240
    }

    // Panel content fades in over this many ms after the shape has grown.
    readonly property int contentFade: 90

    // Appended by wave 1b fix round: Nerd Font glyphs (Symbols Nerd Font,
    // Material Design range; names checked against the installed font).
    readonly property IconTokens icons: IconTokens {}
    component IconTokens: QtObject {
        readonly property string volumeHigh: "\u{F057E}"    // md-volume_high
        readonly property string volumeMedium: "\u{F0580}"  // md-volume_medium
        readonly property string volumeLow: "\u{F057F}"     // md-volume_low
        readonly property string volumeMuted: "\u{F0581}"   // md-volume_off
        readonly property string brightness: "\u{F00DF}"    // md-brightness_6
        readonly property string wired: "\u{F0200}"         // md-ethernet
        readonly property string disconnected: "\u{F0C9B}"  // md-network_off
        // Wi-Fi by strength: 0 bars .. 4 bars.
        readonly property var wifiStrength: ["\u{F092F}", "\u{F091F}", "\u{F0922}", "\u{F0925}", "\u{F0928}"] // md-wifi_strength_outline, _1.._4
        readonly property string wifiOff: "\u{F092D}"       // md-wifi_strength_off
        readonly property string bell: "\u{F009A}"          // md-bell
        readonly property string bellOff: "\u{F009B}"       // md-bell_off
        readonly property string power: "\u{F0425}"         // md-power
        readonly property string lock: "\u{F033E}"          // md-lock
        readonly property string logout: "\u{F0343}"        // md-logout
        readonly property string suspend: "\u{F04B2}"       // md-sleep
        readonly property string reboot: "\u{F0709}"        // md-restart
        readonly property string mic: "\u{F036C}"           // md-microphone
        readonly property string micOff: "\u{F036D}"        // md-microphone_off
        readonly property string bluetooth: "\u{F00AF}"     // md-bluetooth
        readonly property string bluetoothOff: "\u{F00B2}"  // md-bluetooth_off
        readonly property string nightLight: "\u{F0594}"    // md-weather_night
        readonly property string keepAwake: "\u{F0176}"     // md-coffee
        readonly property string dnd: "\u{F009B}"           // md-bell_off
        readonly property string search: "\u{F0349}"        // md-magnify
        readonly property string previous: "\u{F04AE}"      // md-skip_previous
        readonly property string play: "\u{F040A}"          // md-play
        readonly property string pause: "\u{F03E4}"         // md-pause
        readonly property string next: "\u{F04AD}"          // md-skip_next
        readonly property string trayFallback: "\u{F08C6}"  // md-application
        readonly property string chevronLeft: "\u{F0141}"   // md-chevron_left
        readonly property string chevronRight: "\u{F0142}"  // md-chevron_right
    }

    // Appended by wave 1b fix round: sizes (px) for components/.
    readonly property ControlSizeTokens controlSize: ControlSizeTokens {}
    component ControlSizeTokens: QtObject {
        readonly property int tileHeight: 52
        readonly property int sliderHeight: 28
        readonly property int sliderTrack: 4
        readonly property int rowHeight: 50
        readonly property int iconButton: 32
        readonly property int keycap: 16
    }

    // Appended by wave 2: most notifications kept in the history (the
    // oldest is dismissed when a new one would exceed it).
    readonly property int maxHistory: 100

    // Appended by wave 3 (orchestrator): bar item geometry shared by every
    // bar widget, so both bar halves look the same. A clickable bar item is
    // a pill of itemHeight with itemPadX on each side; hover gives a
    // Theme.panel fill (the workspace hover from design.md, used for every
    // clickable bar item). The active workspace pill uses activePadX.
    readonly property BarTokens bar: BarTokens {}
    component BarTokens: QtObject {
        readonly property int itemHeight: 26
        readonly property int itemRadius: 13
        readonly property int itemPadX: 8
        readonly property int activePadX: 12
        // Gap between neighbouring items inside one group (right icons,
        // workspaces); groups are Theme.size.padding apart.
        readonly property int itemGap: 4
        readonly property int trayIconSize: 16
        // Hover time (ms) before a bar tooltip (privacy apps) shows.
        readonly property int tooltipDelay: 500
        // Scroll steps (0..1): volume 5 %, DDC brightness 10 % (as Waybar).
        readonly property real volumeStep: 0.05
        readonly property real brightnessStep: 0.1
    }

    // Appended by wave 3c (components). Cards and controls as in the 8b
    // mockup (refs/pal8b-*.png, mockups/project/Pal8b.dc.html).
    // Corner radius of tiles and list rows (mockup .tg, 12 px).
    readonly property int cardRadius: 12
    // Border width of plain outlines (keycap); selection uses selectionOutline.
    readonly property int hairline: 1
    // Slider track height as drawn in the mockup (6 px). Theme.controlSize
    // .sliderTrack (4) is the older value; both exist until the foundation
    // picks one.
    readonly property int sliderTrackHeight: 6
    // Width of the right-hand value text of a slider (right aligned).
    readonly property int sliderValueWidth: 36
    // Icon or image box at the left of a list row.
    readonly property int rowIconSize: 26
    readonly property int rowIconRadius: 7
    readonly property int keycapRadius: 4
    // md-close (U+F0156) in Symbols Nerd Font: dismiss buttons.
    readonly property string closeIcon: "\u{F0156}"

    // Appended by wave 3b fix round: bar widget details.
    // Bar wheel remainder (ms) dropped when no further wheel event arrives.
    readonly property int wheelStaleMs: 250
    // Privacy dot diameter and gap between the bar item and its tooltip (px).
    readonly property int privacyDotSize: 8
    readonly property int tooltipGap: 8
    // Stacking order of bar tooltips (above the sibling bar items).
    readonly property int tooltipZ: 100

    // Appended by wave 4a (toasts): toast geometry (px). Padding is inside
    // one toast block; blocks of a stack are separated by a hairline.
    readonly property ToastTokens toast: ToastTokens {}
    component ToastTokens: QtObject {
        readonly property int pad: 16
        readonly property int iconSize: 20
        readonly property int iconRadius: 5
        readonly property int dismissSize: 22
        readonly property int buttonHeight: 30
        readonly property int buttonRadius: 10
        // Alert outline of a critical toast: width, and gap to the block edge.
        readonly property int outline: 2
        readonly property int outlineInset: 6
        readonly property int maxBodyLines: 2
        readonly property int maxActions: 3
        // Standalone card over a fullscreen window: outline width.
        readonly property int cardBorder: 1
    }

    // Appended by wave 4a (popouts)
    readonly property PopoutTokens popout: PopoutTokens {}
    component PopoutTokens: QtObject {
        // Glyphs (Symbols Nerd Font, Material Design range).
        readonly property string check: "\u{F012C}"          // md-check
        readonly property string radioOn: "\u{F0126}"       // md-radiobox_marked
        readonly property string radioOff: "\u{F0127}"      // md-radiobox_blank
        readonly property string checkOn: "\u{F0132}"       // md-checkbox_marked
        readonly property string checkOff: "\u{F0131}"      // md-checkbox_blank_outline
        readonly property string speaker: "\u{F04C3}"       // md-speaker
        readonly property string wifi: "\u{F05A9}"          // md-wifi
        readonly property string refresh: "\u{F0450}"       // md-refresh
        // Tray menu row height and separator height (px).
        readonly property int menuRowHeight: 32
        readonly property int separatorHeight: 9
        // Width of the tray menu (px).
        readonly property int menuWidth: 240
        // Wi-Fi password field height (px).
        readonly property int fieldHeight: 36
    }

    // Appended by wave 4a (control center)
    readonly property ControlCenterTokens controlCenter: ControlCenterTokens {}
    component ControlCenterTokens: QtObject {
        // Space between the panel edge and the content (mockup: 16).
        readonly property int padding: 16
        // Space between the sections (toggles, sliders, cards, list).
        readonly property int sectionGap: 14
        // Media card: cover art box, its corner radius, progress bar height.
        readonly property int coverSize: 48
        readonly property int coverRadius: 10
        readonly property int progressHeight: 4
        // Width of the elapsed / length texts beside the progress bar.
        readonly property int timeWidth: 34
        // How often the relative times ("4m") in the notification list refresh (ms).
        readonly property int timeTick: 30000
    }

    // md-music_note: media cover fallback.
    readonly property string coverFallbackIcon: "\u{F0387}"

    // Appended by wave 4a fix round (fullscreen host): the window of toasts
    // or the OSD over a fullscreen window is 1/stripDivisor of the screen
    // width.
    readonly property FullscreenHostTokens fullscreenHost: FullscreenHostTokens {}
    component FullscreenHostTokens: QtObject {
        readonly property int stripDivisor: 4
    }

    // Appended by wave 4a fix (popouts): volume glyph thresholds.
    readonly property real volumeLowAt: 0.33
    readonly property real volumeMidAt: 0.66

    // Appended by wave 4b (power + calendar)
    // Power menu glyphs (Symbols Nerd Font, Material Design range), by action id.
    readonly property var powerIcons: ({
            "lock": "\u{F033E}"      // md-lock
            ,
            "logout": "\u{F0343}"    // md-logout
            ,
            "suspend": "\u{F04B2}"   // md-sleep
            ,
            "reboot": "\u{F0709}"    // md-restart
            ,
            "shutdown": "\u{F0901}"   // md-power_off
        })
    // Calendar placeholder grid: cell and weekday-row heights (px).
    readonly property CalendarTokens calendar: CalendarTokens {}
    component CalendarTokens: QtObject {
        readonly property int cellHeight: 32
        readonly property int weekdayHeight: 18
    }

    // Appended by wave 4b (OSD)
    readonly property OsdTokens osd: OsdTokens {}
    component OsdTokens: QtObject {
        readonly property int padTop: 18
        readonly property int padBottom: 16
        readonly property int gap: 12
        readonly property int trackWidth: 6
        readonly property int trackRadius: 3
        // Percent suffix-free value text; the muted volume shows this instead.
        readonly property string mutedText: "mute"
        readonly property real mutedFillOpacity: 0.4
    }

    // Appended by wave 4b (launcher)
    readonly property LauncherTokens launcher: LauncherTokens {}
    component LauncherTokens: QtObject {
        // Most results shown at once (the surface also stays within maxHeight).
        readonly property int maxResults: 6
        // Result row and search field height (mockup: 44), field radius (14).
        readonly property int rowHeight: 44
        readonly property int fieldHeight: 44
        readonly property int fieldRadius: 14
        // Padding top / sides / bottom (mockup: 14 / 14 / 22) and row gap (6).
        readonly property int paddingTop: 14
        readonly property int paddingSide: 14
        readonly property int paddingBottom: 22
        readonly property int gap: 6
        // Gap between the search glyph and the text, and the field's side padding.
        readonly property int fieldPadding: 14
        readonly property int fieldGap: 10
        // Search text size (mockup: 14).
        readonly property int fieldFontSize: 14
        readonly property string placeholder: "Search apps"
        readonly property string noResults: "No matching apps"
        // Fallback icon name for entries without a usable icon.
        readonly property string fallbackIcon: "application-x-executable"
    }

    // Appended by wave 5 (keyboard)
    readonly property KeyNavTokens keyNav: KeyNavTokens {}
    component KeyNavTokens: QtObject {
        // Slider step for ←/→ and Shift+←/→ (0..1).
        readonly property real sliderStep: 0.05
        readonly property real sliderFineStep: 0.01
        // Space kept above/below the selection when the list scrolls to it (px).
        readonly property int revealMargin: 8
        // Outline around a text button ("Clear all") when selected: margin
        // outside the text (px).
        readonly property int textButtonPad: 4
        // Power menu: what the armed row says, by the way it was armed.
        readonly property string confirmByKey: "Press Enter again to confirm"
        readonly property string confirmByClick: "Click again to confirm"
        // Delay of KeyNav.later(): 0 = the next turn of the event loop (ms).
        readonly property int defer: 0
    }

    // New tokens must be plain properties on Theme. A new inline component
    // (component Foo: QtObject {...}) fails the live shell's hot reload with
    // "Foo is not a type" until qs restarts (seen 2026-12-15).
    // Appended for the notification sound
    readonly property string soundFile: "/usr/share/sounds/ocean/stereo/message-new-email.oga"
    // Minimum gap between two sounds (ms).
    readonly property int soundMinGap: 1000
    // Appended 2026-12-15: the bar's control-center button (Symbols Nerd Font).
    readonly property string iconControlCenter: "\u{F062E}" // md-tune
    // Appended 2026-12-16 (Bluetooth service). How long a failed connect/pair
    // shows its error status (ms).
    readonly property int btErrorShowMs: 4000
    // A connect/pair that shows no result after this long counts as failed (ms).
    readonly property int btOpTimeoutMs: 30000
    // Fake Bluetooth mode (QS_BT_FAKE): how long a simulated action stays busy (ms).
    readonly property int btFakeStepMs: 1200

    // Appended 2026-12-16 (Bluetooth page). Glyphs are Symbols Nerd Font
    // md-* codepoints, each rendered from the installed font and checked.
    readonly property string iconBtHeadset: "\u{F02CB}" // md-headphones
    readonly property string iconBtGamepad: "\u{F0297}" // md-gamepad_variant
    readonly property string iconBtKeyboard: "\u{F030C}" // md-keyboard
    readonly property string iconBtMouse: "\u{F037D}" // md-mouse
    readonly property string iconBtPhone: "\u{F011C}" // md-cellphone
    readonly property string iconBtSpeaker: "\u{F04C3}" // md-speaker
    // Forget a device (trash can) and "open in another window".
    readonly property string iconForget: "\u{F09E7}" // md-delete_outline
    readonly property string iconOpenExternal: "\u{F03CC}" // md-open_in_new
    // Split tile: width of the `›` part at the tile's right end (px), the
    // gap above and below its divider (px), and the divider on an accent tile.
    readonly property int tileSplitWidth: 36
    readonly property int tileSplitInset: 12
    readonly property color tileDividerOnAccent: Qt.rgba(0.094, 0.094, 0.114, 0.28)
    // Outline buttons in device rows: height (px), side padding (px), and the
    // outline on an accent row.
    readonly property int pillHeight: 28
    readonly property int pillPadding: 12
    readonly property color pillOutlineOnAccent: Qt.rgba(0.094, 0.094, 0.114, 0.45)
    // "Searching" pulse: dot size (px), lowest opacity, one way (ms).
    readonly property int btPulseDot: 5
    readonly property real btPulseMinOpacity: 0.25
    readonly property int btPulseMs: 900
    // Busy spinner: size, line width (px), one turn (ms).
    readonly property int spinnerSize: 16
    readonly property int spinnerStroke: 2
    readonly property int spinnerMs: 1000
    // Bluetooth page: the "Bluetooth is off" card height, the settings row
    // height and the gap between its separator and the row (px).
    readonly property int btOffCardHeight: 96
    readonly property int btFooterRowHeight: 36
    readonly property int btFooterGap: 6

    // Appended 2026-12-16 (Bluetooth fix round). After a pairing ends without
    // `paired`, wait this long for `paired` before calling it failed (ms).
    readonly property int btPairRecheckMs: 1500
    // Reserved width of the action buttons at the right of a device row (px).
    readonly property int btRowActionsWidth: 128
    // Spinner arc: where it starts and how far it reaches (degrees).
    readonly property int spinnerStartAngle: -90
    readonly property int spinnerSweepAngle: 90

    // Appended 2026-12-16 (tray-hide). Tray items with these StatusNotifier ids
    // are hidden in the bar (blueman's tray icon; its plugin can't be disabled;
    // nm-applet's, which stays running as NetworkManager's secret agent).
    readonly property var trayHiddenIds: ["blueman", "nm-applet"]

    // Appended 2026-12-16 (power page). A split tile with an `expandIcon`
    // (the Lock tile's power glyph before the `›`): extra width of its split
    // part and the gap between the glyph and the `›` (px).
    readonly property int tileSplitIconExtra: 20
    readonly property int tileSplitIconGap: 2

    // Appended 2026-12-16 (power page, C2 session buttons). An IconButton
    // with text (the Power › button): side padding and the gap between its
    // glyphs and text (px). tileSplitIconExtra / tileSplitIconGap above are
    // unused since the Lock tile went away (C3 -> C2).
    readonly property int iconButtonPadX: 12
    readonly property int iconButtonGap: 6
}
