import QtQuick
import qs.config
import qs.services

Pill {
    id: pill
    readonly property string title: Media.active ? (Media.active.trackTitle || Media.active.identity) : ""
    visible: Settings.showMedia && Media.active !== null
    icon: ""
    text: title.length > 22 ? title.slice(0, 21) + "…" : title
    onClicked: Popups.toggle("mediaplayer", pill)
    Component.onCompleted: Popups.register("mediaplayer", pill)
    Component.onDestruction: Popups.unregister(pill)
}
