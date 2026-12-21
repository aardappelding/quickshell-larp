import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config

Rectangle {
    id: root
    property string icon: ""
    property string text: ""
    property color iconColor: Theme.primary
    property string tooltipText: "" // New property for hover text
    property color textColor: Theme.onSurfaceColor
    // Flat: no background of its own (used inside the segmented and solid bar).
    property bool flat: false
    // Background on hover while flat (a lighter shade when the pill sits inside another pill).
    property color hoverColor: Theme.hoverFill
    // In the bar: the background follows the panel opacity setting.
    property bool barItem: false
    readonly property alias hovered: mouseArea.containsMouse
    signal clicked()
    signal rightClicked()

    implicitHeight: 36
    implicitWidth: layout.implicitWidth + 24
    radius: Style.r(height / 2)
    color: !flat ? (barItem ? Style.panel(Theme.surfaceContainer) : Theme.surfaceContainer)
         : mouseArea.containsMouse ? hoverColor : "transparent"
    Behavior on color { ColorAnimation { duration: Style.d(150) } }

    border.color: !flat && mouseArea.containsMouse ? Theme.primary : "transparent"
    border.width: 2

    RowLayout {
        id: layout
        anchors.centerIn: parent
        spacing: 8

        Text {
            visible: root.icon !== ""
            text: root.icon
            font.family: Fonts.iconFamily
            font.pointSize: 14 * Fonts.scale
            color: root.iconColor
        }

        Text {
            visible: root.text !== ""
            text: root.text
            textFormat: Text.PlainText
            font.family: Fonts.family; font.weight: Fonts.weight 
            font.pointSize: 12 * Fonts.scale
            color: root.textColor
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.RightButton ? root.rightClicked() : root.clicked()
        onExited: root.tipReady = false
    }

    // Themed Hover Tooltip. It has its own window, so it is not cut off by the bar.
    property bool tipReady: false
    Timer {
        interval: 300 // Slight delay prevents flashing when moving mouse quickly
        running: root.tooltipText !== "" && mouseArea.containsMouse
        onTriggered: root.tipReady = true
    }
    LazyLoader {
        active: root.visible && root.tooltipText !== "" && mouseArea.containsMouse && root.tipReady

        PopupWindow {
            anchor.item: root
            anchor.rect.x: root.width / 2 - width / 2
            anchor.rect.y: root.height + 8
            implicitWidth: tipLabel.implicitWidth + 24
            implicitHeight: tipLabel.implicitHeight + 16
            color: "transparent"
            visible: true

            Rectangle {
                anchors.fill: parent
                color: Theme.surface
                border.color: Theme.outline
                border.width: 2
                radius: Style.r(8)
                Text {
                    id: tipLabel
                    anchors.centerIn: parent
                    text: root.tooltipText
                    textFormat: Text.PlainText
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: Qt.application.font.pointSize * Fonts.scale
                }
            }
        }
    }
}
