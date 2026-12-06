import QtQuick
import qs.config
import qs.services

Pill { icon: ""; text: SystemState.tempStr + "°C"; visible: Settings.showTemp; onClicked: Popups.close() }
