import QtQuick
import qs.config
import qs.services

// Sidebar entry of the settings window.
Rectangle {
    id: root
    property string page: ""
    property string icon: ""
    property string label: ""
    readonly property bool selected: Popups.settingsPage === page

    width: parent ? parent.width : 220
    height: 42
    radius: Style.r(height / 2)
    color: selected ? Theme.primary : area.containsMouse ? Theme.surfaceHigh : "transparent"
    Behavior on color { ColorAnimation { duration: Style.d(120) } }

    Text {
        id: iconText
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        horizontalAlignment: Text.AlignHCenter
        text: root.icon
        color: root.selected ? Theme.onPrimaryColor : Theme.onSurfaceColor
        font.family: Fonts.iconFamily; font.pointSize: 13 * Fonts.scale
    }
    Text {
        anchors.left: iconText.right; anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        textFormat: Text.PlainText
        color: root.selected ? Theme.onPrimaryColor : Theme.onSurfaceColor
        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 11 * Fonts.scale
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Popups.settingsPage = root.page
    }
}
