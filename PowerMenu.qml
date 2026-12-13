import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

PopupWindow {
    id: root

    // Item the menu should pop out from (set by PowerWidget)
    property Item anchorItem

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 5

    // Close the menu whenever it loses focus (click elsewhere, etc.)
    grabFocus: true

    // Grow/shrink with content instead of being clipped by the bar's window
    implicitWidth: column.implicitWidth + 24
    implicitHeight: column.implicitHeight + 16

    color: "transparent"

    Process {
        id: actionProcess
    }

    function runAction(command) {
        actionProcess.command = command;
        actionProcess.startDetached();
        root.visible = false;
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: "#bc1b1d31"
        border.color: "#6933ff"
        border.width: 2
    }

    ColumnLayout {
        id: column
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: [
                { icon: "", label: "Lock",     command: ["hyprlock"] },
                { icon: "", label: "Logout",   command: ["hyprshutdown", "--no-exit", "-t", "Logging out..."] },
                { icon: "", label: "Suspend",  command: ["systemctl", "suspend"] },
                { icon: "", label: "Reboot",   command: ["hyprshutdown", "-t", "Restarting...", "--post-cmd", "systemctl reboot"] },
                { icon: "", label: "Shutdown", command: ["hyprshutdown", "--post-cmd", "systemctl poweroff"] }
            ]

            delegate: Rectangle {
                required property var modelData

                Layout.fillWidth: true
                implicitWidth: itemRow.implicitWidth + 24
                implicitHeight: 32
                radius: 8
                color: itemMouse.containsMouse ? "#6933ff" : "transparent"

                RowLayout {
                    id: itemRow
                    anchors.centerIn: parent
                    spacing: 10

                    Text {
                        text: modelData.icon
                        font.family: "Symbols Nerd Font"
                        color: "white"
                    }

                    Text {
                        text: modelData.label
                        color: "white"
                    }
                }

                MouseArea {
                    id: itemMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.runAction(modelData.command)
                }
            }
        }
    }
}
