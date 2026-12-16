import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config

// A row in a list: notifications, Wi-Fi networks, audio devices, power menu
// items, launcher results. Icon or image at the left, title and one subtitle
// line in the middle, trailing text and an optional dismiss button on the right.
// `extras` (a named list, not the default property) puts items at the right
// end, after the trailing text (action buttons, a spinner): the Bluetooth
// page. `extrasWidth` reserves their place; 0 = none.
Item {
    id: root

    // Items shown at the right end, e.g. `extras: [PillButton {...}]`.
    property alias extras: extraRow.data
    // Width reserved for the extras (px), so the title does not change its
    // elision when they appear. 0: no extras, no space.
    property real extrasWidth: 0

    // Nerd Font glyph, or an image URL in `image` (image wins if set).
    property string icon: ""
    property string image: ""
    property string title: ""
    property string subtitle: ""
    // Small text on the right (time, signal, "Connected").
    property string trailing: ""
    // Accent selection (launcher best match, current device).
    property bool highlighted: false
    // Keyboard selection: 2 px text outline.
    property bool selected: false
    // Shows a dismiss button (notification history).
    property bool dismissable: false
    // Delete (KeyNav) also emits `dismissRequested`, without a dismiss button.
    property bool dismissOnDelete: false
    // The subtitle shows in the warning colour (a failed attempt).
    property bool subtitleWarning: false
    // Text format of the subtitle. Title, subtitle and trailing are plain
    // text by default, because callers pass untrusted strings (SSIDs, device
    // and app names). Use Text.StyledText only for a string already made
    // safe (Notifs.bodyText with the app name escaped).
    property int subtitleFormat: Text.PlainText

    // Click or Enter.
    signal activated
    // The dismiss button was clicked.
    signal dismissRequested

    // Enter/Space while selected (KeyNav).
    function keyActivate(): void {
        if (root.enabled)
            root.activated();
    }
    // Delete while selected (KeyNav): dismiss, if the row can be dismissed.
    function keyDismiss(): void {
        if (root.enabled && (root.dismissable || root.dismissOnDelete))
            root.dismissRequested();
    }

    // The pointer is over the row (also over its buttons).
    readonly property bool hovered: hover.hovered

    readonly property bool lit: root.highlighted && root.enabled
    readonly property bool hasImage: root.image !== ""
    readonly property color fg: !root.enabled ? Theme.muted : root.lit ? Theme.textOnAccent : Theme.text
    readonly property color dim: root.lit ? Theme.textOnAccent : Theme.muted

    implicitWidth: Theme.surface.popoutWidth
    implicitHeight: Theme.controlSize.rowHeight

    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: root.lit ? Theme.accent : Theme.panel
        border.width: root.selected ? Theme.size.selectionOutline : 0
        border.color: Theme.text
    }
    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: Theme.hover
        visible: area.containsMouse && root.enabled
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        onClicked: root.activated()
    }
    HoverHandler {
        id: hover
    }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.size.padding
        anchors.rightMargin: Theme.size.padding / 2
        spacing: Theme.size.spacing

        ClippingRectangle {
            visible: root.hasImage
            Layout.preferredWidth: Theme.rowIconSize
            Layout.preferredHeight: Theme.rowIconSize
            Layout.alignment: Qt.AlignVCenter
            radius: Theme.rowIconRadius
            color: Theme.track

            Image {
                anchors.fill: parent
                source: root.image
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                mipmap: true
            }
        }
        Text {
            visible: !root.hasImage && root.icon !== ""
            Layout.preferredWidth: Theme.rowIconSize
            Layout.preferredHeight: Theme.rowIconSize
            Layout.alignment: Qt.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.icon
            color: root.fg
            font.family: Theme.font.icon
            font.pixelSize: Theme.font.iconSize
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Theme.size.spacing / 2

            Text {
                Layout.fillWidth: true
                text: root.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.fg
                font.family: Theme.font.ui
                font.weight: Theme.font.medium
                font.pixelSize: Theme.font.body
            }
            Text {
                Layout.fillWidth: true
                visible: root.subtitle !== ""
                text: root.subtitle
                textFormat: root.subtitleFormat
                maximumLineCount: 1
                elide: Text.ElideRight
                color: root.subtitleWarning ? Theme.warning : root.enabled ? root.dim : Theme.muted
                font.family: Theme.font.ui
                font.pixelSize: Theme.font.secondary
            }
        }
        Text {
            visible: root.trailing !== ""
            Layout.alignment: Qt.AlignVCenter
            Layout.maximumWidth: root.width / 3
            text: root.trailing
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.enabled ? root.dim : Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.secondary
        }
        RowLayout {
            id: extraRow
            // Without extras the row takes no space here (not even a gap).
            visible: root.extrasWidth > 0
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: root.extrasWidth
            spacing: Theme.size.spacing / 2

            // Pushes the extras to the right end of the reserved width.
            Item {
                Layout.fillWidth: true
            }
        }
        IconButton {
            visible: root.dismissable
            Layout.alignment: Qt.AlignVCenter
            icon: Theme.closeIcon
            tooltip: "Dismiss"
            onClicked: root.dismissRequested()
        }
    }
}
