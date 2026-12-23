.pragma library

// What the settings search can find: page, setting title (as shown), extra words.
// A title that matches a SettingsItem or SettingsCard on the page is scrolled to.
var pages = {
    network: "Network", bluetooth: "Bluetooth", audio: "Audio",
    screen: "Screen", mouse: "Mouse & touchpad", keyboard: "Keyboard", bar: "Bar",
    appearance: "Appearance", wallpaper: "Wallpaper & Theme", notifications: "Notifications",
    lock: "Lock screen", shortcuts: "Shortcuts", profile: "Profile", about: "About"
};

var entries = [
    { page: "network", title: "Wi-Fi", words: "wifi wireless internet" },
    { page: "network", title: "Enabled", words: "wifi on off radio airplane" },
    { page: "network", title: "Available networks", words: "wifi scan join connect password ssid" },
    { page: "network", title: "Connection details", words: "ip address gateway dns" },
    { page: "network", title: "VPN connections", words: "vpn wireguard tunnel connect ipsec public key" },
    { page: "network", title: "Import a profile", words: "vpn wireguard conf file add" },
    { page: "network", title: "Make a new profile", words: "vpn wireguard ipsec ikev2 l2tp strongswan create new add" },
    { page: "network", title: "Advanced", words: "static ip nm-connection-editor networkmanager" },

    { page: "bluetooth", title: "Adapter", words: "bluetooth" },
    { page: "bluetooth", title: "Enabled", words: "bluetooth on off" },
    { page: "bluetooth", title: "Search for devices", words: "bluetooth pair discover scan" },
    { page: "bluetooth", title: "Devices", words: "bluetooth pair connect forget headphones" },

    { page: "audio", title: "Output", words: "speaker headphones sound volume device sink" },
    { page: "audio", title: "Input", words: "microphone mic recording device source" },
    { page: "audio", title: "Applications", words: "app volume mixer per app" },

    { page: "screen", title: "Arrangement", words: "monitors displays arrange position drag workspaces multiple external" },
    { page: "screen", title: "Use this monitor", words: "display enable disable turn off monitor" },
    { page: "screen", title: "Resolution", words: "display monitor size pixels mode" },
    { page: "screen", title: "Refresh rate", words: "display monitor hz fps mode" },
    { page: "screen", title: "Scale", words: "display hidpi zoom bigger smaller dpi" },
    { page: "screen", title: "Rotation", words: "display rotate portrait transform" },
    { page: "screen", title: "Adaptive sync", words: "vrr freesync gsync display" },
    { page: "screen", title: "Brightness", words: "display backlight dim" },

    { page: "mouse", title: "Touchpad", words: "trackpad" },
    { page: "mouse", title: "Pointer speed", words: "mouse touchpad sensitivity acceleration" },
    { page: "mouse", title: "Acceleration", words: "mouse touchpad flat adaptive" },
    { page: "mouse", title: "Tap to click", words: "touchpad tapping" },
    { page: "mouse", title: "Tap and drag", words: "touchpad" },
    { page: "mouse", title: "Natural scrolling", words: "touchpad mouse reverse invert scroll direction" },
    { page: "mouse", title: "Disable while typing", words: "touchpad dwt palm" },
    { page: "mouse", title: "Scrolling", words: "touchpad two fingers edge" },
    { page: "mouse", title: "Scroll speed", words: "mouse touchpad wheel" },
    { page: "mouse", title: "Right click", words: "touchpad click method corner fingers" },
    { page: "mouse", title: "Mouse & TrackPoint", words: "mouse trackpoint pointer" },
    { page: "mouse", title: "Left-handed", words: "mouse swap buttons" },
    { page: "mouse", title: "Middle click by pressing both buttons", words: "mouse emulation" },
    { page: "mouse", title: "Cursor theme", words: "pointer arrow" },
    { page: "mouse", title: "Cursor size", words: "pointer arrow bigger" },

    { page: "keyboard", title: "Layouts", words: "keyboard language xkb qwerty azerty dvorak" },
    { page: "keyboard", title: "Add a layout", words: "keyboard language" },
    { page: "keyboard", title: "Switch layouts with", words: "keyboard language toggle" },
    { page: "keyboard", title: "Caps Lock", words: "keyboard escape ctrl remap" },
    { page: "keyboard", title: "Compose key", words: "keyboard accents special characters" },
    { page: "keyboard", title: "Num Lock on at start", words: "keyboard numpad numlock" },
    { page: "keyboard", title: "Key repeat", words: "keyboard delay rate speed" },

    { page: "bar", title: "Bar style", words: "pills segments solid look" },
    { page: "bar", title: "CPU usage", words: "processor load module" },
    { page: "bar", title: "Temperature", words: "cpu heat module" },
    { page: "bar", title: "Memory", words: "ram module" },
    { page: "bar", title: "Media", words: "music playing module" },
    { page: "bar", title: "Battery", words: "power charge module" },
    { page: "bar", title: "Show date", words: "clock calendar" },
    { page: "bar", title: "Time format", words: "clock 12 24 hour am pm" },
    { page: "bar", title: "Number of workspaces", words: "workspaces count" },

    { page: "appearance", title: "Font", words: "typeface text family" },
    { page: "appearance", title: "Lock screen font", words: "typeface clock login" },
    { page: "appearance", title: "Font weight", words: "bold thin thickness text" },
    { page: "appearance", title: "Font size", words: "text scale zoom bigger smaller" },
    { page: "appearance", title: "Rounding", words: "corners radius round" },
    { page: "appearance", title: "Background opacity", words: "transparency translucent see-through blur" },
    { page: "appearance", title: "Outer margin", words: "gap edge padding" },
    { page: "appearance", title: "Spacing", words: "gap padding" },
    { page: "appearance", title: "Animations", words: "motion instant" },
    { page: "appearance", title: "Dynamic island", words: "popup animation motion" },
    { page: "appearance", title: "Animation speed", words: "motion fast slow" },
    { page: "appearance", title: "Restore defaults", words: "reset appearance" },

    { page: "wallpaper", title: "Colours", words: "colors theme scheme preset matugen dark" },
    { page: "wallpaper", title: "Wallpaper", words: "background image picture" },
    { page: "wallpaper", title: "Fill mode", words: "wallpaper fit stretch center" },

    { page: "notifications", title: "Enabled", words: "notifications daemon on off" },
    { page: "notifications", title: "Do not disturb", words: "dnd silence quiet mute" },
    { page: "notifications", title: "Position", words: "notifications corner place" },
    { page: "notifications", title: "Test notifications", words: "send try" },
    { page: "notifications", title: "Apps", words: "notifications per app block allow" },

    { page: "lock", title: "Preview", words: "lock screen" },
    { page: "lock", title: "Lock before sleep", words: "lock suspend lid close automatic" },
    { page: "lock", title: "Lock when idle", words: "lock timeout inactive minutes automatic" },
    { page: "lock", title: "Clock style", words: "lock large stacked analog minimal" },
    { page: "lock", title: "Clock position", words: "lock left center top bottom" },
    { page: "lock", title: "Time format", words: "lock clock 12 24 hour am pm" },
    { page: "lock", title: "Login position", words: "lock password field" },
    { page: "lock", title: "Try it", words: "lock now" },

    { page: "profile", title: "Profile picture", words: "avatar face photo user" },
    { page: "profile", title: "Quick pick", words: "avatar wallpaper picture" },
    { page: "profile", title: "Fingerprints", words: "fprintd reader finger unlock biometric" },

    { page: "shortcuts", title: "Restore all shortcuts", words: "reset keys keybindings" },

    { page: "about", title: "Machine", words: "hardware device cpu gpu memory disk kernel uptime hostname" },
    { page: "about", title: "Software", words: "version compositor sway quickshell shell theme" }
];

// Ranked matches for a query: every word must appear; title hits rank first.
function search(query, shortcuts) {
    var q = query.trim().toLowerCase();
    if (q === "") return [];
    var words = q.split(/\s+/);
    var all = entries.slice();
    for (var key in pages) all.push({ page: key, title: pages[key], words: "", isPage: true });
    for (var j = 0; j < shortcuts.length; j++)
        all.push({ page: "shortcuts", title: shortcuts[j].label, words: "shortcut keybinding key " + shortcuts[j].group });

    var out = [];
    for (var k = 0; k < all.length; k++) {
        var e = all[k];
        var title = e.title.toLowerCase();
        var hay = title + " " + pages[e.page].toLowerCase() + " " + e.words;
        var ok = true;
        for (var w = 0; w < words.length; w++) if (hay.indexOf(words[w]) < 0) { ok = false; break; }
        if (!ok) continue;
        var score = title.indexOf(q) === 0 ? 0 : title.indexOf(q) >= 0 ? 1 : 2;
        if (e.isPage) score -= 0.5;
        out.push({ page: e.page, title: e.title, pageName: pages[e.page], isPage: !!e.isPage, score: score });
    }
    out.sort(function (a, b) { return a.score - b.score || a.title.localeCompare(b.title); });
    return out.slice(0, 40);
}
