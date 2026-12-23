import QtQuick
import QtQuick.Layouts
import qs.config

// Rounded group of settings with a heading.
Rectangle {
    id: root
    property string title: ""
    default property alias content: column.data

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + 32
    radius: Style.r(16)
    color: Theme.surfaceContainer

    ColumnLayout {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        spacing: Style.s(14)

        Text {
            visible: root.title !== ""
            text: root.title
            textFormat: Text.PlainText
            color: Theme.onSurfaceColor
            font.family: Fonts.family; font.pointSize: 13 * Fonts.scale; font.weight: Fonts.boldWeight
        }
    }
}
