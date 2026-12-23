import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Page {
    id: page
    title: "Screen"
    subtitle: "Arrange your monitors, pick resolution and scale, and set the brightness."

    property string selectedId: ""
    readonly property var sel: Displays.byId(selectedId)
        || Displays.outputs.find(o => o.enabled) || Displays.outputs[0] || null
    // Where monitors sit right after a drag, until sway reports the new layout.
    property var preview: null
    Connections {
        target: Displays
        function onOutputsChanged() { page.preview = null }
    }
    onVisibleChanged: if (visible) Displays.refresh()
    Component.onCompleted: Displays.refresh()

    readonly property var rotations: [
        { key: "normal", label: "Normal" }, { key: "90", label: "90°" },
        { key: "180", label: "180°" }, { key: "270", label: "270°" }
    ]

    // ---- Keep or go back after a risky change ----
    SettingsCard {
        visible: Displays.revertTo !== null
        title: "Keep these display settings?"
        SettingsItem {
            title: "Going back in " + Displays.countdown + " s"
            description: "If the picture is wrong, just wait: the old settings come back by themselves."
            Pill { icon: "󰑓"; text: "Revert"; onClicked: Displays.revert() }
            Pill { icon: "\uf00c"; text: "Keep"; onClicked: Displays.keep() }
        }
    }

    // ---- Arrangement ----
    SettingsCard {
        title: "Arrangement"

        Text {
            Layout.fillWidth: true
            text: Displays.enabledOutputs.length > 1
                ? "Drag the monitors to match your desk. Workspaces follow them from left to right: the leftmost monitor has workspace 1."
                : "Plug in another monitor to arrange it here. Workspaces follow the monitors from left to right."
            color: Theme.onSurfaceVariantColor
            wrapMode: Text.Wrap
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
        }

        Rectangle {
            id: canvas
            Layout.fillWidth: true
            implicitHeight: 280
            radius: Style.r(12)
            color: Theme.surface

            // Monitors as shown: their logical rects, with any preview applied.
            readonly property var rects: Displays.enabledOutputs.map(o => {
                const p = page.preview && page.preview[o.id];
                return { id: o.id, x: p ? p.x : o.x, y: p ? p.y : o.y, w: o.w, h: o.h };
            })
            readonly property var bounds: {
                if (rects.length === 0) return { x: 0, y: 0, w: 1, h: 1 };
                const x0 = Math.min(...rects.map(r => r.x)), y0 = Math.min(...rects.map(r => r.y));
                const x1 = Math.max(...rects.map(r => r.x + r.w)), y1 = Math.max(...rects.map(r => r.y + r.h));
                return { x: x0, y: y0, w: x1 - x0, h: y1 - y0 };
            }
            // Leave room around the monitors so one can be dragged to any side.
            readonly property real fit: Math.min((width - 80) / (bounds.w * 1.6), (height - 40) / (bounds.h * 1.6), 0.12)
            readonly property real ox: (width - bounds.w * fit) / 2
            readonly property real oy: (height - bounds.h * fit) / 2

            Repeater {
                model: canvas.rects

                Rectangle {
                    id: mon
                    required property var modelData
                    readonly property var out: Displays.byId(modelData.id)
                    readonly property bool selected: page.sel && page.sel.id === modelData.id
                    property real dx: 0
                    property real dy: 0
                    property bool dragging: false

                    x: canvas.ox + (modelData.x - canvas.bounds.x) * canvas.fit + dx
                    y: canvas.oy + (modelData.y - canvas.bounds.y) * canvas.fit + dy
                    width: modelData.w * canvas.fit
                    height: modelData.h * canvas.fit
                    z: dragging ? 10 : selected ? 1 : 0
                    radius: Style.r(8)
                    color: selected ? Qt.alpha(Theme.primary, 0.25) : Theme.surfaceHigh
                    border.width: 2
                    border.color: selected ? Theme.primary : Theme.outline
                    opacity: dragging ? 0.85 : 1
                    Behavior on x { enabled: !mon.dragging; NumberAnimation { duration: Style.d(200); easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: !mon.dragging; NumberAnimation { duration: Style.d(200); easing.type: Easing.OutCubic } }

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 12
                        spacing: 2
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Displays.workspaceOf(mon.modelData.id) || ""
                            color: mon.selected ? Theme.primary : Theme.onSurfaceColor
                            font.family: Fonts.family; font.pointSize: 20 * Fonts.scale; font.weight: Fonts.boldWeight
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: mon.out ? (mon.out.builtin ? "Built-in" : mon.out.label) : ""
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: Theme.onSurfaceVariantColor
                            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8 * Fonts.scale
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: mon.out ? mon.out.name : ""
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: Theme.onSurfaceVariantColor
                            opacity: 0.7
                            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 7.5 * Fonts.scale
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: mon.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        // Keep the drag: otherwise the page scrolls and takes the mouse away.
                        preventStealing: true
                        property point start
                        onPressed: ev => { start = mapToItem(canvas, ev.x, ev.y); page.selectedId = mon.modelData.id; }
                        onPositionChanged: ev => {
                            if (!pressed) return;
                            const p = mapToItem(canvas, ev.x, ev.y);
                            if (!mon.dragging && Math.hypot(p.x - start.x, p.y - start.y) < 5) return;
                            mon.dragging = true;
                            page.interactive = false;
                            mon.dx = p.x - start.x;
                            mon.dy = p.y - start.y;
                        }
                        onCanceled: { mon.dragging = false; mon.dx = 0; mon.dy = 0; page.interactive = true; }
                        onReleased: {
                            page.interactive = true;
                            if (!mon.dragging) return;
                            const r = canvas.rects.map(x => Object.assign({}, x));
                            const me = r.find(x => x.id === mon.modelData.id);
                            me.x += mon.dx / canvas.fit;
                            me.y += mon.dy / canvas.fit;
                            const others = r.filter(x => x !== me).sort((a, b) => a.x - b.x || a.y - b.y);
                            const packed = Displays.pack(r, others.length ? others[0].id : me.id);
                            const pos = {};
                            for (const x of packed) pos[x.id] = { x: Math.round(x.x), y: Math.round(x.y) };
                            page.preview = pos;
                            mon.dragging = false;
                            mon.dx = 0; mon.dy = 0;
                            Displays.arrange(pos);
                        }
                    }
                }
            }
        }

        // Monitors that are plugged in but turned off can be picked here.
        Flow {
            Layout.fillWidth: true
            spacing: 8
            visible: Displays.outputs.length > 1
            Repeater {
                model: Displays.outputs
                Pill {
                    required property var modelData
                    icon: modelData.builtin ? "󰌢" : "󰍹"
                    text: (modelData.builtin ? "Built-in" : modelData.label) + (modelData.enabled ? "" : " (off)")
                    textColor: page.sel && page.sel.id === modelData.id ? Theme.primary : Theme.onSurfaceColor
                    onClicked: page.selectedId = modelData.id
                }
            }
        }
    }

    // ---- The selected monitor ----
    SettingsCard {
        visible: page.sel !== null
        title: page.sel ? (page.sel.builtin ? "Built-in display" : page.sel.label) : ""

        SettingsItem {
            title: "Use this monitor"
            description: page.sel && page.sel.enabled && Displays.enabledOutputs.length === 1
                ? "The only monitor that is on can't be turned off."
                : page.sel ? page.sel.name : ""
            ToggleSwitch {
                checked: page.sel ? page.sel.enabled : false
                enabled: page.sel && !(page.sel.enabled && Displays.enabledOutputs.length === 1)
                opacity: enabled ? 1 : 0.5
                onToggled: Displays.configure(page.sel.id, { enabled: !page.sel.enabled })
            }
        }

        SettingsItem {
            visible: page.sel && page.sel.enabled
            title: "Resolution"
            Dropdown {
                readonly property var sizes: {
                    if (!page.sel) return [];
                    const seen = {}, out = [];
                    for (const m of page.sel.modes.slice().sort((a, b) => b.width * b.height - a.width * a.height)) {
                        const k = m.width + "x" + m.height;
                        if (seen[k]) continue;
                        seen[k] = true;
                        out.push({ key: k, label: m.width + " × " + m.height });
                    }
                    return out;
                }
                model: sizes
                currentKey: page.sel ? page.sel.mode.width + "x" + page.sel.mode.height : ""
                onSelected: key => {
                    const [w, h] = key.split("x").map(Number);
                    const best = page.sel.modes.filter(m => m.width === w && m.height === h)
                        .sort((a, b) => b.refresh - a.refresh)[0];
                    if (best) Displays.configure(page.sel.id, { mode: best });
                }
            }
        }

        SettingsItem {
            visible: page.sel && page.sel.enabled
            title: "Refresh rate"
            Dropdown {
                model: page.sel ? page.sel.modes
                    .filter(m => m.width === page.sel.mode.width && m.height === page.sel.mode.height)
                    .sort((a, b) => b.refresh - a.refresh)
                    .map(m => ({ key: String(m.refresh), label: (m.refresh / 1000).toFixed(2).replace(/\.?0+$/, "") + " Hz" }))
                    : []
                currentKey: page.sel ? String(page.sel.mode.refresh) : ""
                onSelected: key => {
                    const m = page.sel.modes.find(x => String(x.refresh) === key
                        && x.width === page.sel.mode.width && x.height === page.sel.mode.height);
                    if (m) Displays.configure(page.sel.id, { mode: m });
                }
            }
        }

        SettingsItem {
            visible: page.sel && page.sel.enabled
            title: "Scale"
            description: "Makes everything on this monitor bigger or smaller."
            Dropdown {
                readonly property var values: {
                    const v = [1, 1.25, 1.5, 1.75, 2, 2.5, 3];
                    if (page.sel && !v.includes(page.sel.scale)) v.push(page.sel.scale);
                    return v.sort((a, b) => a - b);
                }
                model: values.map(v => ({ key: String(v), label: Math.round(v * 100) + "%" }))
                currentKey: page.sel ? String(page.sel.scale) : ""
                onSelected: key => Displays.configure(page.sel.id, { scale: Number(key) })
            }
        }

        SettingsItem {
            visible: page.sel && page.sel.enabled
            title: "Rotation"
            SegmentedControl {
                Layout.preferredWidth: 300
                model: page.rotations
                currentKey: page.sel ? page.sel.transform : "normal"
                onSelected: key => Displays.configure(page.sel.id, { transform: key })
            }
        }

        SettingsItem {
            visible: page.sel && page.sel.enabled
            title: "Adaptive sync"
            description: "Lets games and video set the refresh rate (VRR / FreeSync). Can flicker on some screens."
            ToggleSwitch {
                checked: page.sel ? page.sel.adaptiveSync : false
                onToggled: Displays.configure(page.sel.id, { adaptiveSync: !page.sel.adaptiveSync })
            }
        }
    }

    // ---- Brightness ----
    SettingsCard {
        visible: Displays.outputs.some(o => o.builtin && o.enabled)
        title: "Brightness"
        SliderItem {
            title: "Built-in display"
            description: "External monitors are set with their own buttons."
            from: 1; to: 100; stepSize: 1
            value: SystemState.briVal
            format: v => Math.round(v) + "%"
            onValueSet: v => { SystemState.setBrightness(v); SystemState.briVal = Math.round(v); }
        }
    }
}
