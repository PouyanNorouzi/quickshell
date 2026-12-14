import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

// Vertical OSD pill: value at the top, fill bar, icon at the bottom.
// Renders OsdState only; the service owns visibility and the hide timer.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    required property int maxWidth
    required property int maxHeight

    readonly property bool wantShown: OsdState.shown

    // Attached to the left edge the first Theme.size.frame px are the frame
    // strip; over a fullscreen window the card stands alone.
    readonly property bool standalone: Screens.focused === screen && Screens.hasFullscreen(screen)
    readonly property real inset: standalone ? 0 : Theme.size.frame

    readonly property bool isMic: OsdState.kind === "mic"
    readonly property bool isVolume: OsdState.kind === "volume"
    readonly property real level: Math.max(0, Math.min(1, OsdState.value))
    readonly property bool dim: isVolume && OsdState.muted
    readonly property string glyph: {
        if (isMic)
            return OsdState.muted ? Theme.icons.micOff : Theme.icons.mic;
        if (!isVolume)
            return Theme.icons.brightness;
        if (OsdState.muted)
            return Theme.icons.volumeMuted;
        if (level < Theme.volumeLowAt)
            return Theme.icons.volumeLow;
        if (level < Theme.volumeMidAt)
            return Theme.icons.volumeMedium;
        return Theme.icons.volumeHigh;
    }

    implicitWidth: Theme.size.osdWidth
    implicitHeight: Theme.size.osdHeight

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: root.inset
        anchors.topMargin: Theme.osd.padTop
        anchors.bottomMargin: Theme.osd.padBottom
        spacing: Theme.osd.gap
        visible: !root.isMic

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.dim ? Theme.osd.mutedText : Math.round(root.level * 100)
            color: root.dim ? Theme.muted : Theme.text
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.label
        }
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillHeight: true
            Layout.preferredWidth: Theme.osd.trackWidth
            radius: Theme.osd.trackRadius
            color: Theme.track
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: parent.height * root.level
                radius: Theme.osd.trackRadius
                color: Theme.accent
                opacity: root.dim ? Theme.osd.mutedFillOpacity : 1
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.glyph
            color: root.dim ? Theme.muted : Theme.text
            font.family: Theme.font.icon
            font.pixelSize: Theme.font.osdIconSize
        }
    }

    // Mic: only the icon, alert while muted.
    Text {
        visible: root.isMic
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.inset / 2
        text: root.glyph
        color: OsdState.muted ? Theme.alert : Theme.text
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.osdIconSize
    }

    // Dev only (QS_DEBUG=1): `svc-osd put <kind> <value> <muted>`.
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1" && Screens.focused === root.screen
        target: "svc-osd"
        function put(kind: string, value: real, muted: bool): void {
            OsdState.show(kind, value, muted, "DP-1");
        }
    }
}
