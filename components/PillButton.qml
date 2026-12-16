import QtQuick
import qs.config

// A small outline text button for list rows ("Connect", "Disconnect").
// `accentRow` draws it for an accent-filled row.
Item {
    id: root

    property string text: ""
    // The row behind is accent-filled: outline and text in textOnAccent.
    property bool accentRow: false

    signal clicked

    implicitWidth: label.implicitWidth + 2 * Theme.pillPadding
    implicitHeight: Theme.pillHeight

    Accessible.role: Accessible.Button
    Accessible.name: root.text

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: area.containsMouse ? Theme.hover : Theme.transparent
        border.width: Theme.hairline
        border.color: root.accentRow ? Theme.pillOutlineOnAccent : Theme.outline
    }
    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.accentRow ? Theme.textOnAccent : Theme.text
        font.family: Theme.font.ui
        font.weight: Theme.font.medium
        font.pixelSize: Theme.font.secondary
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
