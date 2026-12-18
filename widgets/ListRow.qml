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
    radius: 10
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
        font.family: "Symbols Nerd Font"; font.pointSize: 12
    }
    Column {
        anchors.left: iconText.right; anchors.leftMargin: 10
        anchors.right: trail.left; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        Text {
            width: parent.width
            text: root.title
            elide: Text.ElideRight
            color: Theme.onSurfaceColor
            font.family: "Fira Code"; font.pointSize: 9.5; font.bold: root.highlighted
        }
        Text {
            width: parent.width
            text: root.subtitle
            elide: Text.ElideRight
            color: Theme.onSurfaceVariantColor
            font.family: "Fira Code"; font.pointSize: 7.5
        }
    }
    Text {
        id: trail
        anchors.right: parent.right; anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.trailing
        color: Theme.onSurfaceVariantColor
        font.family: "Symbols Nerd Font"; font.pointSize: 9
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
