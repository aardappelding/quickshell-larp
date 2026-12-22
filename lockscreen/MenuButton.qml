import QtQuick

// Square glass button for the login screen's menu (power, session...).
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
        // Opens to the left when the buttons sit on the right side of the screen,
        // and below them when they form a row under the password field.
        readonly property bool below: root.parent && root.parent.tipBelow === true
        x: below ? (root.width - width) / 2 : root.parent && root.parent.tipLeft ? -width - 8 : root.width + 8
        y: below ? root.height + 8 : (root.height - height) / 2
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
