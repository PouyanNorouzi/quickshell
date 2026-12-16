pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.config
import qs.services

// System tray: one icon per non-passive item. Left = activate (or the menu
// for menu-only items), right = menu popout, middle = secondary activate,
// wheel = scroll. Hidden when there is nothing to show.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    visible: row.implicitWidth > 0
    implicitWidth: row.implicitWidth
    implicitHeight: Theme.bar.itemHeight

    Row {
        id: row
        spacing: Theme.bar.itemGap

        Repeater {
            model: SystemTray.items

            BarPill {
                id: pill

                required property var modelData

                visible: pill.modelData.status !== Status.Passive && Theme.trayHiddenIds.indexOf(pill.modelData.id) < 0
                buttons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                stepWheel: false
                onScrolled: (dx, dy) => {
                    if (dy !== 0)
                        pill.modelData.scroll(dy, false);
                    if (dx !== 0)
                        pill.modelData.scroll(dx, true);
                }
                onClicked: button => {
                    if (button === Qt.MiddleButton)
                        pill.modelData.secondaryActivate();
                    else if (button === Qt.RightButton || (button === Qt.LeftButton && pill.modelData.onlyMenu)) {
                        if (pill.modelData.hasMenu)
                            Panels.togglePopout("tray", root.screen, pill, pill.modelData);
                    } else
                        pill.modelData.activate();
                }

                Item {
                    width: Theme.bar.trayIconSize
                    height: Theme.bar.trayIconSize
                    anchors.verticalCenter: parent.verticalCenter

                    Image {
                        id: img
                        anchors.fill: parent
                        source: pill.modelData.icon
                        sourceSize.width: Theme.bar.trayIconSize
                        sourceSize.height: Theme.bar.trayIconSize
                        visible: status === Image.Ready
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: pill.modelData.icon === "" || img.status !== Image.Ready
                        text: Theme.icons.trayFallback
                        color: Theme.muted
                        font.family: Theme.font.icon
                        font.pixelSize: Theme.font.iconSize
                    }
                }
            }
        }
    }
}
