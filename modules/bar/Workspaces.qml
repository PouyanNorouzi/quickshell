import QtQuick
import Quickshell
import qs.config
import qs.services

// Workspace icons for this monitor from Hypr.workspacesOn(monitor): active =
// accent pill with the icon in textOnAccent, others muted with a panel hover
// fill, urgent icon in alert. Click switches; scroll does nothing.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen
    // Real monitor name (the screen's role), e.g. "DP-1".
    required property string monitor

    implicitWidth: row.implicitWidth
    implicitHeight: Theme.bar.itemHeight

    Row {
        id: row
        spacing: Theme.bar.itemGap

        Repeater {
            model: Hypr.workspacesOn(root.monitor)

            Rectangle {
                id: pill
                required property var modelData

                width: glyph.implicitWidth + 2 * (modelData.active ? Theme.bar.activePadX : Theme.bar.itemPadX)
                height: Theme.bar.itemHeight
                radius: Theme.bar.itemRadius
                color: modelData.active ? Theme.accent : (area.containsMouse ? Theme.panel : Theme.transparent)

                Text {
                    id: glyph
                    anchors.centerIn: parent
                    text: pill.modelData.icon
                    font.family: Theme.font.icon
                    font.pixelSize: Theme.font.iconSize
                    color: pill.modelData.active ? Theme.textOnAccent : (pill.modelData.urgent ? Theme.alert : Theme.muted)
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Hypr.activate(pill.modelData.id)
                }
            }
        }
    }
}
