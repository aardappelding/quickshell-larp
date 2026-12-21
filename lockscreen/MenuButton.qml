import QtQuick

// Square glass button for the login screen's left-hand menu.
Rectangle {
    id: root
    property string icon: ""
    property string tooltip: ""
    property bool active: false
    signal clicked()

    width: 40; height: 40; radius: 6
    color: Qt.rgba(0, 0, 0, area.containsMouse || active ? 1 : 0.75)

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: "white"
        font.family: "Symbols Nerd Font"; font.pixelSize: 17
    }

    Rectangle {
        visible: area.containsMouse && root.tooltip !== ""
        // Opens to the left when the buttons sit on the right side of the screen.
        x: root.parent && root.parent.tipLeft ? -width - 8 : root.width + 8
        anchors.verticalCenter: parent.verticalCenter
        width: tip.implicitWidth + 16; height: 26; radius: 5
        color: "black"
        Text {
            id: tip
            anchors.centerIn: parent
            text: root.tooltip
            color: "white"
            font.family: root.parent && root.parent.fontFamily ? root.parent.fontFamily : "Red Hat Display"; font.pixelSize: 12
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
