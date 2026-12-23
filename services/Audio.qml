pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Audio devices and app streams through pactl (works on PulseAudio and
// pipewire-pulse).
Singleton {
    id: root

    property var sinks: []       // [{ name, description, volume, muted }]
    property var sources: []
    property var streams: []     // [{ index, app, title, volume, muted }]
    property string defaultSink: ""
    property string defaultSource: ""

    function vol(v) {
        if (!v) return 0;
        const ch = Object.values(v)[0];
        return ch ? parseInt(ch.value_percent) || 0 : 0;
    }

    function refresh() { if (!reader.running) reader.running = true }
    function pactl(args) { Quickshell.execDetached(["pactl"].concat(args)) }

    function setDefaultSink(name) { pactl(["set-default-sink", name]) }
    function setDefaultSource(name) { pactl(["set-default-source", name]) }
    Latest { id: volumeSetter }
    function setSinkVolume(name, v) { volumeSetter.send(["pactl", "set-sink-volume", name, Math.round(v) + "%"]) }
    function setSourceVolume(name, v) { volumeSetter.send(["pactl", "set-source-volume", name, Math.round(v) + "%"]) }
    function toggleSinkMute(name) { pactl(["set-sink-mute", name, "toggle"]) }
    function toggleSourceMute(name) { pactl(["set-source-mute", name, "toggle"]) }
    function setStreamVolume(index, v) { volumeSetter.send(["pactl", "set-sink-input-volume", String(index), Math.round(v) + "%"]) }
    function toggleStreamMute(index) { pactl(["set-sink-input-mute", String(index), "toggle"]) }

    Process {
        id: reader
        command: ["sh", "-c", "LC_ALL=C; export LC_ALL; pactl -f json list sinks; echo; pactl -f json list sources; echo; "
                  + "pactl -f json list sink-inputs; echo; pactl get-default-sink; pactl get-default-source"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n");
                try {
                    const sinks = JSON.parse(lines[0]);
                    const sources = JSON.parse(lines[1]);
                    const inputs = JSON.parse(lines[2]);
                    root.defaultSink = (lines[3] || "").trim();
                    root.defaultSource = (lines[4] || "").trim();
                    root.sinks = sinks.map(s => ({ name: s.name, description: s.description, volume: root.vol(s.volume), muted: s.mute }));
                    root.sources = sources
                        .filter(s => !s.name.endsWith(".monitor"))
                        .map(s => ({ name: s.name, description: s.description, volume: root.vol(s.volume), muted: s.mute }));
                    root.streams = inputs.map(i => ({
                        index: i.index,
                        app: i.properties["application.name"] || "Unknown",
                        title: i.properties["media.name"] || "",
                        volume: root.vol(i.volume),
                        muted: i.mute
                    }));
                } catch (e) {
                    console.warn("Audio: could not read pactl output", e);
                }
            }
        }
    }

    // Refresh on audio events.
    Process {
        id: events
        command: ["env", "LC_ALL=C", "pactl", "subscribe"]
        running: true
        stdout: SplitParser { onRead: line => { if (!line.includes("client")) debounce.restart() } }
        onExited: restartEvents.start()
    }
    Timer { id: restartEvents; interval: 3000; onTriggered: events.running = true }
    Timer { id: debounce; interval: 120; onTriggered: root.refresh() }
    Component.onCompleted: refresh()
}
