import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Page {
    id: page
    title: "Audio"
    subtitle: "Output and input devices, volume per app."

    readonly property var sink: Audio.sinks.find(s => s.name === Audio.defaultSink) || null
    readonly property var source: Audio.sources.find(s => s.name === Audio.defaultSource) || null

    component VolumeRow: RowLayout {
        id: vr
        property int value: 0
        property bool muted: false
        signal moved(real v)
        signal muteClicked()
        Layout.fillWidth: true
        spacing: 10

        Text {
            text: vr.muted ? "󰖁" : "󰕾"
            color: vr.muted ? Theme.danger : Theme.onSurfaceColor
            font.family: Fonts.iconFamily; font.pointSize: 13 * Fonts.scale
            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: vr.muteClicked() }
        }
        ThemedSlider {
            id: slider
            Layout.fillWidth: true
            from: 0; to: 100
            Binding { target: slider; property: "value"; value: vr.value; when: !slider.pressed }
            onMoved: vr.moved(value)
        }
        Text {
            Layout.preferredWidth: 42
            horizontalAlignment: Text.AlignRight
            text: Math.round(slider.value) + "%"
            textFormat: Text.PlainText
            color: Theme.onSurfaceVariantColor
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
        }
    }

    SettingsCard {
        title: "Output"

        SettingsItem {
            title: "Device"
            description: "Where sound plays."
            Dropdown {
                Layout.maximumWidth: 330
                model: Audio.sinks.map(s => ({ key: s.name, label: s.description }))
                currentKey: Audio.defaultSink
                onSelected: (key) => Audio.setDefaultSink(key)
            }
        }
        VolumeRow {
            visible: !!page.sink
            value: page.sink ? page.sink.volume : 0
            muted: page.sink ? page.sink.muted : false
            onMoved: (v) => Audio.setSinkVolume(page.sink.name, v)
            onMuteClicked: Audio.toggleSinkMute(page.sink.name)
        }
    }

    SettingsCard {
        title: "Input"

        SettingsItem {
            title: "Device"
            description: "Microphone used by apps."
            Dropdown {
                Layout.maximumWidth: 330
                model: Audio.sources.map(s => ({ key: s.name, label: s.description }))
                currentKey: Audio.defaultSource
                onSelected: (key) => Audio.setDefaultSource(key)
            }
        }
        VolumeRow {
            visible: !!page.source
            value: page.source ? page.source.volume : 0
            muted: page.source ? page.source.muted : false
            onMoved: (v) => Audio.setSourceVolume(page.source.name, v)
            onMuteClicked: Audio.toggleSourceMute(page.source.name)
        }
    }

    SettingsCard {
        title: "Applications"

        Text {
            visible: Audio.streams.length === 0
            text: "No apps are playing sound."
            color: Theme.onSurfaceVariantColor
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
        }

        Repeater {
            model: Audio.streams
            ColumnLayout {
                id: stream
                required property var modelData
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: stream.modelData.app + (stream.modelData.title ? " · " + stream.modelData.title : "")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
                }
                VolumeRow {
                    value: stream.modelData.volume
                    muted: stream.modelData.muted
                    onMoved: (v) => Audio.setStreamVolume(stream.modelData.index, v)
                    onMuteClicked: Audio.toggleStreamMute(stream.modelData.index)
                }
            }
        }
    }
}
