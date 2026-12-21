import QtQuick
import qs.config
import qs.services

Pill {
    id: pill
    icon: ""
    onClicked: Popups.toggle("quicksettings", pill)
    Component.onCompleted: Popups.register("quicksettings", pill)
    Component.onDestruction: Popups.unregister(pill)
}
