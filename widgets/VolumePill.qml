import QtQuick
import qs.config
import qs.services

Pill {
    icon: SystemState.getVolIcon(SystemState.volVal, SystemState.isMuted)
    iconColor: SystemState.isMuted ? Theme.danger : Theme.onSurfaceColor
    onClicked: Popups.close()
}
