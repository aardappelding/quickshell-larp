import QtQuick
import qs.config
import qs.services

Pill { icon: ""; text: SystemState.memStr + "%"; visible: Settings.showMemory; onClicked: Popups.close() }
