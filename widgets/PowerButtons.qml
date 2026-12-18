import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services

RowLayout {
    id: root
    spacing: 20

    Pill { icon: "󰒲"; onClicked: Quickshell.execDetached(["loginctl", "suspend"]) }
    Pill { icon: "󰜉"; onClicked: Popups.askPower("reboot") }
    Pill { icon: ""; iconColor: Theme.danger; onClicked: Popups.askPower("poweroff") }
}
