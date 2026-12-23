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
            textFormat: Text.PlainText
            color: Theme.onSurfaceColor
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10.5 * Fonts.scale
            elide: Text.ElideRight
        }
        Text {
            Layout.fillWidth: true
            visible: root.description !== ""
            text: root.description
            textFormat: Text.PlainText
            color: Theme.onSurfaceVariantColor
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
            wrapMode: Text.Wrap
        }
    }

    RowLayout {
        id: right
        spacing: 8
    }
}
