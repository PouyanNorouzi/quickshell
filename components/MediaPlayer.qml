import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.services

// The media card: cover art, title, artist, progress and the previous /
// play-pause / next buttons. Reads Media; shared by the control center and
// the media popout. Hide it yourself while `!Media.available`.
Item {
    id: root

    // "1:05" / "62:03" for a number of seconds.
    function formatTime(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return m + ":" + (r < 10 ? "0" : "") + r;
    }

    readonly property real fraction: Media.length > 0 ? Math.max(0, Math.min(1, Media.position / Media.length)) : 0
    // Artist and album on one line, like the mockup ("Nils Frahm · Spaces").
    readonly property string byline: [Media.artist, Media.album].filter(t => t !== "").join(" · ")

    // The buttons, left to right, for the owner's KeyNav.
    readonly property list<Item> navItems: [previousButton, playButton, nextButton]

    implicitWidth: Theme.surface.popoutWidth
    implicitHeight: content.implicitHeight + 2 * Theme.size.padding

    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: Theme.panel
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: Theme.size.padding
        spacing: Theme.size.spacing

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.size.padding

            ClippingRectangle {
                Layout.preferredWidth: Theme.controlCenter.coverSize
                Layout.preferredHeight: Theme.controlCenter.coverSize
                radius: Theme.controlCenter.coverRadius
                color: Theme.track

                Image {
                    id: cover
                    anchors.fill: parent
                    source: Media.artUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    mipmap: true
                    visible: status === Image.Ready
                }
                Text {
                    anchors.centerIn: parent
                    visible: !cover.visible
                    text: Theme.coverFallbackIcon
                    color: Theme.muted
                    font.family: Theme.font.icon
                    font.pixelSize: Theme.font.osdIconSize
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: Theme.size.spacing / 2

                Text {
                    Layout.fillWidth: true
                    text: Media.title !== "" ? Media.title : Media.player ? Media.player.identity : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.text
                    font.family: Theme.font.ui
                    font.weight: Theme.font.semibold
                    font.pixelSize: Theme.font.body
                }
                Text {
                    Layout.fillWidth: true
                    visible: root.byline !== ""
                    text: root.byline
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.muted
                    font.family: Theme.font.ui
                    font.pixelSize: Theme.font.secondary
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.size.spacing

            Text {
                Layout.preferredWidth: Theme.controlCenter.timeWidth
                text: root.formatTime(Media.position)
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.label
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.controlCenter.progressHeight
                radius: height / 2
                color: Theme.track

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * root.fraction
                    radius: parent.radius
                    color: Theme.accent
                }
            }
            Text {
                Layout.preferredWidth: Theme.controlCenter.timeWidth
                horizontalAlignment: Text.AlignRight
                text: Media.length > 0 ? root.formatTime(Media.length) : ""
                color: Theme.muted
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.label
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theme.size.spacing

            IconButton {
                id: previousButton
                icon: Theme.icons.previous
                tooltip: "Previous"
                enabled: Media.canPrevious
                onClicked: Media.previous()
            }
            IconButton {
                id: playButton
                icon: Media.playing ? Theme.icons.pause : Theme.icons.play
                tooltip: Media.playing ? "Pause" : "Play"
                checked: Media.playing
                enabled: Media.canPlay
                onClicked: Media.playPause()
            }
            IconButton {
                id: nextButton
                icon: Theme.icons.next
                tooltip: "Next"
                enabled: Media.canNext
                onClicked: Media.next()
            }
        }
    }
}
