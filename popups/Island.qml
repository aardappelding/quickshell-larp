import QtQuick
import Quickshell
import qs.config
import qs.services

// Dynamic island: a popup that grows out of the bar item that opened it.
//   pills     the pill (or the clock/bell pill) stretches to the popup's width
//             and the popup hangs from it
//   segments  the same with the segment the item sits in
//   solid     the popup hangs from the bar's bottom edge
// The bar draws the item and the popup as one shape (IslandShape.qml) and
// hides the item's own background meanwhile (Popups.attachFor()).
//
// Fill this over the whole popup window and put the content in `slot`, which
// sits in the body. Call prepare() before opening, then animate p.
Item {
    id: root
    anchors.fill: parent

    required property var bar
    property int popupWidth: 300
    property int popupHeight: 300
    property bool centered: false     // centre on the screen instead of under the item
    property real p: 0                // 0 = folded into the bar item, 1 = open (may overshoot)
    readonly property real pc: Math.max(0, Math.min(1, p))
    // Set by the popup while it is open or opening, so the island stays out
    // from the first frame of a hand-over, before p has moved.
    property bool opening: false
    readonly property bool active: visible && (opening || p > 0.001)

    // Set by prepare()
    property string mode: "pills"
    property rect att: Qt.rect(0, 0, 0, 0)  // what it hangs from: the pill, the segment or the bar
    property real itemRadius: 0
    property real originCenter: 0
    property var attachItem: null
    property int segment: -1

    readonly property bool pills: mode === "pills"
    readonly property real seam: att.y + att.height             // where the body starts
    readonly property real edgeMin: pills ? Style.margin * 2 : 0

    function prepare(originItem, attachItem) {
        mode = Settings.barStyle === "segments" || Settings.barStyle === "solid" ? Settings.barStyle : "pills";
        const o = Popups.rectOf(originItem);
        originCenter = o.x + o.width / 2;
        segment = -1;
        if (mode === "pills") {
            const a = attachItem || originItem;
            root.attachItem = a;
            att = Popups.rectOf(a);
            itemRadius = a.radius || 0;
        } else if (mode === "segments") {
            root.attachItem = null;
            const segs = Popups.segments;
            let i = segs.findIndex(s => originCenter >= s.x0 && originCenter <= s.x1);
            if (i < 0) i = 1;
            segment = i;
            // The segment's off-screen top (and outer edge) keep those corners hidden.
            att = Qt.rect(segs[i].x0, -bar.radius, segs[i].x1 - segs[i].x0, bar.barHeight + bar.radius);
            itemRadius = bar.radius;
        } else {
            root.attachItem = null;
            att = Qt.rect(0, 0, width, bar.barHeight);
            itemRadius = 0;
        }
    }

    function lerp(a, b, t) { return a + (b - a) * t; }
    function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }

    // ---- Geometry ----
    // Where the body starts growing from: the item itself, or, when this
    // popup takes over from another one, wherever that one had got to.
    property real fromX: 0
    property real fromW: 0
    property real fromH: 0
    function resetFrom() { fromX = sx0; fromW = sw; fromH = 0; }

    readonly property real tw: popupWidth
    readonly property real tx0: {
        let x = centered ? (width - tw) / 2 : clamp(originCenter - tw / 2, edgeMin, width - tw - edgeMin);
        // Line up with the item's edges when close, instead of a sliver of curve.
        if (Math.abs(x - att.x) < 14) x = att.x;
        if (Math.abs(x + tw - (att.x + att.width)) < 14) x = att.x + att.width - tw;
        return x;
    }
    readonly property real sw: Math.min(att.width, tw)
    readonly property real sx0: clamp(tx0 + tw / 2 - sw / 2, att.x, att.x + att.width - sw)
    // Where it grows to: the popup's place, or, while closing, wherever it was
    // when the close began (see beginClose()).
    property bool rebased: false
    property real toX: 0
    property real toW: 0
    property real toH: 0
    readonly property real goalX: rebased ? toX : tx0
    readonly property real goalW: rebased ? toW : tw
    readonly property real goalH: rebased ? toH : popupHeight

    readonly property real bw: Math.max(0, lerp(fromW, goalW, pc))
    readonly property real bx0: lerp(fromX, goalX, pc)
    readonly property real bx1: bx0 + bw
    readonly property real bh: Math.max(0, lerp(fromH, goalH, p))

    // Opening: fresh from the bar item, or (re-opened while closing) on from
    // wherever it is now.
    function beginOpen() {
        if (p <= 0.001) { p = 0; rebased = false; resetFrom(); return; }
        const x = bx0, w = bw, h = bh;
        rebased = false;
        fromX = x; fromW = w; fromH = h;
        p = 0;
    }
    // Closing: always fold back into the bar item, even when it grew out of
    // another popup that it took over from. p runs 1 -> 0 from where it is now.
    function beginClose() {
        const x = bx0, w = bw, h = bh;
        toX = x; toW = w; toH = h;
        rebased = true;
        resetFrom();
        p = 1;
    }
    readonly property real cornerR: Math.min(Style.r(20), bh / 2, bw / 2)

    // The outline the bar draws (IslandShape.qml): the bar item, stretched
    // sideways to the body's width where the body is wider, and the body
    // hanging from it. Where the body is narrower, curved inner corners join
    // the two. Solid bar: the body hangs straight from the bar's bottom edge.
    readonly property bool solid: mode === "solid"
    readonly property real fmax: Style.r(14)
    readonly property real gapL: solid ? 0 : Math.max(0, bx0 - att.x)
    readonly property real gapR: solid ? 0 : Math.max(0, att.x + att.width - bx1)
    readonly property real fl: solid ? (bx0 <= 0.5 ? 0 : Math.min(fmax, bh)) : Math.min(fmax, gapL, bh)
    readonly property real fr: solid ? (bx1 >= width - 0.5 ? 0 : Math.min(fmax, bh)) : Math.min(fmax, gapR, bh)
    readonly property real shapeTop: solid ? seam : att.y
    readonly property real shapeLeft: solid ? bx0 - fl : Math.min(att.x, bx0)
    readonly property real shapeRight: solid ? bx1 + fr : Math.max(att.x + att.width, bx1)
    readonly property real topR: solid ? 0 : Math.min(itemRadius, (shapeRight - shapeLeft) / 2)
    readonly property real itemRL: solid ? 0 : Math.min(itemRadius, Math.max(0, gapL - fl))
    readonly property real itemRR: solid ? 0 : Math.min(itemRadius, Math.max(0, gapR - fr))

    // For the solid bar's bottom line, which leaves a gap where the island hangs.
    readonly property var attachInfo: ({ x0: shapeLeft, x1: shapeRight })

    // While it is out, the bar draws it (bar/Bar.qml, IslandShape.qml) in
    // the same layer as the bar itself, so the two blur and blend as one
    // surface. This window only holds the content and takes the clicks.
    onActiveChanged: {
        if (active) { if (Popups.islands.indexOf(root) < 0) Popups.islands = Popups.islands.concat([root]); }
        else Popups.islands = Popups.islands.filter(i => i !== root);
    }
    Component.onCompleted: Popups.allIslands = Popups.allIslands.concat([root])
    Component.onDestruction: {
        Popups.islands = Popups.islands.filter(i => i !== root);
        Popups.allIslands = Popups.allIslands.filter(i => i !== root);
    }

    // Another island hanging from the same bar item hands over its progress
    // and snaps shut, so two translucent shapes never stack.
    signal snapClosed()
    function takeOver() {
        const key = i => i.mode + ":" + (i.mode === "pills" ? String(i.attachItem) : i.mode === "segments" ? i.segment : "");
        const prev = Popups.islands.find(i => i !== root && key(i) === key(root));
        if (!prev) return false;
        // Grow on from where the other one is, instead of jumping.
        fromX = prev.bx0; fromW = prev.bw; fromH = prev.bh;
        p = 0;
        prev.snapClosed();
        return true;
    }

    // The body's area: clicks inside don't close, and the content sits here,
    // clipped to the shape, so nothing shows outside it while it grows or shrinks.
    Item {
        id: body
        x: root.bx0; y: root.seam
        width: root.bw; height: root.bh
        clip: true
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        // Where the popup's content goes (the popup reparents it here). It
        // stays in its final place and the growing shape uncovers it.
        Item {
            id: holder
            x: Math.round(root.tx0 - root.bx0)
            y: 0
            width: root.popupWidth
            height: root.popupHeight
            opacity: root.rebased ? Math.max(0, Math.min(1, (root.p - 0.35) / 0.35))
                                  : Math.max(0, Math.min(1, (root.p - 0.3) / 0.4))
        }
    }
    readonly property alias bodyItem: body
    readonly property alias slot: holder
}
