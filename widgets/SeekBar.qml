import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Services.Mpris
import qs.config

ColumnLayout {
    id: root
    property var player: null
    property bool active: true // only poll the position while it is on screen
    readonly property bool known: player !== null && player.positionSupported && player.lengthSupported && player.length > 0

    function fmt(s) {
        s = Math.max(0, Math.floor(s));
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, sec = String(s % 60).padStart(2, "0");
        return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + sec : m + ":" + sec;
    }

    // MPRIS position does not update on its own.
    Timer {
        running: root.active && root.player !== null && root.player.playbackState === MprisPlaybackState.Playing
        interval: 1000; repeat: true
        onTriggered: root.player.positionChanged()
    }

    ThemedSlider {
        id: slider
        Layout.fillWidth: true
        from: 0; to: root.known ? root.player.length : 1
        enabled: root.known && root.player.canSeek
        Binding { target: slider; property: "value"; value: root.known ? root.player.position : 0; when: !slider.pressed }
        onPressedChanged: if (!pressed && enabled) root.player.position = value
    }
    RowLayout {
        Layout.fillWidth: true
        Text { text: root.known ? root.fmt(root.player.position) : "--:--"; color: Theme.onSurfaceVariantColor; font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale }
        Item { Layout.fillWidth: true }
        Text { text: root.known ? root.fmt(root.player.length) : "--:--"; color: Theme.onSurfaceVariantColor; font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale }
    }
}
