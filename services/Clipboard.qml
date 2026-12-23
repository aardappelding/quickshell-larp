pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history through cliphist. While the shell runs it keeps two
// wl-paste watchers going that store every copied text and image.
// Images get a preview file in ~/.cache/quickshell/clipboard/, which goes when the image
// leaves the history.
Singleton {
    id: root

    property bool available: false
    // [{ line, id, text, isImage, thumb }] newest first
    property var entries: []
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/quickshell/clipboard"

    function refresh() { if (available && !lister.running) lister.running = true; }

    function copy(entry) {
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "sh", entry.line]);
    }
    function remove(entry) {
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist delete', "sh", entry.line]);
        if (entry.isImage) Quickshell.execDetached(["rm", "-f", "--", entry.thumb]);
        entries = entries.filter(e => e !== entry);
    }
    function clear() {
        Quickshell.execDetached(["cliphist", "wipe"]);
        entries = [];
        runThumbs();
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v cliphist >/dev/null && command -v wl-paste >/dev/null"]
        onExited: code => { root.available = code === 0; root.refresh(); }
    }

    // Store everything that gets copied.
    Process {
        running: root.available
        command: ["wl-paste", "--type", "text", "--watch", "cliphist", "store"]
    }
    Process {
        running: root.available
        command: ["wl-paste", "--type", "image", "--watch", "cliphist", "store"]
    }

    Process {
        id: lister
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    if (line === "") continue;
                    const tab = line.indexOf("\t");
                    const id = tab > 0 ? line.slice(0, tab) : line;
                    const preview = tab > 0 ? line.slice(tab + 1) : "";
                    const img = preview.match(/^\[\[ binary data .* (png|jpe?g|webp|bmp|gif) (\d+)x(\d+) \]\]$/);
                    out.push({ line: line, id: id, text: preview, isImage: !!img,
                               size: img ? img[2] + "×" + img[3] : "",
                               thumb: img ? root.cacheDir + "/" + id + "." + img[1] : "" });
                    if (out.length >= 200) break;
                }
                root.entries = out;
                root.runThumbs();
            }
        }
    }

    // Write the image previews that don't exist yet, and delete those of images that are
    // no longer in the list. A preview gets its name when it is complete: a half one would stay.
    function runThumbs() { thumbs.running = false; thumbs.running = true; }
    Process {
        id: thumbs
        command: ["sh", "-c",
            'mkdir -p "$1" && cd "$1" || exit; shift; keep=" "; for l in "$@"; do id=${l%%\t*}; case "$l" in *"binary data"*png*) e=png;; *jpeg*|*jpg*) e=jpg;; *webp*) e=webp;; *bmp*) e=bmp;; *gif*) e=gif;; *) continue;; esac; f="$id.$e"; keep="$keep$f "; [ -s "$f" ] || { printf "%s" "$l" | cliphist decode > .new && mv .new "$f"; }; done; '
            + 'for f in *.png *.jpg *.webp *.bmp *.gif; do case "$keep" in *" $f "*) ;; *) rm -f -- "$f";; esac; done',
            "sh", root.cacheDir].concat(root.entries.filter(e => e.isImage).map(e => e.line))
        onExited: root.thumbsVersion++
    }
    property int thumbsVersion: 0
}
