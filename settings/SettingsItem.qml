import QtQuick
import QtQuick.Layouts
import qs.config

// One setting: title and description on the left, controls on the right.
RowLayout {
    id: root
    property string title: ""
    property string description: ""
    default property alias controls: right.data

    Layout.fillWidth: true
    spacing: 16

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 3
        Text {
            Layout.fillWidth: true
            text: root.title
            color: Theme.onSurfaceColor
            font.family: "Fira Code"; font.pointSize: 10.5
            elide: Text.ElideRight
        }
        Text {
            Layout.fillWidth: true
            visible: root.description !== ""
            text: root.description
            color: Theme.onSurfaceVariantColor
            font.family: "Fira Code"; font.pointSize: 8.5
            wrapMode: Text.Wrap
        }
    }

    RowLayout {
        id: right
        spacing: 8
    }
}
