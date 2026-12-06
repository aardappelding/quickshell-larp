import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

BarPopup {
    id: popup
    name: "quicksettings"
    side: "right"
    closeButton: false
    popupWidth: 380
    popupHeight: 420
    onVisibleChanged: if (!visible) confirmOverlay.visible = false

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 15

        RowLayout {
            spacing: 15; Layout.fillWidth: true
            WifiTile { Layout.fillWidth: true }
            BluetoothTile { Layout.fillWidth: true }
        }

        BrightnessSlider {}
        VolumeSlider {}

        RowLayout {
            Layout.alignment: Qt.AlignHCenter; spacing: 15
            Pill { icon: ""; text: "Media"; onClicked: Popups.toggle("mediaplayer") }
            Pill { icon: ""; text: "Theme"; onClicked: Popups.toggle("themeswitcher") }
            Pill { icon: ""; text: "Settings"; onClicked: Popups.toggle("settings") }
        }

        Item { Layout.fillHeight: true }

        PowerButtons {
            Layout.fillWidth: true; Layout.alignment: Qt.AlignHCenter
            onConfirm: (type, name) => confirmOverlay.ask(type, name)
        }
    }

    ConfirmOverlay { id: confirmOverlay; anchors.fill: parent }
}
