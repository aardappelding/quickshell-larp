import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config

RowLayout {
    id: root
    signal confirm(string actionType, string actionName)
    spacing: 20

    Pill { icon: "󰒲"; onClicked: Quickshell.execDetached(["loginctl", "suspend"]) }
    Pill { icon: "󰜉"; onClicked: root.confirm("reboot", "Reboot") }
    Pill { icon: ""; iconColor: Theme.danger; onClicked: root.confirm("poweroff", "Power Off") }
}
