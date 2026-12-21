import QtQuick
import qs.config

Rectangle {
    id: root
    property string icon: ""
    property bool highlighted: false
    signal clicked()

    implicitWidth: 40; implicitHeight: 40; radius: 20
    color: highlighted ? Theme.primary : Theme.surfaceHigh
    opacity: enabled ? 1 : 0.35
    border.width: 2
    border.color: area.containsMouse ? Theme.primary : "transparent"

    Text {
        anchors.centerIn: parent
        text: root.icon
        font.family: Fonts.iconFamily
        font.pointSize: 13 * Fonts.scale
        color: root.highlighted ? Theme.onPrimaryColor : Theme.onSurfaceColor
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
