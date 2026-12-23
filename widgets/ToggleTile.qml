import QtQuick
import qs.config

// Quick settings tile: the left part toggles, the chevron on the right
// opens a list below the tiles. Right click anywhere: `secondaryClicked`.
Rectangle {
    id: root
    property string icon: ""
    property string label: ""
    property string sublabel: ""
    property bool active: false
    property bool expanded: false
    signal toggled()
    signal expandClicked()
    signal secondaryClicked()

    implicitHeight: 60
    radius: Style.r(14)
    color: active ? Theme.primary : Theme.surfaceHigh
    Behavior on color { ColorAnimation { duration: Style.d(150) } }

    readonly property color fg: active ? Theme.onPrimaryColor : Theme.onSurfaceColor

    Item {
        id: main
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: divider.left }

        Text {
            id: iconText
            anchors.left: parent.left; anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            color: root.fg
            font.family: Fonts.iconFamily; font.pointSize: 14 * Fonts.scale
        }
        Column {
            anchors.left: iconText.right; anchors.leftMargin: 10
            anchors.right: parent.right; anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            Text {
                width: parent.width
                text: root.label
                textFormat: Text.PlainText
                color: root.fg
                font.family: Fonts.family; font.pointSize: 10 * Fonts.scale; font.weight: Fonts.boldWeight
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                visible: root.sublabel !== ""
                text: root.sublabel
                textFormat: Text.PlainText
                color: root.fg
                opacity: 0.8
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8 * Fonts.scale
                elide: Text.ElideRight
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: (mouse) => mouse.button === Qt.LeftButton ? root.toggled() : root.secondaryClicked()
        }
    }

    Rectangle {
        id: divider
        anchors.right: chevron.left
        anchors.verticalCenter: parent.verticalCenter
        width: 1; height: parent.height - 24
        color: root.fg
        opacity: 0.25
    }

    Item {
        id: chevron
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 38

        Rectangle {
            anchors.fill: parent; anchors.margins: 6
            radius: Style.r(10)
            color: root.fg
            opacity: chevArea.containsMouse || root.expanded ? 0.15 : 0
        }
        Text {
            anchors.centerIn: parent
            text: ""
            color: root.fg
            font.family: Fonts.iconFamily; font.pointSize: 9 * Fonts.scale
            rotation: root.expanded ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: Style.d(180) } }
        }
        MouseArea {
            id: chevArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: (mouse) => mouse.button === Qt.LeftButton ? root.expandClicked() : root.secondaryClicked()
        }
    }
}
