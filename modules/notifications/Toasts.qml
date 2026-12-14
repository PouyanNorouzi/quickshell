pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.config
import qs.services

// Notification toasts: Notifs.toasts (oldest first, max Theme.size.maxToasts),
// newest at the bottom next to the frame. The host shows this surface (a slide
// from the right edge) while `wantShown`; it is the frame-coloured surface
// itself, each toast a block on it, blocks separated by a hairline (the
// mockup shows a single toast as the surface, not as a card inside it). Over a
// fullscreen window the host draws the same content on a standalone card.
//
// Only renders: Notifs owns the timeouts and DND; this reports hover with
// Notifs.setToastHovered and calls Notifs.invoke / Notifs.dismiss.
//
// A toast that leaves slides out to the right and its height collapses, so
// the stack's height animates here (the host does not animate size changes
// for this surface). When the last toast leaves, the host closes the whole
// surface instead; the leaving block then stays as it is until the surface
// has gone.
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

    // As wide as the control center while it is open on this screen: the
    // stack is drawn over its lower end, and a narrower stack would leave
    // slivers of its rows showing at the stack's left edge.
    implicitWidth: Panels.isOpen("controlcenter", screen) ? Theme.size.controlCenterWidth : Theme.surface.toastWidth
    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theme.anim.panelOpen
            easing.type: Theme.anim.easeOpen
        }
    }
    implicitHeight: stack.height

    // One row per block on screen: { uid, leaving, animateIn }. The entries
    // themselves live in `entryOf` (a ListModel cannot hold them), by uid.
    property var entryOf: ({})
    property int nextUid: 1
    // Rows that are not leaving.
    property int liveCount: 0

    ListModel {
        id: rows
    }

    function rowIndex(uid: int): int {
        for (let i = 0; i < rows.count; i++) {
            if (rows.get(i).uid === uid)
                return i;
        }
        return -1;
    }

    function removeRow(uid: int): void {
        const i = rowIndex(uid);
        if (i >= 0)
            rows.remove(i);
        delete entryOf[uid];
    }

    function clearLeaving(): void {
        for (let i = rows.count - 1; i >= 0; i--) {
            if (rows.get(i).leaving)
                removeRow(rows.get(i).uid);
        }
    }

    // Make the rows match Notifs.toasts: new entries are appended (they are
    // the newest), entries that left are marked leaving.
    function sync(): void {
        const live = Notifs.toasts;
        const wasShown = liveCount > 0;
        // Before anything is marked leaving, so a block knows at once
        // whether it is the last one (then it freezes instead of collapsing).
        liveCount = live.length;
        // The surface was closed (or closing): drop what was still leaving.
        if (!wasShown && live.length > 0)
            clearLeaving();
        const keyOf = {};
        for (let i = 0; i < rows.count; i++) {
            const r = rows.get(i);
            if (!r.leaving)
                keyOf[entryOf[r.uid].notifId] = r.uid;
        }
        const wanted = {};
        for (const e of live)
            wanted[e.notifId] = true;
        for (let i = 0; i < rows.count; i++) {
            const r = rows.get(i);
            if (!r.leaving && !wanted[entryOf[r.uid].notifId])
                rows.setProperty(i, "leaving", true);
        }
        for (const e of live) {
            if (keyOf[e.notifId] === undefined) {
                const uid = nextUid++;
                entryOf[uid] = e;
                rows.append({
                    uid: uid,
                    leaving: false,
                    animateIn: wasShown
                });
            }
        }
        if (live.length === 0 && rows.count > 0)
            purge.restart();
        else
            purge.stop();
    }

    // Nothing is live any more and the surface has closed: forget the rows.
    Timer {
        id: purge
        interval: Theme.anim.toast * 2
        onTriggered: {
            if (root.liveCount === 0)
                root.clearLeaving();
        }
    }

    Connections {
        target: Notifs
        function onToastsChanged() {
            root.sync();
        }
    }
    Component.onCompleted: sync()

    Column {
        id: stack
        anchors.bottom: parent.bottom
        width: parent.width

        Repeater {
            model: rows

            delegate: Item {
                id: del

                required property int index
                required property int uid
                required property bool leaving
                required property bool animateIn

                readonly property var entry: root.entryOf[uid] ?? null
                readonly property var note: entry ? entry.notification : null
                // Leaving while others stay: slide out and collapse. When it
                // was the last one, the host closes the surface instead.
                readonly property bool collapsing: leaving && root.liveCount > 0
                readonly property bool critical: !!note && note.urgency === NotificationUrgency.Critical

                // 0 = in place, 1 = slid out to the right; reveal is the
                // share of the block's height taken.
                property real slide: animateIn ? 1 : 0
                property real reveal: animateIn ? 0 : 1

                width: stack.width
                height: Math.round(block.implicitHeight * reveal)
                clip: true

                Behavior on slide {
                    NumberAnimation {
                        duration: Theme.anim.toast
                        easing.type: del.collapsing ? Theme.anim.easeClose : Theme.anim.easeOpen
                    }
                }
                Behavior on reveal {
                    NumberAnimation {
                        duration: Theme.anim.toast
                        easing.type: del.collapsing ? Theme.anim.easeClose : Theme.anim.easeOpen
                    }
                }

                Component.onCompleted: {
                    if (animateIn) {
                        slide = 0;
                        reveal = 1;
                    }
                }
                onCollapsingChanged: {
                    if (collapsing) {
                        slide = 1;
                        reveal = 0;
                    }
                }
                onRevealChanged: {
                    if (collapsing && reveal === 0)
                        root.removeRow(uid);
                }
                // A block that goes away while hovered must not leave the
                // entry paused.
                Component.onDestruction: {
                    if (hover.hovered && entry)
                        Notifs.setToastHovered(entry, false);
                }

                // Hairline above every block but the first.
                Rectangle {
                    visible: del.index > 0
                    x: Theme.toast.pad
                    width: parent.width - 2 * Theme.toast.pad
                    height: Theme.hairline
                    color: Theme.separator
                }

                Item {
                    id: block
                    x: Math.round(del.slide * del.width)
                    width: del.width
                    implicitHeight: content.implicitHeight + 2 * Theme.toast.pad

                    // Critical: alert outline inside the block.
                    Rectangle {
                        visible: del.critical
                        anchors.fill: parent
                        anchors.margins: Theme.toast.outlineInset
                        radius: Theme.cardRadius
                        color: Theme.transparent
                        border.width: Theme.toast.outline
                        border.color: Theme.alert
                    }

                    HoverHandler {
                        id: hover
                        onHoveredChanged: {
                            if (del.entry && !del.leaving)
                                Notifs.setToastHovered(del.entry, hovered);
                        }
                    }

                    // Click on the toast: the sender's default action.
                    MouseArea {
                        anchors.fill: parent
                        onClicked: Notifs.invoke(del.entry, "default")
                    }

                    ColumnLayout {
                        id: content
                        x: Theme.toast.pad
                        y: Theme.toast.pad
                        width: block.width - 2 * Theme.toast.pad
                        spacing: Theme.size.spacing

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.size.spacing

                            ToastIcon {
                                note: del.note
                            }
                            Text {
                                Layout.fillWidth: true
                                text: del.note ? del.note.appName : ""
                                elide: Text.ElideRight
                                color: Theme.text
                                font.family: Theme.font.ui
                                font.weight: Theme.font.semibold
                                font.pixelSize: Theme.font.body
                            }
                            Text {
                                text: del.entry ? Qt.formatTime(del.entry.time, "HH:mm") : ""
                                color: Theme.muted
                                font.family: Theme.font.mono
                                font.weight: Theme.font.semibold
                                font.pixelSize: Theme.font.secondary
                            }
                            Rectangle {
                                Layout.preferredWidth: Theme.toast.dismissSize
                                Layout.preferredHeight: Theme.toast.dismissSize
                                radius: width / 2
                                color: dismissArea.containsMouse ? Theme.hover : Theme.transparent
                                Accessible.role: Accessible.Button
                                Accessible.name: "Dismiss"

                                Text {
                                    anchors.centerIn: parent
                                    text: Theme.closeIcon
                                    color: dismissArea.containsMouse ? Theme.text : Theme.muted
                                    font.family: Theme.font.icon
                                    font.pixelSize: Theme.font.secondary
                                }
                                MouseArea {
                                    id: dismissArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: Notifs.dismiss(del.entry)
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: del.note ? del.note.summary : ""
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            maximumLineCount: Theme.toast.maxBodyLines
                            elide: Text.ElideRight
                            color: Theme.text
                            font.family: Theme.font.ui
                            font.weight: Theme.font.semibold
                            font.pixelSize: Theme.font.body
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: del.entry ? Notifs.bodyText(del.entry) : ""
                            textFormat: Text.StyledText
                            wrapMode: Text.Wrap
                            maximumLineCount: Theme.toast.maxBodyLines
                            elide: Text.ElideRight
                            color: Theme.text
                            font.family: Theme.font.ui
                            font.pixelSize: Theme.font.secondary
                        }

                        // The `value` hint (0..100).
                        Rectangle {
                            id: progress
                            readonly property var hint: del.note && del.note.hints ? del.note.hints.value : undefined
                            readonly property bool has: hint !== undefined && hint !== null && !isNaN(Number(hint))
                            readonly property real fraction: has ? Math.max(0, Math.min(1, Number(hint) / 100)) : 0

                            Layout.fillWidth: true
                            Layout.preferredHeight: Theme.sliderTrackHeight
                            visible: has
                            radius: height / 2
                            color: Theme.track

                            Rectangle {
                                width: Math.round(parent.width * progress.fraction)
                                height: parent.height
                                radius: parent.radius
                                color: Theme.accent
                            }
                        }

                        RowLayout {
                            id: actionRow

                            // Up to maxActions, without the "default" action
                            // (that is the click on the toast).
                            readonly property var actions: {
                                const r = [];
                                if (del.note) {
                                    for (const a of del.note.actions) {
                                        if (a.identifier !== "default" && a.text !== "")
                                            r.push({
                                                identifier: a.identifier,
                                                text: a.text
                                            });
                                    }
                                }
                                return r.slice(0, Theme.toast.maxActions);
                            }

                            Layout.fillWidth: true
                            visible: actions.length > 0
                            spacing: Theme.size.spacing
                            uniformCellSizes: true

                            Repeater {
                                model: actionRow.actions

                                delegate: Rectangle {
                                    id: button

                                    required property var modelData

                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Theme.toast.buttonHeight
                                    radius: Theme.toast.buttonRadius
                                    color: Theme.panel
                                    Accessible.role: Accessible.Button
                                    Accessible.name: button.modelData.text

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: parent.radius
                                        color: Theme.hover
                                        visible: buttonArea.containsMouse
                                    }
                                    Text {
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.size.spacing / 2
                                        anchors.rightMargin: Theme.size.spacing / 2
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        text: button.modelData.text
                                        elide: Text.ElideRight
                                        color: Theme.text
                                        font.family: Theme.font.ui
                                        font.weight: Theme.font.medium
                                        font.pixelSize: Theme.font.body
                                    }
                                    MouseArea {
                                        id: buttonArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: Notifs.invoke(del.entry, button.modelData.identifier)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // The app icon: the notification's image, else its icon, else the app's
    // icon by name, else a bell glyph.
    component ToastIcon: ClippingRectangle {
        id: icon

        property var note: null

        readonly property string source: {
            if (!note)
                return "";
            if (note.image)
                return note.image;
            const name = note.appIcon;
            if (name) {
                if (name.startsWith("/") || name.startsWith("file:") || name.startsWith("image:"))
                    return name;
                const p = Quickshell.iconPath(name, true);
                if (p)
                    return p;
            }
            return note.appName ? Quickshell.iconPath(note.appName.toLowerCase(), true) : "";
        }

        Layout.preferredWidth: Theme.toast.iconSize
        Layout.preferredHeight: Theme.toast.iconSize
        radius: Theme.toast.iconRadius
        color: Theme.panel

        Text {
            anchors.centerIn: parent
            visible: img.status !== Image.Ready
            text: Theme.icons.bell
            color: Theme.muted
            font.family: Theme.font.icon
            font.pixelSize: Theme.font.secondary
        }
        Image {
            id: img
            anchors.fill: parent
            source: icon.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            mipmap: true
        }
    }
}
