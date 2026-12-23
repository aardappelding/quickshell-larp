import QtQuick
import qs.config

// Row of options with a highlight that slides to the selected one.
// model: [{ key, label }]
Rectangle {
    id: root
    property var model: []
    property string currentKey: ""
    signal selected(string key)

    readonly property int index: Math.max(0, model.findIndex(o => o.key === currentKey))
    readonly property real segment: (width - 6) / Math.max(1, model.length)

    implicitHeight: 34
    implicitWidth: 240
    radius: Style.r(height / 2)
    color: Theme.surfaceHigh
    opacity: enabled ? 1 : 0.6

    Rectangle {
        y: 3
        x: 3 + root.index * root.segment
        width: root.segment
        height: root.height - 6
        radius: Style.r(height / 2)
        color: Theme.primary
        Behavior on x { NumberAnimation { duration: Style.d(220); easing.type: Easing.OutCubic } }
    }

    Row {
        x: 3; y: 3
        Repeater {
            model: root.model
            Item {
                required property var modelData
                required property int index
                width: root.segment
                height: root.height - 6
                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.label
                    textFormat: Text.PlainText
                    color: parent.index === root.index ? Theme.onPrimaryColor : Theme.onSurfaceColor
                    font.family: Fonts.family; font.pointSize: 9.5 * Fonts.scale; font.weight: (parent.index === root.index) ? Fonts.boldWeight : Fonts.weight
                    Behavior on color { ColorAnimation { duration: Style.d(150) } }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (parent.modelData.key !== root.currentKey) root.selected(parent.modelData.key)
                }
            }
        }
    }
}
