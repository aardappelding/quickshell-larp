import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Page {
    id: page
    title: "Wallpaper & Theme"
    subtitle: "Pick a wallpaper and the colours of the shell."

    onVisibleChanged: if (visible) Wallpapers.refresh()

    SettingsCard {
        title: "Colours"

        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: Object.keys(Theme.presets).concat(["Wallpaper"])
                ThemeChip { required property string modelData; themeName: modelData }
            }
        }

        Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: Settings.themeName === "Wallpaper"
                ? (Wallpapers.error !== "" ? Wallpapers.error : "Colours are generated from the wallpaper with matugen.")
                : "Preset colour scheme."
            color: Settings.themeName === "Wallpaper" && Wallpapers.error !== "" ? Theme.danger : Theme.onSurfaceVariantColor
            wrapMode: Text.Wrap
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
        }
    }

    SettingsCard {
        title: "Wallpaper"

        SettingsItem {
            title: "Fill mode"
            description: "How the image fits the screen."
            Dropdown {
                model: [
                    { key: "fill", label: "Fill" },
                    { key: "fit", label: "Fit" },
                    { key: "stretch", label: "Stretch" },
                    { key: "center", label: "Center" }
                ]
                currentKey: Settings.wallpaperMode
                onSelected: (key) => { Settings.wallpaperMode = key; Wallpapers.apply(); }
            }
        }

        Text {
            text: "Folder: " + Settings.wallpaperDir
            textFormat: Text.PlainText
            color: Theme.onSurfaceVariantColor
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: 0; rowSpacing: 0

            Repeater {
                model: Wallpapers.files
                WallpaperThumb {
                    required property string modelData
                    path: modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 130
                }
            }
        }

        Text {
            visible: Wallpapers.files.length === 0
            text: "No images in " + Settings.wallpaperDir
            textFormat: Text.PlainText
            color: Theme.onSurfaceVariantColor
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: Qt.application.font.pointSize * Fonts.scale
        }
    }
}
