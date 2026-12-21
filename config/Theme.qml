pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    // "Ocean" is your original colour scheme.
    readonly property var presets: ({
        "Ocean":      { background: "#0f1417", surface: "#0f1417", surfaceContainer: "#1b2023", primary: "#8ad0ef", onPrimary: "#003545", onSurface: "#dfe3e6", onSurfaceVariant: "#c0c8cd" },
        "Catppuccin": { background: "#1e1e2e", surface: "#1e1e2e", surfaceContainer: "#313244", primary: "#cba6f7", onPrimary: "#1e1e2e", onSurface: "#cdd6f4", onSurfaceVariant: "#a6adc8" },
        "Gruvbox":    { background: "#1d2021", surface: "#1d2021", surfaceContainer: "#3c3836", primary: "#fabd2f", onPrimary: "#282828", onSurface: "#ebdbb2", onSurfaceVariant: "#bdae93" },
        "Nord":       { background: "#2e3440", surface: "#2e3440", surfaceContainer: "#3b4252", primary: "#88c0d0", onPrimary: "#2e3440", onSurface: "#eceff4", onSurfaceVariant: "#d8dee9" },
        "Rose Pine":  { background: "#191724", surface: "#191724", surfaceContainer: "#26233a", primary: "#ebbcba", onPrimary: "#191724", onSurface: "#e0def4", onSurfaceVariant: "#908caa" }
    })

    // "Wallpaper" uses colours matugen generates from the selected image.
    readonly property var current: (Settings.themeName === "Wallpaper" && Settings.wallpaperPalette)
        ? Settings.wallpaperPalette
        : (presets[Settings.themeName] || presets["Ocean"])

    // matugen's own backgrounds are nearly black and almost grey. For the
    // "Wallpaper" theme they are rebuilt from the accent's hue at a lightness and
    // saturation like the presets (Nord: 22% light, 16% saturated), so the shell
    // picks up the wallpaper's colour instead of looking brown-black.
    readonly property bool fromWallpaper: Settings.themeName === "Wallpaper" && Settings.wallpaperPalette
    readonly property real tintHue: Qt.color(current.primary).hslHue
    readonly property real tintSat: tintHue < 0 ? 0
        : Math.max(0.14, Math.min(0.3, Qt.color(current.primary).hslSaturation * 0.35))
    function tone(lightness) { return Qt.hsla(Math.max(0, tintHue), tintSat, lightness, 1) }

    readonly property color baseSurface: fromWallpaper ? tone(0.17) : current.surface
    readonly property color baseContainer: fromWallpaper ? tone(0.22) : current.surfaceContainer

    readonly property color background: fromWallpaper ? baseSurface : current.background
    readonly property color surface: baseSurface
    // Cards, pills and fields: pushed a little further from the surface for contrast.
    readonly property color surfaceContainer: mix(baseContainer, current.onSurface, 0.06)
    // Controls inside cards (dropdowns, chips, sliders) and hover backgrounds in menus.
    readonly property color surfaceHigh: mix(baseSurface, current.onSurface, 0.16)
    // Darker than the surface: the settings sidebar.
    readonly property color surfaceDim: mix(baseSurface, "#000000", 0.4)
    // Window and popup borders.
    readonly property color outline: mix(baseSurface, current.onSurface, 0.2)
    // Hover background for buttons on the segmented and solid bar.
    readonly property color hoverFill: mix(baseSurface, current.primary, 0.24)
    readonly property color primary: current.primary
    readonly property color onPrimaryColor: current.onPrimary
    readonly property color onSurfaceColor: current.onSurface
    readonly property color onSurfaceVariantColor: current.onSurfaceVariant
    readonly property color danger: "#ff5555"

    function mix(a, b, t) {
        const c1 = Qt.color(a), c2 = Qt.color(b);
        return Qt.rgba(c1.r + (c2.r - c1.r) * t, c1.g + (c2.g - c1.g) * t, c1.b + (c2.b - c1.b) * t, 1);
    }
}
