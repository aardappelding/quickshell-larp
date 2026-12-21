import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.config
import qs.services

RowLayout {
    Text { text: "󰃠"; color: Theme.onSurfaceColor; font.family: Fonts.iconFamily; font.pointSize: Qt.application.font.pointSize * Fonts.scale }
    ThemedSlider {
        id: briSlider
        Layout.fillWidth: true; from: 0; to: 100
        Binding { target: briSlider; property: "value"; value: SystemState.briVal; when: !briSlider.pressed }
        onMoved: SystemState.setBrightness(value)
    }
}
