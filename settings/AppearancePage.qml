import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

Page {
    title: "Appearance"
    subtitle: "Fonts, shapes, spacing and motion."

    readonly property var fontModel: Fonts.installed.map(f => ({ key: f, label: f }))
    readonly property var weightNames: ({ 100: "Thin", 200: "Extra light", 300: "Light", 400: "Regular",
                                          500: "Medium", 600: "Semi bold", 700: "Bold", 800: "Extra bold", 900: "Black" })

    SettingsCard {
        title: "Fonts"

        SettingsItem {
            title: "Font"
            description: "Used in the bar, popups and settings."
            Dropdown {
                model: fontModel
                previewFonts: true
                maxTextWidth: 200
                currentKey: Fonts.family
                onSelected: key => Fonts.set("family", key)
            }
        }
        SettingsItem {
            title: "Lock screen font"
            description: "Used for the clock and login on the lock screen."
            Dropdown {
                model: fontModel
                previewFonts: true
                maxTextWidth: 200
                currentKey: Fonts.lockFamily
                onSelected: key => Fonts.set("lockFamily", key)
            }
        }
        SliderItem {
            title: "Font weight"
            description: "Thickness of normal text. Bold text stays heavier."
            from: 100; to: 900; stepSize: 100
            value: Fonts.weight
            format: v => weightNames[Math.round(v)] || Math.round(v)
            onValueSet: v => Fonts.set("weight", Math.round(v))
        }
        SliderItem {
            title: "Font size"
            description: "Scales all text and the popups that hold it."
            from: 0.8; to: 1.4; stepSize: 0.05
            live: false
            value: Fonts.scale
            format: v => Math.round(v * 100) + "%"
            onValueSet: v => Fonts.set("scale", Math.round(v * 100) / 100)
        }
    }

    SettingsCard {
        title: "Shape and spacing"

        SliderItem {
            title: "Rounding"
            description: "Corner rounding of pills, cards and windows."
            from: 0; to: 2; stepSize: 0.05
            value: Settings.rounding
            format: v => Math.round(v * 100) + "%"
            onValueSet: v => Settings.rounding = v
        }
        SliderItem {
            title: "Background opacity"
            description: "How see-through the bar, popups and this window are."
            from: 0.3; to: 1; stepSize: 0.05
            value: Settings.panelOpacity
            format: v => Math.round(v * 100) + "%"
            onValueSet: v => Settings.panelOpacity = v
        }
        SliderItem {
            title: "Outer margin"
            description: "Gap between the bar, popups and the screen edges."
            from: 0; to: 40; stepSize: 1
            value: Settings.outerMargin
            format: v => Math.round(v) + " px"
            onValueSet: v => Settings.outerMargin = Math.round(v)
        }
        SliderItem {
            title: "Spacing"
            description: "Space between bar modules, cards and popup sections."
            from: 0.5; to: 2; stepSize: 0.05
            value: Settings.spacing
            format: v => Math.round(v * 100) + "%"
            onValueSet: v => Settings.spacing = v
        }
    }

    SettingsCard {
        title: "Motion"

        SettingsItem {
            title: "Animations"
            description: "Turn off to open and close everything instantly."
            ToggleSwitch { checked: Settings.animations; onToggled: Settings.animations = !Settings.animations }
        }
        SettingsItem {
            title: "Dynamic island"
            description: "Popups and the app launcher grow out of the bar item that opens them, like a phone's dynamic island."
            opacity: Settings.animations ? 1 : 0.5
            ToggleSwitch { checked: Settings.dynamicIsland; onToggled: Settings.dynamicIsland = !Settings.dynamicIsland }
        }
        SliderItem {
            title: "Animation speed"
            description: "Higher is faster."
            opacity: Settings.animations ? 1 : 0.5
            sliderEnabled: Settings.animations
            from: 0.25; to: 3; stepSize: 0.25
            value: Settings.animSpeed
            format: v => v.toFixed(2).replace(/0$/, "") + "×"
            onValueSet: v => Settings.animSpeed = v
        }
    }

    SettingsCard {
        title: "Reset"
        SettingsItem {
            title: "Restore defaults"
            description: "Put fonts, shape, spacing and motion back to how they were."
            Pill {
                icon: "󰑓"
                text: "Reset"
                onClicked: {
                    Fonts.set("family", "Fira Code"); Fonts.set("lockFamily", "Red Hat Display");
                    Fonts.set("weight", 400); Fonts.set("scale", 1.0);
                    Settings.rounding = 1; Settings.panelOpacity = 1; Settings.outerMargin = 10;
                    Settings.spacing = 1; Settings.animations = true; Settings.animSpeed = 1; Settings.dynamicIsland = true;
                }
            }
        }
    }
}
