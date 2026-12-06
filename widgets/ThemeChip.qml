import QtQuick
import qs.config

Pill {
    required property string themeName
    readonly property bool selected: Settings.themeName === themeName
    text: themeName
    color: selected ? Theme.primary : Theme.surfaceContainer
    textColor: selected ? Theme.onPrimaryColor : Theme.onSurfaceColor
    onClicked: Settings.themeName = themeName
}
