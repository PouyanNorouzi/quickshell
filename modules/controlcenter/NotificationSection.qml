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

    // Subtitle for ListRow (StyledText): the app name escaped, then the
    // body made safe by Notifs, on one line.
    function subtitleOf(entry): string {
        const app = String(entry.notification.appName).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        const body = Notifs.bodyText(entry).replace(/<br>/g, " ");
        return body !== "" ? app + " · " + body : app;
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

    // "Clear all" and the rows (newest first), for the control center's
    // KeyNav. The first row is where "open at notifications" selects.
    function navItems(): var {
        const list = [clearAll];
        for (let i = 0; i < rows.count; i++)
            list.push(rows.itemAt(i));
        return list;
    }
    function firstRow(): Item {
        return rows.count > 0 ? rows.itemAt(0) : null;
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

            // Keyboard selection (KeyNav): outline around the text.
            property bool selected: false
            function keyActivate(): void {
                Notifs.clear();
            }

            anchors.right: parent.right
            visible: Notifs.history.length > 0
            text: "Clear all"
            color: clearArea.containsMouse ? Theme.text : Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.secondary

            Rectangle {
                anchors.fill: parent
                anchors.margins: -Theme.keyNav.textButtonPad
                radius: Theme.keycapRadius
                color: Theme.transparent
                border.width: clearAll.selected ? Theme.size.selectionOutline : 0
                border.color: Theme.text
            }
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
        id: rows
        model: Notifs.history

        ListRow {
            id: row

            required property var modelData
            readonly property var n: modelData.notification
            // The section (the Repeater's parent), for its helpers.
            readonly property var list: parent
            // Finds the row again after the list is rebuilt (KeyNav).
            readonly property var navKey: modelData

            width: parent.width
            icon: Theme.icons.bell
            image: row.list.imageOf(row.n)
            title: row.n.summary !== "" ? row.n.summary : row.n.appName
            subtitle: row.list.subtitleOf(row.modelData)
            subtitleFormat: Text.StyledText
            trailing: row.list.ago(row.modelData.time)
            dismissable: true
            onActivated: Notifs.invoke(row.modelData, "default")
            onDismissRequested: Notifs.dismiss(row.modelData)
        }
    }
}
