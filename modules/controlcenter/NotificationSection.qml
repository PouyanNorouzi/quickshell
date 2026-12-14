import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// The notification history: a label, "Clear all" and one ListRow per entry,
// newest first. Reads and acts through Notifs only.
Column {
    id: section

    // For the relative times; refreshed by the timer below.
    property date now: new Date()

    // "now", "4m", "3h", "2d".
    function ago(time: date): string {
        const minutes = Math.floor((section.now.getTime() - time.getTime()) / 60000);
        if (minutes < 1)
            return "now";
        if (minutes < 60)
            return minutes + "m";
        if (minutes < 1440)
            return Math.floor(minutes / 60) + "h";
        return Math.floor(minutes / 1440) + "d";
    }

    // Text for ListRow, whose Text sniffs for rich text (a known HTML tag
    // after the first "<", or "&lt;" before it). A zero-width space after
    // each "<" and "&" defeats that; newlines would make the elided line
    // grow. Replaced by Notifs' markup-safe helper once that exists.
    function plain(text: string): string {
        return text.replace(/\s*\n\s*/g, " ").replace(/&/g, "&\u200B").replace(/</g, "<\u200B");
    }

    // Image of the notification, else its app icon, else "" (the row then
    // shows the bell glyph).
    function imageOf(n): string {
        if (n.image !== "")
            return n.image;
        const icon = n.appIcon;
        if (icon === "")
            return "";
        if (icon.startsWith("/") || icon.startsWith("file:"))
            return icon;
        return Quickshell.iconPath(icon, true);
    }

    spacing: Theme.size.spacing

    Timer {
        interval: Theme.controlCenter.timeTick
        repeat: true
        running: true
        onTriggered: section.now = new Date()
    }

    Item {
        width: parent.width
        implicitHeight: label.implicitHeight

        Text {
            id: label
            anchors.left: parent.left
            text: "Notifications"
            color: Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.label
            font.weight: Theme.font.semibold
            font.capitalization: Font.AllUppercase
        }
        Text {
            id: clearAll
            anchors.right: parent.right
            visible: Notifs.history.length > 0
            text: "Clear all"
            color: clearArea.containsMouse ? Theme.text : Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.secondary

            MouseArea {
                id: clearArea
                anchors.fill: parent
                anchors.margins: -Theme.size.spacing / 2
                hoverEnabled: true
                onClicked: Notifs.clear()
            }
        }
    }

    Text {
        visible: Notifs.history.length === 0
        width: parent.width
        topPadding: Theme.size.padding
        bottomPadding: Theme.size.padding
        horizontalAlignment: Text.AlignHCenter
        text: "No notifications"
        color: Theme.muted
        font.family: Theme.font.ui
        font.pixelSize: Theme.font.secondary
    }

    Repeater {
        model: Notifs.history

        ListRow {
            id: row

            required property var modelData
            readonly property var n: modelData.notification
            // The section (the Repeater's parent), for its helpers.
            readonly property var list: parent

            width: parent.width
            icon: Theme.icons.bell
            image: row.list.imageOf(row.n)
            title: row.list.plain(row.n.summary !== "" ? row.n.summary : row.n.appName)
            subtitle: row.list.plain([row.n.appName, row.n.body].filter(t => t !== "").join(" · "))
            trailing: row.list.ago(row.modelData.time)
            dismissable: true
            onActivated: Notifs.invoke(row.modelData, "default")
            onDismissRequested: Notifs.dismiss(row.modelData)
        }
    }
}
