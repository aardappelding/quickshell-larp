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

    readonly property color background: current.background
    readonly property color surface: current.surface
    // Cards, pills and fields: pushed a little further from the surface for contrast.
    readonly property color surfaceContainer: mix(current.surfaceContainer, current.onSurface, 0.06)
    // Controls inside cards (dropdowns, chips, sliders) and hover backgrounds in menus.
    readonly property color surfaceHigh: mix(current.surface, current.onSurface, 0.16)
    // Darker than the surface: the settings sidebar.
    readonly property color surfaceDim: mix(current.surface, "#000000", 0.4)
    // Window and popup borders.
    readonly property color outline: mix(current.surface, current.onSurface, 0.2)
    // Hover background for buttons on the segmented and solid bar.
    readonly property color hoverFill: mix(current.surface, current.primary, 0.24)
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
