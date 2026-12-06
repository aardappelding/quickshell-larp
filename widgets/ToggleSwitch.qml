import QtQuick
import qs.config

Rectangle {
    id: root
    property bool checked: false
    signal toggled()

    implicitWidth: 48; implicitHeight: 26; radius: 13
    color: checked ? Theme.primary : Theme.surfaceContainer

    Rectangle {
        width: 20; height: 20; radius: 10; y: 3
        x: root.checked ? 25 : 3
        color: root.checked ? Theme.onPrimaryColor : Theme.onSurfaceVariantColor
        Behavior on x { NumberAnimation { duration: 150 } }
    }
    MouseArea { anchors.fill: parent; onClicked: root.toggled() }
}
