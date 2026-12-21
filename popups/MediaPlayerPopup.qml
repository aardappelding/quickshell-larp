import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.config
import qs.services
import qs.widgets

BarPopup {
    id: popup
    name: "mediaplayer"
    side: "right"
    popupWidth: Math.round(380 * Fonts.scale)
    popupHeight: Math.round(420 * Fonts.scale)
    readonly property var player: Media.active

    Text {
        anchors.centerIn: parent
        visible: popup.player === null
        text: "Nothing is playing"
        color: Theme.onSurfaceColor
        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: Qt.application.font.pointSize * Fonts.scale
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 10
        visible: popup.player !== null

        // Player picker
        ListView {
            Layout.fillWidth: true
            Layout.rightMargin: 28 // room for the close button
            implicitHeight: 36
            orientation: ListView.Horizontal
            spacing: 8
            clip: true
            model: Media.players
            delegate: Pill {
                required property var modelData
                text: modelData.identity
                color: modelData === popup.player ? Theme.primary : Theme.surfaceContainer
                textColor: modelData === popup.player ? Theme.onPrimaryColor : Theme.onSurfaceColor
                onClicked: Media.selected = modelData
            }
        }

        ClippingRectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 140; implicitHeight: 140; radius: Style.r(16)
            color: Theme.surfaceContainer
            Text {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: ""; font.family: Fonts.iconFamily; font.pointSize: 32 * Fonts.scale
                color: Theme.primary
            }
            Image {
                id: art
                anchors.fill: parent
                source: popup.player ? popup.player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        Text {
            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
            text: popup.player ? (popup.player.trackTitle || "Unknown Title") : ""
            textFormat: Text.PlainText; elide: Text.ElideRight
            color: Theme.onSurfaceColor; font.family: Fonts.family; font.weight: Fonts.boldWeight; font.pointSize: 12 * Fonts.scale
        }
        Text {
            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
            text: popup.player ? (popup.player.trackArtist || popup.player.identity) : ""
            textFormat: Text.PlainText; elide: Text.ElideRight
            color: Theme.onSurfaceVariantColor; font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
        }

        SeekBar { Layout.fillWidth: true; player: popup.player; active: popup.shown }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 14
            MediaButton {
                icon: ""
                enabled: popup.player !== null && popup.player.canControl && popup.player.shuffleSupported
                highlighted: popup.player !== null && popup.player.shuffle
                onClicked: popup.player.shuffle = !popup.player.shuffle
            }
            MediaButton { icon: ""; enabled: popup.player !== null && popup.player.canGoPrevious; onClicked: Media.previous() }
            MediaButton {
                icon: popup.player !== null && popup.player.isPlaying ? "" : ""
                highlighted: true
                enabled: popup.player !== null && popup.player.canTogglePlaying
                onClicked: Media.playPause()
            }
            MediaButton { icon: ""; enabled: popup.player !== null && popup.player.canGoNext; onClicked: Media.next() }
            MediaButton {
                icon: ""
                enabled: popup.player !== null && popup.player.canControl && popup.player.loopSupported
                highlighted: popup.player !== null && popup.player.loopState !== MprisLoopState.None
                onClicked: popup.player.loopState = popup.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                    : popup.player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
            }
        }

        // Volume of the player itself
        RowLayout {
            opacity: popup.player !== null && popup.player.volumeSupported ? 1 : 0.35
            Text { text: ""; color: Theme.onSurfaceColor; font.family: Fonts.iconFamily; font.pointSize: Qt.application.font.pointSize * Fonts.scale }
            ThemedSlider {
                id: vol
                Layout.fillWidth: true; from: 0; to: 1
                enabled: popup.player !== null && popup.player.canControl && popup.player.volumeSupported
                Binding { target: vol; property: "value"; value: popup.player ? popup.player.volume : 0; when: !vol.pressed }
                onMoved: popup.player.volume = value
            }
        }
    }
}
