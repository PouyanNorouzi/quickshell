import QtQuick
import qs.config
import qs.services
import qs.components

// The control center's session buttons (design: Control center): a short
// right-aligned row above the toggles, in the look of the pages' round
// header buttons. Lock locks at once and closes the panel (also the L key;
// its `L` keycap shows while Alt is held). Power › opens the power page. A
// single click never shuts down, reboots or suspends.
Item {
    id: root

    // Keyboard stops for the control center's KeyNav, in reading order.
    readonly property list<Item> navItems: [lockButton, powerButton]
    // The Power › button, to select it again when coming back from the page.
    readonly property Item powerItem: powerButton

    // The Power › button was used: open the power page.
    signal powerRequested

    // Lock the screen and close the panel (the Lock button, the L key).
    function lock(): void {
        Session.run("lock");
        Panels.close();
    }

    implicitHeight: Theme.controlSize.iconButton

    Row {
        anchors.right: parent.right
        height: parent.height
        spacing: Theme.size.spacing

        IconButton {
            id: lockButton
            icon: Theme.powerIcons.lock
            tooltip: "Lock"
            onClicked: root.lock()

            // Straddles the button's top-right corner, as a badge.
            Keycap {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: -Theme.controlSize.keycap / 4
                anchors.rightMargin: -Theme.controlSize.keycap / 4
                letter: "L"
                shown: Panels.altHeld
            }
        }
        IconButton {
            id: powerButton
            icon: Theme.icons.power
            text: "Power"
            trailingIcon: Theme.icons.chevronRight
            tooltip: "Power"
            onClicked: root.powerRequested()
        }
    }
}
