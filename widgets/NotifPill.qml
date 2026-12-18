import QtQuick
import qs.config
import qs.services

// Bell that opens the notification center. Shows how many arrived since it was
// last opened; crossed out while do-not-disturb is on. Right click toggles do-not-disturb.
Pill {
    id: pill
    visible: Settings.notifEnabled
    icon: Settings.notifDnd ? "" : ""
    iconColor: Settings.notifDnd ? Theme.onSurfaceVariantColor : Theme.primary
    text: Notifs.unread > 0 ? Notifs.unread.toString() : ""
    tooltipText: Settings.notifDnd ? "Do not disturb is on" : ""
    onClicked: Popups.toggle("notifications", pill)
    onRightClicked: Settings.notifDnd = !Settings.notifDnd
}
