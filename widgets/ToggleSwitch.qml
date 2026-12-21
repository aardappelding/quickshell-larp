import QtQuick
import qs.config

Rectangle {
    id: root
    property bool checked: false
    signal toggled()

    implicitWidth: 48; implicitHeight: 26; radius: Style.r(13)
    color: checked ? Theme.primary : "transparent"
    border.width: checked ? 0 : 2
    border.color: Theme.onSurfaceVariantColor
    Behavior on color { ColorAnimation { duration: Style.d(150) } }

    Rectangle {
        width: root.checked ? 20 : 14; height: width; radius: width / 2
        y: (root.height - height) / 2
        x: root.checked ? 25 : 6
        Behavior on width { NumberAnimation { duration: Style.d(150) } }
        color: root.checked ? Theme.onPrimaryColor : Theme.onSurfaceVariantColor
        Behavior on x { NumberAnimation { duration: Style.d(150) } }
    }
    MouseArea { anchors.fill: parent; onClicked: root.toggled() }
}
