import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

BarPopup {
    name: "themeswitcher"
    popupWidth: 640
    popupHeight: 480
    onVisibleChanged: if (visible) Wallpapers.refresh()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12

        Text { text: "Colours"; color: Theme.onSurfaceColor; font.family: "Fira Code"; font.bold: true; font.pointSize: 13 }

        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: Object.keys(Theme.presets).concat(["Wallpaper"])
                ThemeChip { required property string modelData; themeName: modelData }
            }
        }

        Text {
            visible: Settings.themeName === "Wallpaper" && Wallpapers.error !== ""
            text: Wallpapers.error
            Layout.fillWidth: true; wrapMode: Text.Wrap
            color: Theme.danger; font.family: "Fira Code"
        }

        Text { text: "Wallpapers"; color: Theme.onSurfaceColor; font.family: "Fira Code"; font.bold: true; font.pointSize: 13 }

        GridView {
            id: grid
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            cellWidth: width / 3; cellHeight: 120
            model: Wallpapers.files
            delegate: WallpaperThumb {
                required property string modelData
                path: modelData
                width: grid.cellWidth; height: grid.cellHeight
            }

            Text {
                anchors.centerIn: parent
                visible: grid.count === 0
                text: "No images in " + Settings.wallpaperDir
                color: Theme.onSurfaceVariantColor; font.family: "Fira Code"
            }
        }
    }
}
