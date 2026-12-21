import QtQuick
import Quickshell.Widgets
import qs.config
import qs.services

Item {
    id: root
    required property string path
    readonly property bool selected: Settings.wallpaper === path

    ClippingRectangle {
        anchors.fill: parent; anchors.margins: 5
        radius: Style.r(12)
        color: Theme.surfaceContainer
        border.width: 3
        border.color: root.selected || area.containsMouse ? Theme.primary : "transparent"
        Image {
            anchors.fill: parent
            source: Wallpapers.fileUrl(root.path)
            sourceSize.width: 360
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: Wallpapers.select(root.path) }
}
