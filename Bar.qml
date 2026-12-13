import Quickshell
import QtQuick
import QtQuick.Layouts

Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            readonly property real margin: 5

            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            margins.top: this.margin
            margins.bottom: this.margin

            implicitHeight: 36
            color: "#00000000"

            // The actual rectangle with the borders and all that
            Rectangle {
                anchors.fill: parent
                radius: 20
                color: '#bc1b1d31'
                border.color: "#6933ff"
                border.width: 3
            }

            RowLayout {
                id: layout
                anchors.fill: parent
                spacing: 0
                anchors.margins: 4 // so that it doesn't cover the border

                Item {
                    id: leftArea

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                Item {
                    id: middleArea

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    DateAndTimeWidget {
                        color: "white"
                        anchors.centerIn: parent
                    }
                }

                Item {
                    id: rightArea

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    PowerWidget {
                        color: "red"

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }
    }
}
