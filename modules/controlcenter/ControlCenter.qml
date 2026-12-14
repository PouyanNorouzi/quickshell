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
//
// Keyboard (design: Keyboard): KeyNav moves the selection over the tiles,
// the enabled sliders, the media buttons, "Clear all" and each notification
// (Enter runs its default action, Delete dismisses it). The letters W B D N
// K M act on their tile at once, also with Alt held (the hints show then).
// Opened by keyboard, the first tile is selected (the first notification
// for the "notifications" section); opened by mouse, nothing is until the
// first key.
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

    // Select where a keyboard open should start (Panels.section).
    function selectSection(): void {
        if (Panels.section === "notifications") {
            // The newest notification; with none, nothing (selecting a tile
            // would scroll away from the section just opened).
            const row = notifications.firstRow();
            if (row && nav.usable(row))
                nav.select(row);
            return;
        } else if (Panels.section === "brightness") {
            // The first enabled brightness slider; none: nothing (the view
            // stays at the brightness section).
            nav.select(sliders.brightnessSliders.find(s => nav.usable(s)) ?? null);
            return;
        }
        nav.selectFirst();
    }

    // Letter shortcuts: plain or with Alt (the hints show while Alt is
    // held). Returns true when the key was a shortcut (held keys repeat
    // nothing).
    function shortcut(key: int, modifiers: int, autoRepeat: bool): bool {
        if ((modifiers & (Qt.ControlModifier | Qt.MetaModifier | Qt.ShiftModifier)) !== 0)
            return false;
        if (key < Qt.Key_A || key > Qt.Key_Z)
            return false;
        const tile = toggles.tileFor(String.fromCharCode(key));
        if (!tile)
            return false;
        if (!autoRepeat && tile.visible)
            tile.keyActivate();
        return true;
    }

    function onKey(key: int, modifiers: int, autoRepeat: bool): bool {
        return root.shortcut(key, modifiers, autoRepeat) || nav.handle(key, modifiers, autoRepeat);
    }

    // The host gives the panel's Loader focus; this item takes the keys.
    focus: true
    Keys.onPressed: event => {
        event.accepted = root.onKey(event.key, event.modifiers, event.isAutoRepeat);
    }

    KeyNav {
        id: nav
        flick: flick
        live: Panels.isOpen("controlcenter", root.screen)
        collect: () => [].concat(toggles.navItems, sliders.navItems, mediaPlayer.visible ? mediaPlayer.navItems : [], notifications.navItems())
        onKeyFed: (key, modifiers) => root.onKey(key, modifiers, false)
    }

    implicitWidth: Theme.size.controlCenterWidth
    implicitHeight: Math.min(root.maxHeight, column.implicitHeight + 2 * root.pad)

    Component.onCompleted: {
        Notifs.markAllRead();
        // After the first layout pass, so the sections have their positions.
        Qt.callLater(() => {
            root.scrollToSection(false);
            if (Panels.byKeyboard)
                nav.afterShown(root.selectSection);
        });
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
            if (Panels.byKeyboard)
                nav.afterShown(root.selectSection);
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
                id: toggles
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
                id: mediaPlayer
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
