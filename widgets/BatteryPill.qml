import QtQuick
import qs.config
import qs.services

Pill {
    visible: Settings.showBattery
    icon: SystemState.getBatIcon(SystemState.batVal, SystemState.batState)
    tooltipText: SystemState.batVal + "%" + (SystemState.batState === "Charging" ? " (Charging)" : "")
    onClicked: Popups.close()
}
