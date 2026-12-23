import QtQuick
import qs.config

// Single-line themed text input.
Rectangle {
    id: root
    property alias text: input.text
    property alias echoMode: input.echoMode
    property string placeholder: ""
    property int leftInset: 12
    signal accepted()
    // Every key press before the input handles it; set ev.accepted to swallow it.
    signal keyPressed(var ev)

    function focusInput() { input.forceActiveFocus() }

    implicitWidth: 220; implicitHeight: 34
    radius: Style.r(10)
    color: Theme.surface
    border.width: input.activeFocus ? 2 : 1
    border.color: input.activeFocus ? Theme.primary : Qt.rgba(1, 1, 1, 0.08)

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: root.leftInset; anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.onSurfaceColor
        selectionColor: Theme.primary
        selectedTextColor: Theme.onPrimaryColor
        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
        clip: true
        onAccepted: root.accepted()
        Keys.onPressed: ev => root.keyPressed(ev)

        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: !input.text
            text: root.placeholder
            textFormat: Text.PlainText
            color: Theme.onSurfaceVariantColor; opacity: 0.6
            font: input.font
        }
    }
}
