pragma Singleton
import QtQuick
import Quickshell

// Shape, spacing and motion, set in Settings > Appearance.
//   r(n)  a corner radius scaled by the rounding slider
//   d(n)  an animation length scaled by the speed slider (0 when turned off)
//   s(n)  a gap scaled by the spacing slider
Singleton {
    readonly property real rounding: Math.max(0, Math.min(2, Settings.rounding))
    readonly property real panelOpacity: Math.max(0.3, Math.min(1, Settings.panelOpacity))
    readonly property int margin: Math.max(0, Math.min(60, Settings.outerMargin))
    readonly property real spacing: Math.max(0.3, Math.min(2.5, Settings.spacing))
    readonly property real anim: Settings.animations ? 1 / Math.max(0.25, Math.min(4, Settings.animSpeed)) : 0

    // Blur behind the bar, popups, settings and notifications only while they
    // are see-through. Blurring full-screen layers costs the compositor a lot
    // on every redraw, for nothing when they are opaque anyway.
    readonly property bool blur: panelOpacity < 0.999
    readonly property var blurLayers: ["quickshell-bar", "quickshell-popup", "quickshell-settings", "quickshell-notifications", "quickshell-launcher"]
    function applyBlur() {
        for (const ns of blurLayers)
            // One quoted string: swaymsg joins its arguments, and a bare ";" would
            // split the effects into separate sway commands.
            Quickshell.execDetached(["swaymsg", 'layer_effects "' + ns + '" "'
                + (blur ? "blur enable; blur_ignore_transparent enable" : "blur disable") + '"']);
    }
    onBlurChanged: applyBlur()
    Component.onCompleted: applyBlur()

    function r(n) { return n * rounding; }
    function d(n) { return Math.round(n * anim); }
    function s(n) { return Math.round(n * spacing); }
    // Panel background, see-through by the opacity slider.
    function panel(c) { return Qt.rgba(c.r, c.g, c.b, c.a * panelOpacity); }
}
