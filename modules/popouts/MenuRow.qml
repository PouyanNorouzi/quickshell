import QtQuick
import Quickshell
import qs.config

// One row of the tray menu: optional check/radio mark, icon, text, and a
// trailing glyph (submenu chevron, or the back arrow on the back row).
Item {
    id: root

    property string text: ""
    // Image URL of the entry icon ("" for none).
    property string iconSource: ""
    // Check/radio glyph at the left ("" for none).
    property string mark: ""
    // Glyph at the left for the back row, at the right otherwise: the
    // chevron-left is the back arrow, anything else trails.
    property string glyph: ""

    signal activated

    // Keyboard selection (KeyNav): 2 px text outline.
    property bool selected: false
    // The entry opens a submenu (→ drills in).
    property bool hasSubmenu: false
    function keyActivate(): void {
        if (root.enabled)
            root.activated();
    }

    // Drop mnemonic underscores: "_File" -> "File", "a__b" -> "a_b".
    function mnemonicFree(t: string): string {
        return t.replace(/__|_/g, m => m === "__" ? "_" : "");
    }

    // Icon URL actually drawn. Theme icons missing from the Qt theme would
    // draw the placeholder checker, so fall back to the non-symbolic name
    // or drop the icon. Other URLs pass through unchanged.
    readonly property string resolvedIcon: {
        const prefix = "image://icon/";
        const src = root.iconSource;
        if (!src.startsWith(prefix))
            return src;
        const name = src.substring(prefix.length).split("?")[0];
        if (name === "" || name.startsWith("/") || Quickshell.hasThemeIcon(name))
            return src;
        const plain = name.replace(/-symbolic$/, "");
        if (plain !== name && Quickshell.hasThemeIcon(plain))
            return Quickshell.iconPath(plain);
        return "";
    }

    readonly property bool isBack: glyph === Theme.icons.chevronLeft

    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: Theme.hover
        visible: area.containsMouse && root.enabled
    }
    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: Theme.transparent
        border.width: root.selected ? Theme.size.selectionOutline : 0
        border.color: Theme.text
    }
    Row {
        anchors.left: parent.left
        anchors.leftMargin: Theme.size.padding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.size.spacing

        Text {
            visible: root.isBack
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
            color: Theme.muted
            font.family: Theme.font.icon
            font.pixelSize: Theme.font.iconSize
        }
        Text {
            visible: root.mark !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.mark
            color: root.enabled ? Theme.accent : Theme.muted
            font.family: Theme.font.icon
            font.pixelSize: Theme.font.iconSize
        }
        Image {
            visible: root.resolvedIcon !== "" && status === Image.Ready
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.font.iconSize
            height: Theme.font.iconSize
            source: root.resolvedIcon
            sourceSize.width: Theme.font.iconSize
            sourceSize.height: Theme.font.iconSize
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width - Theme.size.padding * 3 - Theme.font.iconSize * 2)
            textFormat: Text.PlainText
            text: root.mnemonicFree(root.text)
            elide: Text.ElideRight
            color: root.enabled ? Theme.text : Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.body
        }
    }
    Text {
        visible: root.glyph !== "" && !root.isBack
        anchors.right: parent.right
        anchors.rightMargin: Theme.size.padding
        anchors.verticalCenter: parent.verticalCenter
        text: root.glyph
        color: Theme.muted
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        onClicked: root.activated()
    }
}
