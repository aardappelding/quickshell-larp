import QtQuick
import QtQuick.Layouts
import qs.config

// A label on the left, any control on the right.
RowLayout {
    property string label: ""
    Layout.fillWidth: true
    spacing: 10
    Text {
        Layout.fillWidth: true
        text: parent.label
        textFormat: Text.PlainText
        color: Theme.onSurfaceColor
        font.family: Fonts.family; font.weight: Fonts.weight
        font.pointSize: 11 * Fonts.scale
    }
}
