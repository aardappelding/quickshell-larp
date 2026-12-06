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
    readonly property color surfaceContainer: current.surfaceContainer
    readonly property color primary: current.primary
    readonly property color onPrimaryColor: current.onPrimary
    readonly property color onSurfaceColor: current.onSurface
    readonly property color onSurfaceVariantColor: current.onSurfaceVariant
    readonly property color danger: "#ff5555"
}
