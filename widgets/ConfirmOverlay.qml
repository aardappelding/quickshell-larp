import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config

Rectangle {
    id: overlay
    radius: 20
    color: Theme.surfaceContainer
    visible: false

    property string actionType: ""
    property string actionName: ""

    function ask(type, name) { actionType = type; actionName = name; visible = true }

    MouseArea { anchors.fill: parent } // block clicks to the controls underneath

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 20

        Text {
            text: "Confirm " + overlay.actionName + "?"
            color: Theme.onSurfaceColor
            font.family: "Fira Code"
            font.pointSize: 14
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 20

            Pill { text: "Cancel"; onClicked: overlay.visible = false }
            Pill {
                text: overlay.actionName
                iconColor: Theme.danger
                onClicked: {
                    Quickshell.execDetached(["loginctl", overlay.actionType]);
                    overlay.visible = false;
                }
            }
        }
    }
}
