pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Every MPRIS player: browsers (YouTube, SoundCloud, ...), Spotify, mpv, Audacious, etc.
Singleton {
    id: root

    // playerctld only mirrors other players, so hide it.
    readonly property var players: Mpris.players.values.filter(p => !p.dbusName.includes("playerctld"))
    property var selected: null   // picked by hand in the popup
    property var lastPlayed: null

    readonly property var active: {
        if (selected && players.includes(selected)) return selected;
        const playing = players.find(p => p.isPlaying);
        if (playing) return playing;
        if (lastPlayed && players.includes(lastPlayed)) return lastPlayed;
        return players.length > 0 ? players[0] : null;
    }

    // A player that starts playing takes over from a manual pick.
    Instantiator {
        model: Mpris.players
        delegate: Connections {
            required property var modelData
            target: modelData
            function onPlaybackStateChanged() {
                if (modelData.isPlaying && !modelData.dbusName.includes("playerctld")) {
                    root.lastPlayed = modelData;
                    root.selected = null;
                }
            }
        }
    }

    function playPause() { if (active && active.canTogglePlaying) active.togglePlaying() }
    function next() { if (active && active.canGoNext) active.next() }
    function previous() { if (active && active.canGoPrevious) active.previous() }
}
