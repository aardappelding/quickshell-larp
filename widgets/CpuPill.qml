import QtQuick
import qs.config
import qs.services

Pill { icon: ""; text: SystemState.cpuStr + "%"; visible: Settings.showCpu; onClicked: Popups.close() }
