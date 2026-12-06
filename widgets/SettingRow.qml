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
        color: Theme.onSurfaceColor
        font.family: "Fira Code"
        font.pointSize: 11
    }
}
