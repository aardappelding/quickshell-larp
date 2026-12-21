import QtQuick
import qs.config

// Two-option switch: a highlight slides left or right under the chosen label.
Rectangle {
    id: root
    property string leftText: ""
    property string rightText: ""
    property string leftIcon: ""
    property string rightIcon: ""
    property bool rightSelected: false
    signal toggled(bool right)

    readonly property real segmentWidth: Math.max(leftLabel.implicitWidth, rightLabel.implicitWidth) + 24

    implicitWidth: segmentWidth * 2 + 6
    implicitHeight: 30
    radius: Style.r(height / 2)
    color: Theme.surfaceHigh
    border.color: mouse.containsMouse ? Theme.primary : "transparent"
    border.width: 1

    Rectangle {
        id: knob
        y: 3
        width: root.segmentWidth
        height: root.height - 6
        radius: Style.r(height / 2)
        color: Theme.primary
        x: root.rightSelected ? root.width - width - 3 : 3
        Behavior on x { NumberAnimation { duration: Style.d(220); easing.type: Easing.OutCubic } }
    }

    Text {
        id: leftLabel
        width: root.segmentWidth
        x: 3
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        text: (root.leftIcon !== "" ? root.leftIcon + "  " : "") + root.leftText
        color: root.rightSelected ? Theme.onSurfaceVariantColor : Theme.onPrimaryColor
        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
        Behavior on color { ColorAnimation { duration: Style.d(180) } }
    }

    Text {
        id: rightLabel
        width: root.segmentWidth
        x: root.width - width - 3
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        text: (root.rightIcon !== "" ? root.rightIcon + "  " : "") + root.rightText
        color: root.rightSelected ? Theme.onPrimaryColor : Theme.onSurfaceVariantColor
        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
        Behavior on color { ColorAnimation { duration: Style.d(180) } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // Clicking a side picks it; clicking the selected side flips it.
        onClicked: (ev) => {
            const wantRight = ev.x > root.width / 2;
            root.toggled(wantRight === root.rightSelected ? !root.rightSelected : wantRight);
        }
    }
}
