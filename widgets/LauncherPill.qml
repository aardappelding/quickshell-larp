import QtQuick
import qs.config
import qs.services

// Void logo: opens the settings window.
Pill { icon: ""; iconColor: Theme.primary; tooltipText: "Settings"; onClicked: Popups.toggleSettings() }
