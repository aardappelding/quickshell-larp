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
        spacing: 16

        ColumnLayout {
            spacing: 2
            Layout.bottomMargin: 6
            Text {
                text: root.title
                color: Theme.onSurfaceColor
                font.family: "Fira Code"; font.pointSize: 17; font.bold: true
            }
            Text {
                text: root.subtitle
                color: Theme.onSurfaceVariantColor
                font.family: "Fira Code"; font.pointSize: 10
            }
        }
    }
}
