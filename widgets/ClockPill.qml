import QtQuick
import qs.config
import qs.services

Pill {
    id: pill
    icon: ""
    text: SystemState.timeStr
    onClicked: Popups.toggle("calendar", pill)
}
