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
}
