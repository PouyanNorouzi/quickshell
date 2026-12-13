import QtQuick
import qs.config

Rectangle {
    property alias text: inner.text

    implicitWidth: 100
    implicitHeight: Theme.stripHeight
    color: Theme.frame

    Text {
        id: inner
    }
}
