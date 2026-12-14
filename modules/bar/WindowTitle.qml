import QtQuick
import Quickshell
import qs.config
import qs.services

// Title of the window focused on this bar's own monitor (like Waybar's
// separate-outputs), in muted, cut at about Theme.size.titleMaxChars
// characters, with the app icon when one is available. Hidden on an empty
// workspace. Limit its width with maxWidth.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen
    // Real monitor name (the screen's role), e.g. "DP-1".
    required property string monitor
    // Most width the widget may take (the bar limits it so it never reaches
    // the centre group).
    property real maxWidth: 10000

    readonly property string title: Hypr.activeTitleOn(monitor)
    readonly property string icon: Hypr.activeIconOn(monitor)
    readonly property string shown: title.length > Theme.size.titleMaxChars ? title.slice(0, Theme.size.titleMaxChars - 1) + "…" : title

    visible: title !== ""
    implicitHeight: Theme.bar.itemHeight
    implicitWidth: Math.min(maxWidth, row.implicitWidth)
    clip: true

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.size.spacing

        Image {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            source: root.icon
            width: visible ? Theme.font.iconSize : 0
            height: Theme.font.iconSize
            sourceSize.width: Theme.font.iconSize
            sourceSize.height: Theme.font.iconSize
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.shown
            color: Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.bar
            elide: Text.ElideRight
            width: Math.min(implicitWidth, Math.max(0, root.maxWidth - (root.icon !== "" ? Theme.font.iconSize + Theme.size.spacing : 0)))
        }
    }
}
