import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.config
import qs.services

RowLayout {
    Text {
        text: SystemState.isMuted ? "" : ""
        color: SystemState.isMuted ? Theme.danger : Theme.onSurfaceColor
        font.family: "Symbols Nerd Font"
    }
    ThemedSlider {
        id: volSlider
        Layout.fillWidth: true; from: 0; to: 100
        Binding { target: volSlider; property: "value"; value: SystemState.volVal; when: !volSlider.pressed }
        onMoved: SystemState.setVolume(value)
    }
}
