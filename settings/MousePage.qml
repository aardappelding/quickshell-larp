import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Page {
    id: page
    title: "Mouse & touchpad"
    subtitle: "Pointer speed, scrolling, tapping and the cursor."

    onVisibleChanged: if (visible) Inputs.refresh()
    Component.onCompleted: Inputs.refresh()

    function on(type, key) { return Inputs.value(type, key) === "enabled"; }
    function flip(type, key) { Inputs.set(type, key, on(type, key) ? "disabled" : "enabled"); }
    function num(type, key, fallback) {
        const v = Number(Inputs.value(type, key));
        return isNaN(v) ? fallback : v;
    }

    readonly property var accelModel: [
        { key: "adaptive", label: "Adaptive" }, { key: "flat", label: "Flat" }
    ]

    // ---- Touchpad ----
    SettingsCard {
        visible: Inputs.hasTouchpad
        title: "Touchpad"

        SliderItem {
            title: "Pointer speed"
            from: -1; to: 1; stepSize: 0.1
            live: false
            value: page.num("touchpad", "accel_speed", 0)
            format: v => (v > 0 ? "+" : "") + v.toFixed(1)
            onValueSet: v => Inputs.set("touchpad", "accel_speed", v.toFixed(2))
        }
        SettingsItem {
            title: "Acceleration"
            description: "Adaptive moves further when you move faster. Flat keeps it the same."
            SegmentedControl {
                Layout.preferredWidth: 220
                model: page.accelModel
                currentKey: Inputs.value("touchpad", "accel_profile") || "adaptive"
                onSelected: key => Inputs.set("touchpad", "accel_profile", key)
            }
        }
        SettingsItem {
            title: "Tap to click"
            description: "One finger clicks, two fingers right-click, three fingers middle-click."
            ToggleSwitch { checked: page.on("touchpad", "tap"); onToggled: page.flip("touchpad", "tap") }
        }
        SettingsItem {
            title: "Tap and drag"
            description: "Tap, then keep the finger down to drag."
            opacity: page.on("touchpad", "tap") ? 1 : 0.5
            ToggleSwitch { checked: page.on("touchpad", "tap_drag"); onToggled: page.flip("touchpad", "tap_drag") }
        }
        SettingsItem {
            title: "Natural scrolling"
            description: "Content follows your fingers, like on a phone."
            ToggleSwitch { checked: page.on("touchpad", "natural_scroll"); onToggled: page.flip("touchpad", "natural_scroll") }
        }
        SettingsItem {
            title: "Disable while typing"
            description: "Ignores the touchpad for a moment after a key press."
            ToggleSwitch { checked: page.on("touchpad", "dwt"); onToggled: page.flip("touchpad", "dwt") }
        }
        SettingsItem {
            title: "Scrolling"
            SegmentedControl {
                Layout.preferredWidth: 260
                model: [{ key: "two_finger", label: "Two fingers" }, { key: "edge", label: "Edge" }, { key: "none", label: "Off" }]
                currentKey: Inputs.value("touchpad", "scroll_method") || "two_finger"
                onSelected: key => Inputs.set("touchpad", "scroll_method", key)
            }
        }
        SliderItem {
            title: "Scroll speed"
            from: 0.25; to: 3; stepSize: 0.25
            live: false
            value: page.num("touchpad", "scroll_factor", 1)
            format: v => v.toFixed(2).replace(/0$/, "") + "×"
            onValueSet: v => Inputs.set("touchpad", "scroll_factor", v.toFixed(2))
        }
        SettingsItem {
            title: "Right click"
            description: "Click the bottom right corner, or click with two fingers."
            SegmentedControl {
                Layout.preferredWidth: 260
                model: [{ key: "button_areas", label: "Corner" }, { key: "clickfinger", label: "Two fingers" }]
                currentKey: Inputs.value("touchpad", "click_method") || "button_areas"
                onSelected: key => Inputs.set("touchpad", "click_method", key)
            }
        }
    }

    // ---- Mouse and TrackPoint ----
    SettingsCard {
        visible: Inputs.hasPointer
        title: "Mouse & TrackPoint"

        Text {
            Layout.fillWidth: true
            text: Inputs.pointerNames.join(" · ")
            textFormat: Text.PlainText
            color: Theme.onSurfaceVariantColor
            wrapMode: Text.Wrap
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
        }
        SliderItem {
            title: "Pointer speed"
            from: -1; to: 1; stepSize: 0.1
            live: false
            value: page.num("pointer", "accel_speed", 0)
            format: v => (v > 0 ? "+" : "") + v.toFixed(1)
            onValueSet: v => Inputs.set("pointer", "accel_speed", v.toFixed(2))
        }
        SettingsItem {
            title: "Acceleration"
            description: "Flat is what most gamers use."
            SegmentedControl {
                Layout.preferredWidth: 220
                model: page.accelModel
                currentKey: Inputs.value("pointer", "accel_profile") || "adaptive"
                onSelected: key => Inputs.set("pointer", "accel_profile", key)
            }
        }
        SettingsItem {
            title: "Natural scrolling"
            ToggleSwitch { checked: page.on("pointer", "natural_scroll"); onToggled: page.flip("pointer", "natural_scroll") }
        }
        SliderItem {
            title: "Scroll speed"
            from: 0.25; to: 3; stepSize: 0.25
            live: false
            value: page.num("pointer", "scroll_factor", 1)
            format: v => v.toFixed(2).replace(/0$/, "") + "×"
            onValueSet: v => Inputs.set("pointer", "scroll_factor", v.toFixed(2))
        }
        SettingsItem {
            title: "Left-handed"
            description: "Swaps the left and right buttons."
            ToggleSwitch { checked: page.on("pointer", "left_handed"); onToggled: page.flip("pointer", "left_handed") }
        }
        SettingsItem {
            title: "Middle click by pressing both buttons"
            ToggleSwitch { checked: page.on("pointer", "middle_emulation"); onToggled: page.flip("pointer", "middle_emulation") }
        }
    }

    // ---- Cursor ----
    SettingsCard {
        title: "Cursor"

        SettingsItem {
            title: "Cursor theme"
            description: "Apps opened from now on use it."
            Dropdown {
                model: Inputs.cursorThemes.map(t => ({ key: t, label: t }))
                currentKey: Inputs.value("cursor", "theme")
                onSelected: key => Inputs.set("cursor", "theme", key)
            }
        }
        SettingsItem {
            title: "Cursor size"
            SegmentedControl {
                Layout.preferredWidth: 260
                model: [16, 24, 32, 48, 64].map(s => ({ key: String(s), label: String(s) }))
                currentKey: String(Inputs.value("cursor", "size"))
                onSelected: key => Inputs.set("cursor", "size", Number(key))
            }
        }
    }

    SettingsCard {
        title: "Reset"
        SettingsItem {
            title: "Restore mouse, touchpad and cursor"
            description: "Back to what your sway config says. Sway reloads to apply it."
            Pill {
                icon: "󰑓"; text: "Reset"
                opacity: enabled ? 1 : 0.5
                enabled: Inputs.isChanged("touchpad") || Inputs.isChanged("pointer") || Inputs.isChanged("cursor")
                onClicked: Inputs.reset(["touchpad", "pointer", "cursor"])
            }
        }
    }
}
