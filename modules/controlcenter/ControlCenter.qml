import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// The control center (design: Control center): toggles, sliders, focus
// card, media card and the notification history, top to bottom. It grows
// from the top-right corner, Theme.size.controlCenterWidth wide; the height
// is the content's, up to maxHeight, and the content scrolls beyond that.
// On open it scrolls to Panels.section ("notifications", "brightness", or
// "" for the top).
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). If the content is
    // bigger, the host clips it: keep implicit size within these and scroll.
    required property int maxWidth
    required property int maxHeight

    readonly property int pad: Theme.controlCenter.padding

    // Scroll so that the section starts at the top of the view (clamped).
    function scrollToSection(animated: bool): void {
        let target = 0;
        if (Panels.section === "notifications")
            target = notifications.mapToItem(column, 0, 0).y;
        else if (Panels.section === "brightness")
            target = sliders.brightnessFirst.mapToItem(column, 0, 0).y;
        target = Math.max(0, Math.min(target, flick.contentHeight - flick.height));
        if (animated) {
            scroll.to = target;
            scroll.restart();
        } else {
            flick.contentY = target;
        }
    }

    implicitWidth: Theme.size.controlCenterWidth
    implicitHeight: Math.min(root.maxHeight, column.implicitHeight + 2 * root.pad)

    Component.onCompleted: {
        Notifs.markAllRead();
        // After the first layout pass, so the sections have their positions.
        Qt.callLater(() => root.scrollToSection(false));
    }

    // Notifications arriving while the panel is open are seen at once.
    Connections {
        target: Notifs
        function onReceived() {
            Notifs.markAllRead();
        }
    }

    // Super+N while the control center is open scrolls it to the list.
    Connections {
        target: Panels
        function onSectionChanged() {
            root.scrollToSection(true);
        }
    }

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: column.implicitHeight + 2 * root.pad
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        NumberAnimation {
            id: scroll
            target: flick
            property: "contentY"
            duration: Theme.anim.panelOpen
            easing.type: Theme.anim.easeOpen
        }

        Column {
            id: column
            x: root.pad
            y: root.pad
            width: root.width - 2 * root.pad
            spacing: Theme.controlCenter.sectionGap

            Toggles {
                width: column.width
            }
            Sliders {
                id: sliders
                width: column.width
            }
            FocusCard {
                width: column.width
            }
            MediaPlayer {
                width: column.width
                visible: Media.available
            }
            NotificationSection {
                id: notifications
                width: column.width
            }
        }
    }
}
