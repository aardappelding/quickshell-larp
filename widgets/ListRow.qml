import QtQuick
import qs.config

// Clickable row for short lists (networks, devices).
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string trailing: ""
    property bool highlighted: false
    signal clicked()

    width: parent ? parent.width : 300
    height: 44
    radius: Style.r(10)
    color: highlighted ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, area.containsMouse ? 0.3 : 0.2)
         : area.containsMouse ? Theme.surface : "transparent"

    Text {
        id: iconText
        x: 10
        width: 22
        horizontalAlignment: Text.AlignHCenter
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        color: root.highlighted ? Theme.primary : Theme.onSurfaceColor
        font.family: Fonts.iconFamily; font.pointSize: 12 * Fonts.scale
    }
    Column {
        anchors.left: iconText.right; anchors.leftMargin: 10
        anchors.right: trail.left; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        Text {
            width: parent.width
            text: root.title
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.onSurfaceColor
            font.family: Fonts.family; font.pointSize: 9.5 * Fonts.scale; font.weight: (root.highlighted) ? Fonts.boldWeight : Fonts.weight
        }
        Text {
            width: parent.width
            text: root.subtitle
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.onSurfaceVariantColor
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 7.5 * Fonts.scale
        }
    }
    Text {
        id: trail
        anchors.right: parent.right; anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.trailing
        color: Theme.onSurfaceVariantColor
        font.family: Fonts.iconFamily; font.pointSize: 9 * Fonts.scale
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
