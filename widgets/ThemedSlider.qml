import QtQuick
import QtQuick.Controls
import qs.config

// Slider that follows the current theme.
Slider {
    id: control
    implicitHeight: 24
    property color trackColor: Theme.surfaceHigh

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.availableWidth
        height: 6
        radius: 3
        color: control.trackColor
        opacity: control.enabled ? 1 : 0.5

        Rectangle {
            width: control.visualPosition * parent.width
            height: parent.height
            radius: 3
            color: Theme.primary
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.pressed ? 20 : 16
        height: width
        radius: width / 2
        color: Theme.primary
        border.width: 3
        border.color: Theme.surface
        opacity: control.enabled ? 1 : 0.5
        Behavior on width { NumberAnimation { duration: Style.d(100) } }
    }
}
