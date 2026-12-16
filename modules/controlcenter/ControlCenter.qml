pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// The control center (design: Control center): the session buttons (Lock,
// Power ›), toggles, sliders, focus card, media card and the notification
// history, top to bottom. It grows
// from the top-right corner, Theme.size.controlCenterWidth wide; the height
// is the content's, up to maxHeight, and the content scrolls beyond that.
// On open it scrolls to Panels.section ("notifications", or "" for the
// top).
//
// Keyboard (design: Keyboard): KeyNav moves the selection over the session
// buttons, the tiles, the enabled sliders, the media buttons, "Clear all" and each notification
// (Enter runs its default action, Delete dismisses it). The letters W B D N
// K M act on their tile and L on the Lock button at once, also with Alt held
// (the hints show then). Opened by keyboard, the first tile is selected (the first notification
// for the "notifications" section); opened by mouse, nothing is until the
// first key.
//
// Pages (design: Control center, Bluetooth page; Network page; Power page):
// `page` is "" (the control center), "bluetooth", "network" or "power". A
// page replaces the content in place, fading in as on open; the size follows
// the shown page. The Bluetooth and network tiles' `›` parts (the network
// tile's main part too without Wi-Fi), the Power › button, Shift+B /
// Shift+W / Shift+L and Panels.section "bluetooth" / "network" / "power"
// open them; the ‹ button or Backspace go back (the page's tile or button is
// selected again after a keyboard use); Esc closes the panel (on the power
// page it first disarms an armed row; on the Network page it first closes
// the password field). On the Bluetooth page B still toggles Bluetooth, on
// the Network page W toggles Wi-Fi; other letters do nothing on a page.
// Panels.section follows the shown page (also when opened from inside), so
// the `power` IPC toggle and the network icon know which page is shown.
// While the Network page's password field is open, `needsKeyboard` asks
// the host for the keyboard and every key goes to the field.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). If the content is
    // bigger, the host clips it: keep implicit size within these and scroll.
    required property int maxWidth
    required property int maxHeight

    readonly property int pad: Theme.controlCenter.padding

    // What is shown: "" (the control center), "bluetooth", "network" or
    // "power". Set from Panels.section on creation, then only by showPage().
    property string page: ""

    // The page a Panels.section asks for ("" for none).
    function pageFor(section: string): string {
        return section === "bluetooth" || section === "network" || section === "power" ? section : "";
    }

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
    // selection moves to the page's start (back: the page's tile or button).
    function showPage(name: string, keyboard: bool): void {
        if (root.page === name)
            return;
        const from = root.page;
        nav.select(null);
        root.page = name;
        // The keys come here again (a page's text field may have had them).
        root.forceActiveFocus();
        // Panels.section names the shown page, also when it was opened from
        // inside (tile, Shift+letter).
        if (name !== "" && Panels.section !== name) {
            root.resettingSection = true;
            Panels.setSection(name);
            root.resettingSection = false;
        }
        if (!keyboard)
            return;
        if (name === "")
            nav.later(() => nav.select(from === "power" ? sessionButtons.powerItem : from === "network" ? toggles.networkItem : toggles.bluetoothItem));
        else
            nav.later(root.selectPageStart);
    }
    // The control center's own changes of Panels.section (going back, a page
    // opened from inside) are not requests to scroll or select anything.
    property bool resettingSection: false

    function goBack(): void {
        const keyboard = Panels.byKeyboard || nav.current !== null;
        // Forget the page, so a new request for it is a change.
        root.resettingSection = true;
        Panels.clearSection();
        root.resettingSection = false;
        root.showPage("", keyboard);
    }

    // The power page starts on its first row (Lock), other pages on their
    // first item.
    function selectPageStart(): void {
        const first = (pageLoader.item as PowerPage)?.firstRow ?? null;
        if (first && nav.usable(first))
            nav.select(first);
        else
            nav.selectFirst();
    }

    // Select where a keyboard open should start (Panels.section).
    function selectSection(): void {
        if (root.page !== "") {
            root.selectPageStart();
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
        root.selectFirstTile();
    }

    // The first usable tile (the session buttons above come first in the
    // KeyNav order, but a keyboard open starts on the tiles).
    function selectFirstTile(): void {
        const tile = Array.from(toggles.navItems).find(t => nav.usable(t)) ?? null;
        if (tile)
            nav.select(tile);
        else
            nav.selectFirst();
    }

    // Letter shortcuts: plain or with Alt (the hints show while Alt is
    // held). Returns true when the key was a shortcut (held keys repeat
    // nothing).
    function shortcut(key: int, modifiers: int, autoRepeat: bool): bool {
        // Shift+B opens the Bluetooth page, Shift+W the Network page,
        // Shift+L the power page (from the control center itself; on a page
        // they do nothing).
        const pageKeys = {
            [Qt.Key_B]: "bluetooth",
            [Qt.Key_W]: "network",
            [Qt.Key_L]: "power"
        };
        if (pageKeys[key] !== undefined && modifiers === Qt.ShiftModifier) {
            if (!autoRepeat && root.page === "")
                root.showPage(pageKeys[key], true);
            return true;
        }
        if ((modifiers & (Qt.ControlModifier | Qt.MetaModifier | Qt.ShiftModifier)) !== 0)
            return false;
        if (key < Qt.Key_A || key > Qt.Key_Z)
            return false;
        // On a page the tiles are not shown: on the Bluetooth page B toggles
        // Bluetooth itself, on the Network page W toggles Wi-Fi (with a Wi-Fi
        // device); other letters do nothing.
        if (root.page !== "") {
            const btKey = root.page === "bluetooth" && key === Qt.Key_B;
            if (btKey && !autoRepeat && Bluetooth.available)
                Bluetooth.toggle();
            const wifiKey = root.page === "network" && key === Qt.Key_W;
            if (wifiKey && !autoRepeat && Network.hasWifi && !Network.wifiHardwareOff)
                Network.toggleWifi();
            return btKey || wifiKey;
        }
        // Without a Wi-Fi device W opens the Network page, as a keyboard
        // action (the page's start is selected, like Shift+W).
        if (key === Qt.Key_W && !Network.hasWifi) {
            if (!autoRepeat)
                root.showPage("network", true);
            return true;
        }
        // L runs the Lock button.
        if (key === Qt.Key_L) {
            if (!autoRepeat)
                sessionButtons.lock();
            return true;
        }
        const tile = toggles.tileFor(String.fromCharCode(key));
        if (!tile)
            return false;
        if (!autoRepeat && tile.visible)
            tile.keyActivate();
        return true;
    }

    function onKey(key: int, modifiers: int, autoRepeat: bool): bool {
        // The Network page's password field is open: keys it did not use
        // stop here (Esc closes only the field).
        const net = pageLoader.item as NetworkPage;
        if (net && net.needsKeyboard)
            return net.fieldKey(key);
        if (key === Qt.Key_Backspace && root.page !== "") {
            if (!autoRepeat)
                root.goBack();
            return true;
        }
        // Esc on the power page disarms an armed row; otherwise it closes.
        if (key === Qt.Key_Escape && root.page === "power")
            return (pageLoader.item as PowerPage)?.cancel() ?? false;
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
        collect: () => root.page === "" ? [].concat(sessionButtons.navItems, toggles.navItems, sliders.navItems, mediaPlayer.visible ? mediaPlayer.navItems : [], notifications.navItems()) : root.pageNavItems()
        onKeyFed: (key, modifiers) => root.onKey(key, modifiers, false)
    }

    // The shown page's selectable items.
    function pageNavItems(): var {
        const bt = pageLoader.item as BluetoothPage;
        if (bt)
            return bt.navItems();
        const net = pageLoader.item as NetworkPage;
        if (net)
            return net.navItems();
        const power = pageLoader.item as PowerPage;
        return power ? power.navItems() : [];
    }

    // The page's scrolling part (null while it is not shown, or for a page
    // that does not scroll).
    readonly property Flickable pageFlick: (pageLoader.item as BluetoothPage)?.flick ?? (pageLoader.item as NetworkPage)?.flick ?? null

    // The Network page's password field is open: the host gives this panel
    // the keyboard (Overlay reads it).
    readonly property bool needsKeyboard: (pageLoader.item as NetworkPage)?.needsKeyboard ?? false

    implicitWidth: Theme.size.controlCenterWidth
    implicitHeight: Math.min(root.maxHeight, root.page === "" ? column.implicitHeight + 2 * root.pad : pageLoader.implicitHeight)

    // The content fades in again after a page swap, as on open (not on the
    // first assignment in onCompleted: the panel fades its content in then).
    property bool created: false
    onPageChanged: {
        if (!root.created)
            return;
        fade.restart();
        root.guardClicks();
    }

    // After a page swap the new content sits where the old one was, at
    // once: the second click of a double-click (or a quick second click)
    // would land on it (e.g. on a power row under the Power › button). For a
    // double-click interval, or the fade if longer, mouse presses over the
    // content are swallowed. Keys are not affected.
    readonly property bool clickGuard: guardTimer.running
    function guardClicks(): void {
        guardTimer.restart();
    }
    // Qt.styleHints untyped (qmllint types it as a plain QObject).
    readonly property var styleHints: Qt.styleHints
    Timer {
        id: guardTimer
        interval: Math.max(root.styleHints.mouseDoubleClickInterval, Theme.contentFade)
    }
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
        root.page = root.pageFor(Panels.section);
        root.created = true;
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
            const page = root.pageFor(Panels.section);
            if (page !== "") {
                root.showPage(page, Panels.byKeyboard);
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

                SessionButtons {
                    id: sessionButtons
                    width: column.width
                    onPowerRequested: root.showPage("power", Panels.byKeyboard || nav.current !== null)
                }
                Toggles {
                    id: toggles
                    width: column.width
                    onNetworkExpanded: root.showPage("network", Panels.byKeyboard || nav.current !== null)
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

        // A page exists only while it is shown (the Bluetooth and Network
        // pages search only then).
        Loader {
            id: pageLoader
            anchors.fill: parent
            sourceComponent: root.page === "bluetooth" ? btPage : root.page === "network" ? netPage : root.page === "power" ? powerPage : null
        }
        Component {
            id: btPage
            BluetoothPage {
                onBackRequested: root.goBack()
            }
        }
        Component {
            id: netPage
            NetworkPage {
                live: nav.live
                clickGuard: root.clickGuard
                onBackRequested: root.goBack()
                onKeysReturned: root.forceActiveFocus()
            }
        }
        Component {
            id: powerPage
            PowerPage {
                live: nav.live
                clickGuard: root.clickGuard
                onBackRequested: root.goBack()
                // A click moves a keyboard selection to the clicked row.
                onSelectRequested: item => {
                    if (nav.current)
                        nav.select(item);
                }
                onKeyFed: key => root.onKey(key, Qt.NoModifier, false)
            }
        }
    }

    // The click guard (see guardClicks): over the whole content, above the
    // pages, only while the guard runs.
    MouseArea {
        anchors.fill: parent
        enabled: root.clickGuard
        acceptedButtons: Qt.AllButtons
        preventStealing: true
        onWheel: wheel => wheel.accepted = true
    }
}
