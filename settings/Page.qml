import QtQuick
import QtQuick.Layouts
import qs.config

// Scrollable settings page: a title, a subtitle and cards below.
Flickable {
    id: root
    property string title: ""
    property string subtitle: ""
    default property alias content: column.data

    contentHeight: column.implicitHeight + 40
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: column
        x: 30; y: 26
        width: root.width - 60
        spacing: Style.s(16)

        ColumnLayout {
            spacing: 2
            Layout.bottomMargin: 6
            Text {
                text: root.title
                color: Theme.onSurfaceColor
                font.family: Fonts.family; font.pointSize: 17 * Fonts.scale; font.weight: Fonts.boldWeight
            }
            Text {
                text: root.subtitle
                color: Theme.onSurfaceVariantColor
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
            }
        }
    }
}
