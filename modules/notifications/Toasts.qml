import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 4a). Notification toasts on the right edge, lower half:
// Notifs.toasts, max Theme.size.maxToasts, newest at the bottom. The host
// shows this surface (sliding from the right edge) while `wantShown` is
// true, on the focused screen only. Only renders: Notifs owns the toast
// timeouts; report hover with Notifs.setToastHovered(entry, bool).
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). If the content is
    // bigger, the host clips it: keep implicit size within these and scroll.
    required property int maxWidth
    required property int maxHeight

    // The host shows the surface while this is true.
    readonly property bool wantShown: Notifs.toasts.length > 0

    implicitWidth: Theme.surface.toastWidth
    implicitHeight: Theme.surface.placeholderHeight

    Column {
        anchors.fill: parent
        anchors.margins: Theme.size.padding
        spacing: Theme.size.spacing

        Text {
            text: "Toasts"
            color: Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.label
            font.weight: Theme.font.semibold
            font.capitalization: Font.AllUppercase
        }
        Text {
            text: "Placeholder"
            color: Theme.text
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.body
        }
    }
}
