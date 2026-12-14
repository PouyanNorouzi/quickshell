import QtQuick
import qs.config
import qs.services

// Read-only focus status card (design: Focus). No click handler, no
// controls. Hidden while focus is unavailable.
Rectangle {
    id: root

    readonly property bool hasTitle: Focus.title !== ""
    readonly property string headlineText: Focus.locked ? "Focus locked" + (hasTitle ? " · " + Focus.title : "") : Focus.text
    // The tooltip adds nothing when it only repeats the headline ("Open" / "open").
    readonly property bool showTooltip: Focus.tooltip !== "" && Focus.tooltip.toLowerCase() !== headlineText.toLowerCase()

    visible: Focus.visible
    implicitHeight: row.implicitHeight + 2 * Theme.size.padding
    radius: Theme.cardRadius
    color: Theme.transparent
    border.width: Theme.hairline
    border.color: Theme.outline

    Row {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Theme.size.padding
        spacing: Theme.size.padding

        Text {
            id: glyph
            visible: Focus.locked
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.font.iconSize
            horizontalAlignment: Text.AlignHCenter
            text: Theme.icons.lock
            color: Focus.degraded ? Theme.warning : Theme.text
            font.family: Theme.font.icon
            font.pixelSize: Theme.font.iconSize
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - (glyph.visible ? glyph.width + row.spacing : 0)
            spacing: Theme.size.spacing / 2

            // Locked: "Focus locked" and the block title; open: the status text.
            Row {
                width: parent.width

                Text {
                    id: headline
                    text: Focus.locked ? "Focus locked" : Focus.text
                    textFormat: Text.PlainText
                    width: Math.min(implicitWidth, parent.width)
                    elide: Text.ElideRight
                    color: Theme.text
                    font.family: Theme.font.ui
                    font.weight: Theme.font.semibold
                    font.pixelSize: Theme.font.body
                }
                Text {
                    visible: Focus.locked && root.hasTitle
                    text: " · " + Focus.title
                    textFormat: Text.PlainText
                    width: Math.min(implicitWidth, parent.width - headline.width)
                    elide: Text.ElideRight
                    color: Theme.text
                    font.family: Theme.font.ui
                    font.pixelSize: Theme.font.body
                }
            }
            Text {
                visible: root.showTooltip
                width: parent.width
                text: Focus.tooltip
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                color: Theme.muted
                font.family: Theme.font.ui
                font.pixelSize: Theme.font.secondary
            }
        }
    }
}
