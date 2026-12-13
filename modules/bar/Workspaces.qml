import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). Workspace icons for this monitor from
// Hypr.workspacesOn(monitor): active = accent pill with the icon in
// textOnAccent, others muted with a panel hover fill, urgent icon in alert.
// Click switches (Hypr.activate); scroll does nothing.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen
    // Real monitor name (the screen's role), e.g. "DP-1".
    required property string monitor

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row
        spacing: Theme.size.spacing

        Repeater {
            // Placeholder: the first five icons until Hypr is filled in.
            model: Theme.workspaceIcons.slice(0, 5)

            Text {
                required property string modelData
                text: modelData
                color: Theme.muted
                font.family: Theme.font.icon
                font.pixelSize: Theme.font.iconSize
            }
        }
    }
}
