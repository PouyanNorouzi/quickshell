import QtQuick
import qs.config

// Dev only: content for the debug test surfaces (`qs ipc call debug edges ...`).
Item {
    id: root

    required property string label
    required property int surfaceWidth
    required property int surfaceHeight

    implicitWidth: surfaceWidth
    implicitHeight: surfaceHeight

    Text {
        anchors.centerIn: parent
        text: root.label
        color: Theme.muted
        font.family: Theme.font.ui
        font.pixelSize: Theme.font.label
    }
}
