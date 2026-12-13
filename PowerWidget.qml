import Quickshell.Widgets
import QtQuick

WrapperMouseArea {
    id: root
    
    rightMargin: 15
    leftMargin: 15

    hoverEnabled: true

    required property color color

    cursorShape: Qt.PointingHandCursor

    onClicked: (mouse)=> {
        if ((mouse.button == Qt.LeftButton))
            menu.visible = !menu.visible
    }

    Text {
        id: icon
        text: "⏻"
        color: parent.color
        anchors.centerIn: parent
    }

    PowerMenu {
        id: menu

        anchorItem: icon
        visible: false
    }
}
