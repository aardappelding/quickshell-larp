import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.widgets

// A setting with a slider and its current value.
//   live: true  -> valueSet() fires while dragging
//   live: false -> only when the slider is let go (for changes that re-layout everything)
SettingsItem {
    id: root
    property real from: 0
    property real to: 1
    property real stepSize: 0.05
    property real value: 0
    property bool live: true
    property var format: v => v.toFixed(2)
    property alias sliderEnabled: slider.enabled
    signal valueSet(real value)

    ThemedSlider {
        id: slider
        Layout.preferredWidth: 220
        from: root.from; to: root.to; stepSize: root.stepSize
        snapMode: Slider.SnapAlways
        value: root.value
        onMoved: if (root.live) root.valueSet(value)
        onPressedChanged: if (!pressed && !root.live) root.valueSet(value)
    }
    Text {
        Layout.preferredWidth: 58
        horizontalAlignment: Text.AlignRight
        text: root.format(slider.value)
        textFormat: Text.PlainText
        color: Theme.onSurfaceVariantColor
        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
    }
}
