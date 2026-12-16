pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// The control center (design: Control center): toggles, sliders, focus
// card, media card and the notification history, top to bottom. It grows
// from the top-right corner, Theme.size.controlCenterWidth wide; the height
// is the content's, up to maxHeight, and the content scrolls beyond that.
// On open it scrolls to Panels.section ("notifications", or "" for the
// top).
//
// Keyboard (design: Keyboard): KeyNav moves the selection over the tiles,
// the enabled sliders, the media buttons, "Clear all" and each notification
// (Enter runs its default action, Delete dismisses it). The letters W B D N
// K M act on their tile at once, also with Alt held (the hints show then).
// Opened by keyboard, the first tile is selected (the first notification
// for the "notifications" section); opened by mouse, nothing is until the
// first key.
//
// Bluetooth page (design: Control center, Bluetooth page): `page` is ""
// (the control center) or "bluetooth". The page replaces the content in
// place, fading in as on open; the size follows the shown page. The tile's
// `›` part, Shift+B and Panels.section "bluetooth" open it; the ‹ button or
// Backspace go back (the Bluetooth tile is selected again after a keyboard
// use); B still toggles Bluetooth there; Esc closes the panel.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). If the content is
    // bigger, the host clips it: keep implicit size within these and scroll.
    required property int maxWidth
    required property int maxHeight

    readonly property int pad: Theme.controlCenter.padding

    // What is shown: "" (the control center) or "bluetooth".
    property string page: Panels.section === "bluetooth" ? "bluetooth" : ""

    // Scroll so that the section starts at the top of the view (clamped).
    function scrollToSection(animated: bool): void {
        let target = 0;
        if (Panels.section === "notifications")
            target = notifications.mapToItem(column, 0, 0).y;
        target = Math.max(0, Math.min(target, flick.contentHeight - flick.height));
        if (animated) {
            scroll.to = target;
            scroll.restart();
        } else {
            flick.contentY = target;
        }
    }

    // Swap to a page ("" = back to the control center). `keyboard`: the
    // selection moves to the page's first item (back: the Bluetooth tile).
    function showPage(name: string, keyboard: bool): void {
        if (root.page === name)
            return;
        nav.select(null);
        root.page = name;
        if (!keyboard)
            return;
        if (name === "")
            nav.later(() => nav.select(toggles.bluetoothItem));
        else
            nav.later(nav.selectFirst);
    }
    // The page's own reset of Panels.section ("bluetooth" -> "") is not a
    // request to scroll or select anything.
    property bool resettingSection: false

    function goBack(): void {
        const keyboard = Panels.byKeyboard || nav.current !== null;
        // Forget "bluetooth", so a new request for the page is a change.
        root.resettingSection = true;
        Panels.clearSection();
        root.resettingSection = false;
        root.showPage("", keyboard);
    }

    // Select where a keyboard open should start (Panels.section).
    function selectSection(): void {
        if (root.page !== "") {
            nav.selectFirst();
            return;
        }
        if (Panels.section === "notifications") {
            // The newest notification; with none, nothing (selecting a tile
            // would scroll away from the section just opened).
            const row = notifications.firstRow();
            if (row && nav.usable(row))
                nav.select(row);
            return;
        }
        nav.selectFirst();
    }

    // Letter shortcuts: plain or with Alt (the hints show while Alt is
    // held). Returns true when the key was a shortcut (held keys repeat
    // nothing).
    function shortcut(key: int, modifiers: int, autoRepeat: bool): bool {
        // Shift+B opens the Bluetooth page.
        if (key === Qt.Key_B && modifiers === Qt.ShiftModifier) {
            if (!autoRepeat)
                root.showPage("bluetooth", true);
            return true;
        }
        if ((modifiers & (Qt.ControlModifier | Qt.MetaModifier | Qt.ShiftModifier)) !== 0)
            return false;
        if (key < Qt.Key_A || key > Qt.Key_Z)
            return false;
        // On the page the tiles are not shown: B toggles Bluetooth itself,
        // the other letters do nothing.
        if (root.page !== "") {
            if (key === Qt.Key_B && !autoRepeat && Bluetooth.available)
                Bluetooth.toggle();
            return key === Qt.Key_B;
        }
        const tile = toggles.tileFor(String.fromCharCode(key));
        if (!tile)
            return false;
        if (!autoRepeat && tile.visible)
            tile.keyActivate();
        return true;
    }

    function onKey(key: int, modifiers: int, autoRepeat: bool): bool {
        if (key === Qt.Key_Backspace && root.page !== "") {
            if (!autoRepeat)
                root.goBack();
            return true;
        }
        return root.shortcut(key, modifiers, autoRepeat) || nav.handle(key, modifiers, autoRepeat);
    }

    // The host gives the panel's Loader focus; this item takes the keys.
    focus: true
    Keys.onPressed: event => {
        event.accepted = root.onKey(event.key, event.modifiers, event.isAutoRepeat);
    }

    KeyNav {
        id: nav
        flick: root.page === "" ? flick : root.pageFlick
        live: Panels.isOpen("controlcenter", root.screen)
        collect: () => root.page === "" ? [].concat(toggles.navItems, sliders.navItems, mediaPlayer.visible ? mediaPlayer.navItems : [], notifications.navItems()) : (btLoader.item as BluetoothPage)?.navItems() ?? []
        onKeyFed: (key, modifiers) => root.onKey(key, modifiers, false)
    }

    // The page's scrolling part (null while it is not shown).
    readonly property Flickable pageFlick: (btLoader.item as BluetoothPage)?.flick ?? null

    implicitWidth: Theme.size.controlCenterWidth
    implicitHeight: Math.min(root.maxHeight, root.page === "" ? column.implicitHeight + 2 * root.pad : btLoader.implicitHeight)

    // The content fades in again after a page swap, as on open.
    onPageChanged: fade.restart()
    NumberAnimation {
        id: fade
        target: stage
        property: "opacity"
        from: 0
        to: 1
        duration: Theme.contentFade
        easing.type: Theme.anim.easeOpen
    }

    Component.onCompleted: {
        Notifs.markAllRead();
        // After the first layout pass, so the sections have their positions.
        nav.later(() => {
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
            if (root.resettingSection)
                return;
            if (Panels.section === "bluetooth") {
                root.showPage("bluetooth", Panels.byKeyboard);
                return;
            }
            root.showPage("", false);
            root.scrollToSection(true);
            if (Panels.byKeyboard)
                nav.afterShown(root.selectSection);
        }
    }

    // Both pages live in the stage, which fades on a page swap.
    Item {
        id: stage
        anchors.fill: parent

        Flickable {
            id: flick
            anchors.fill: parent
            visible: root.page === ""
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
                    onBluetoothExpanded: root.showPage("bluetooth", Panels.byKeyboard || nav.current !== null)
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

        // The Bluetooth page exists only while it is shown, so it searches
        // for devices only then.
        Loader {
            id: btLoader
            anchors.fill: parent
            active: root.page === "bluetooth"
            sourceComponent: BluetoothPage {
                onBackRequested: root.goBack()
            }
        }
    }
}
