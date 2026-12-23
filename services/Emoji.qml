pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Emoji for the launcher: groups, search and the recently used ones.
// The names and keywords in emoji.json (Unicode CLDR, English) come from GTK's
// emoji chooser: gresource extract libgtk-4.so.1 /org/gtk/libgtk/emoji/en.data
Singleton {
    id: root

    // [{ char, name, words, group }], only the ones the font can draw.
    readonly property var all: family === "" ? [] : everything.filter(e => drawable(e.char))
    property var everything: []
    readonly property var recent: Settings.emojiRecent.map(c => all.find(e => e.char === c)).filter(e => e)
    // Groups with an example as their button.
    readonly property var groups: [
        { name: "Recent", icon: "" },
        { name: "Smileys", icon: "😀" },
        { name: "People", icon: "👋" },
        { name: "Animals & nature", icon: "🐻" },
        { name: "Food & drink", icon: "🍔" },
        { name: "Travel & places", icon: "🚗" },
        { name: "Activities", icon: "🎉" },
        { name: "Objects", icon: "💡" },
        { name: "Symbols", icon: "💯" },
        { name: "Flags", icon: "🏁" }
    ]

    // Qt can't draw every colour font (SVG ones like EmojiOne stay empty), so
    // look for one it can: Noto, or the one that comes with Firefox or Thunderbird.
    readonly property string family: font.status === FontLoader.Ready ? font.name : ""
    property bool fontChecked: false
    property var ranges: []          // [[first, last]] code points in the font
    FontLoader { id: font }
    FontMetrics { id: metrics; font.family: root.family; font.pixelSize: 40 }
    Process {
        running: true
        command: ["sh", "-c", 'f=$(fc-list ":family=Noto Color Emoji" file | head -n1); f=${f%: }; f=${f%:}\n'
            + 'for f in "$f" /usr/lib/firefox/fonts/TwemojiMozilla.ttf /usr/lib/thunderbird/fonts/TwemojiMozilla.ttf; do\n'
            + '[ -f "$f" ] && { echo "$f"; fc-query --format "%{charset}\\n" "$f" | head -n1; exit; }; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n");
                if (lines.length === 2) {
                    root.ranges = lines[1].split(" ").map(r => r.split("-").map(h => parseInt(h, 16))).map(r => [r[0], r[r.length - 1]]);
                    font.source = "file://" + lines[0];
                }
                root.fontChecked = true;
            }
        }
    }
    function drawable(text) {
        for (const ch of text) {
            const c = ch.codePointAt(0);
            // Joiners and flag tags are not drawn themselves.
            if (c === 0x200d || c === 0xfe0f || c >= 0xe0000) continue;
            if (!ranges.some(r => c >= r[0] && c <= r[1])) return false;
        }
        // A combination the font doesn't know falls apart into two or more pictures.
        // (Qt can't join about 165 of them with Firefox's font; e.g. the keycaps and man shrugging.)
        return metrics.advanceWidth(text) < metrics.advanceWidth("😀") * 1.5;
    }

    FileView {
        path: Quickshell.shellPath("services/emoji.json")
        onLoaded: {
            const data = JSON.parse(text()), out = [];
            for (const g in data)
                for (const e of data[g]) out.push({ char: e[0], name: e[1], words: e[2], group: g });
            root.everything = out;
        }
    }

    function isEmoji(text) { return !!text && text.length < 20 && all.some(e => e.char === text); }
    function inGroup(name) { return name === "Recent" ? recent : all.filter(e => e.group === name); }

    // How well `e` matches one word (lower case); 0 = no match.
    function score(e, w) {
        const names = e.name.toLowerCase().split(/[^\w]+/);
        if (names.includes(w)) return 50;
        if (e.words.toLowerCase().split(" ").includes(w)) return 35;
        if (names.some(n => n.startsWith(w))) return 30;
        if ((" " + e.words.toLowerCase()).includes(" " + w)) return 15;
        return w.length > 2 && e.name.toLowerCase().includes(w) ? 5 : 0;
    }
    // Every typed word has to match; equal matches keep the usual emoji order.
    function search(query) {
        const q = query.trim().toLowerCase(), words = q.split(/\s+/);
        const out = [];
        all.forEach((e, i) => {
            let s = e.name.toLowerCase() === q ? 200 : 0;
            for (const w of words) {
                const n = score(e, w);
                if (n === 0 && e.char !== q) return;
                s += n;
            }
            if (Settings.emojiRecent.includes(e.char)) s += 10;
            out.push({ e: e, s: s, i: i });
        });
        return out.sort((a, b) => b.s - a.s || a.i - b.i).map(x => x.e);
    }

    function copy(e) {
        Quickshell.execDetached(["wl-copy", e.char]);
        Settings.emojiRecent = [e.char].concat(Settings.emojiRecent.filter(c => c !== e.char)).slice(0, 40);
    }
    function forget(e) { Settings.emojiRecent = Settings.emojiRecent.filter(c => c !== e.char); }
}
