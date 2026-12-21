import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Page {
    id: page
    title: "Keyboard"
    subtitle: "Layouts, special keys and key repeat."

    onVisibleChanged: if (visible) Inputs.refresh()
    Component.onCompleted: Inputs.refresh()

    readonly property var list: { Settings.inputs; Inputs.devices; Inputs.layouts; return Inputs.layoutList(); }
    function num(key, fallback) {
        const v = Number(Inputs.value("keyboard", key));
        return isNaN(v) ? fallback : v;
    }

    // ---- Layouts ----
    SettingsCard {
        title: "Layouts"

        Repeater {
            model: page.list

            SettingsItem {
                id: row
                required property var modelData
                required property int index
                title: Inputs.layoutLabel(modelData.layout)
                description: page.list.length > 1 ? (index === 0 ? "Used at start" : "Layout " + (index + 1)) : ""

                Dropdown {
                    readonly property var options: [{ key: "", label: "Default" }]
                        .concat(Inputs.variants[row.modelData.layout] || [])
                    visible: options.length > 1
                    maxTextWidth: 200
                    model: options
                    currentKey: row.modelData.variant
                    onSelected: key => {
                        const l = page.list.slice();
                        l[row.index] = { layout: row.modelData.layout, variant: key };
                        Inputs.setLayouts(l);
                    }
                }
                Pill {
                    visible: row.index > 0
                    flat: true
                    icon: "\uf062"
                    tooltipText: "Move up"
                    onClicked: {
                        const l = page.list.slice();
                        const t = l[row.index - 1]; l[row.index - 1] = l[row.index]; l[row.index] = t;
                        Inputs.setLayouts(l);
                    }
                }
                Pill {
                    visible: page.list.length > 1
                    flat: true
                    icon: "\uf1f8"
                    tooltipText: "Remove"
                    onClicked: Inputs.setLayouts(page.list.filter((x, i) => i !== row.index))
                }
            }
        }

        SettingsItem {
            title: "Add a layout"
            Dropdown {
                text: "Choose…"
                searchable: true
                maxTextWidth: 200
                model: Inputs.layouts
                onSelected: key => Inputs.setLayouts(page.list.concat([{ layout: key, variant: "" }]))
            }
        }

        SettingsItem {
            visible: page.list.length > 1
            title: "Switch layouts with"
            description: "Check Settings > Shortcuts so the keys are not taken."
            Dropdown {
                model: [
                    { key: "", label: "Nothing" },
                    { key: "grp:alt_shift_toggle", label: "Alt + Shift" },
                    { key: "grp:ctrl_shift_toggle", label: "Ctrl + Shift" },
                    { key: "grp:win_space_toggle", label: "Super + Space" },
                    { key: "grp:ctrl_space_toggle", label: "Ctrl + Space" },
                    { key: "grp:caps_toggle", label: "Caps Lock" }
                ]
                currentKey: { Settings.inputs; return Inputs.option("grp"); }
                onSelected: key => Inputs.setOption("grp", key)
            }
        }
    }

    // ---- Special keys ----
    SettingsCard {
        title: "Special keys"

        SettingsItem {
            title: "Caps Lock"
            Dropdown {
                model: [
                    { key: "", label: "Caps Lock" },
                    { key: "caps:escape", label: "Escape" },
                    { key: "caps:swapescape", label: "Swap with Escape" },
                    { key: "ctrl:nocaps", label: "Ctrl" },
                    { key: "ctrl:swapcaps", label: "Swap with left Ctrl" },
                    { key: "caps:backspace", label: "Backspace" },
                    { key: "caps:none", label: "Off" }
                ]
                currentKey: { Settings.inputs; return Inputs.option("caps") || Inputs.option("ctrl"); }
                onSelected: key => {
                    // Caps options live in two xkb groups; clear both.
                    Inputs.setOption("ctrl", "");
                    Inputs.setOption("caps", "");
                    if (key) Inputs.setOption(key.split(":")[0], key);
                }
            }
        }
        SettingsItem {
            title: "Compose key"
            description: "Press it, then two keys, to type characters like é, ñ or €."
            Dropdown {
                model: [
                    { key: "", label: "None" },
                    { key: "compose:ralt", label: "Right Alt" },
                    { key: "compose:rctrl", label: "Right Ctrl" },
                    { key: "compose:menu", label: "Menu" },
                    { key: "compose:rwin", label: "Right Super" },
                    { key: "compose:prsc", label: "Print Screen" }
                ]
                currentKey: { Settings.inputs; return Inputs.option("compose"); }
                onSelected: key => Inputs.setOption("compose", key)
            }
        }
        SettingsItem {
            title: "Num Lock on at start"
            ToggleSwitch {
                checked: { Settings.inputs; return Inputs.value("keyboard", "xkb_numlock") === "enabled"; }
                onToggled: Inputs.set("keyboard", "xkb_numlock", checked ? "disabled" : "enabled")
            }
        }
    }

    // ---- Typing ----
    SettingsCard {
        title: "Key repeat"

        SliderItem {
            title: "Delay"
            description: "How long to hold a key before it repeats."
            from: 150; to: 1000; stepSize: 25
            live: false
            value: { Settings.inputs; Inputs.devices; return page.num("repeat_delay", 600); }
            format: v => Math.round(v) + " ms"
            onValueSet: v => Inputs.set("keyboard", "repeat_delay", Math.round(v))
        }
        SliderItem {
            title: "Speed"
            description: "Characters per second while a key is held."
            from: 5; to: 80; stepSize: 1
            live: false
            value: { Settings.inputs; Inputs.devices; return page.num("repeat_rate", 25); }
            format: v => Math.round(v) + "/s"
            onValueSet: v => Inputs.set("keyboard", "repeat_rate", Math.round(v))
        }
        SettingsItem {
            title: "Try it"
            TextField {
                Layout.preferredWidth: 260
                placeholder: "Type here to test"
            }
        }
    }

    SettingsCard {
        title: "Reset"
        SettingsItem {
            title: "Restore keyboard settings"
            description: "Back to what your sway config says. Sway reloads to apply it."
            Pill {
                icon: "󰑓"; text: "Reset"
                enabled: Inputs.isChanged("keyboard")
                opacity: enabled ? 1 : 0.5
                onClicked: Inputs.reset(["keyboard"])
            }
        }
    }
}
