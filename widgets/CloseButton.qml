import QtQuick
import qs.config
import qs.services

Rectangle {
    implicitWidth: 28; implicitHeight: 28; radius: 14
    color: area.containsMouse ? Theme.danger : Theme.surfaceContainer
    Text {
        anchors.centerIn: parent
        text: "\u2715"
        font.pointSize: 11
        color: area.containsMouse ? Theme.surface : Theme.onSurfaceColor
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: Popups.close() }
}
