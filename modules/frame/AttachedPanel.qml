import QtQuick
import qs.config

// One surface attached to a frame edge: a panel, popout, toast stack or the
// OSD. It draws the surface background in the frame colour (square on the
// frame side, rounded on the free side), the two concave fillets where it
// meets the frame, the open/close motion, and loads the module's content.
//
// The item fills the whole overlay so it can work in screen coordinates; only
// `hitArea` (the visible surface) takes input. The module's content decides
// the surface size through its implicitWidth/implicitHeight.
//
// `standalone` is the same surface without the frame: used for toasts and the
// OSD over a fullscreen window, in a small window of their own (see
// FullscreenSurface). It is a rigid rounded card in the frame colour, no
// fillets, that slides in from the screen edge to the place where the
// attached surface would end up.
FocusScope {
    id: root

    anchors.fill: parent

    // Frame edge the surface grows from: "top", "bottom", "left", "right", or
    // "topRight" (the corner: hangs from the bar, merges into the right edge).
    required property string edge
    // Placement along the edge: "center", "start", "end", or "anchor" (centred
    // on anchorPos, clamped to the screen). Ignored for "topRight".
    property string align: "center"
    // Centre along the edge for align "anchor", in screen px.
    property real anchorPos: 0
    // Height of the bar on this screen.
    required property int barHeight

    // Whether the surface should be shown. The host binds this.
    property bool open: false
    // "grow": the shape grows from the edge, content fades in after (panels).
    // "slide": content moves with the shape's leading edge (toasts, OSD).
    property string motion: "grow"
    property int openDuration: Theme.anim.panelOpen
    property int closeDuration: Theme.anim.panelClose
    // Draw as a standalone rounded card instead of a surface attached to the
    // frame (only for the "left" and "right" edges).
    property bool standalone: false
    // Animate size changes of the content while open. A module that animates
    // its own height (the toast stack) turns this off.
    property bool animateResize: true
    // Switched off: nothing is loaded and nothing is shown (the surface is
    // being drawn somewhere else).
    property bool suspended: false
    // Keep the content loaded while closed (toasts and OSD decide themselves
    // when to show). Otherwise it is created on open and destroyed once closed.
    property bool keepLoaded: false
    // Whether the content takes keyboard focus inside the overlay when open.
    property bool takesFocus: true
    // The module, e.g. `Component { ControlCenter {} }`.
    property Component content

    // The loaded module item, or null.
    readonly property Item item: loader.item as Item
    // The same item untyped, for module-specific flags (wantShown, needsKeyboard).
    readonly property var module: loader.item
    // 0 = closed, 1 = fully open. Animated.
    property real progress: 0
    readonly property bool shown: extent > 0
    // The visible surface (for the input mask). Empty while closed.
    readonly property Item hitArea: hit

    readonly property int frameSize: Theme.size.frame
    // Distance kept from the frame's inner corners so a fillet never meets one.
    readonly property int cornerGap: Theme.size.innerRadius + Theme.size.fillet
    readonly property bool vertical: edge === "top" || edge === "bottom" || edge === "topRight"
    // The most the surface may take: it never reaches the opposite frame
    // edge or the bar, and keeps cornerGap from the frame's inner corners.
    // Modules get these as maxWidth/maxHeight and scroll inside if needed.
    readonly property int maxWidth: {
        if (vertical)
            return Math.max(0, width - 2 * frameSize - (edge === "topRight" ? cornerGap : 2 * cornerGap));
        return Math.max(0, width - 2 * frameSize - cornerGap);
    }
    readonly property int maxHeight: {
        if (vertical)
            return Math.max(0, height - barHeight - frameSize - cornerGap);
        return Math.max(0, height - barHeight - frameSize - 2 * cornerGap);
    }
    // Size the content asks for, capped.
    readonly property int targetW: item ? Math.min(Math.round(item.implicitWidth), maxWidth) : 0
    readonly property int targetH: item ? Math.min(Math.round(item.implicitHeight), maxHeight) : 0

    // Last size while open. While closing, the surface keeps it, so it
    // shrinks or slides out over closeDuration even if the content empties
    // (e.g. the last toast went away).
    property int latchedW: 0
    property int latchedH: 0
    Binding on latchedW {
        when: root.open && root.targetW > 0
        value: root.targetW
        restoreMode: Binding.RestoreNone
    }
    Binding on latchedH {
        when: root.open && root.targetH > 0
        value: root.targetH
        restoreMode: Binding.RestoreNone
    }

    // Current size. Changes while fully open animate (3 -> 2 toasts resizes
    // smoothly instead of jumping); opening and closing use the motion.
    property real sizeW: open ? targetW : latchedW
    property real sizeH: open ? targetH : latchedH
    Behavior on sizeW {
        enabled: root.progress >= 1 && root.animateResize

        NumberAnimation {
            duration: root.openDuration
            easing.type: Theme.anim.easeOpen
        }
    }
    Behavior on sizeH {
        enabled: root.progress >= 1 && root.animateResize

        NumberAnimation {
            duration: root.openDuration
            easing.type: Theme.anim.easeOpen
        }
    }
    readonly property int fullW: Math.round(sizeW)
    readonly property int fullH: Math.round(sizeH)
    readonly property int growSize: vertical ? fullH : fullW
    // How far the surface currently sticks out of the frame (px).
    readonly property int extent: Math.round(progress * growSize)
    readonly property int radius: Math.min(Theme.size.panelRadius, Math.floor(extent / 2), Math.floor((vertical ? fullW : fullH) / 2))
    readonly property int filletRadius: Math.min(Theme.size.fillet, Math.floor(extent / 2))

    // anchorPos is only followed while open, so a closing popout stays put
    // when another one opens elsewhere.
    property real latchedAnchor: 0
    Binding on latchedAnchor {
        when: root.open
        value: root.anchorPos
        restoreMode: Binding.RestoreNone
    }
    // Re-anchoring while open (another tray item's menu) slides sideways
    // instead of jumping.
    Behavior on latchedAnchor {
        enabled: root.progress >= 1

        NumberAnimation {
            duration: root.openDuration
            easing.type: Theme.anim.easeOpen
        }
    }

    // Position along the edge (x for top/bottom, y for left/right).
    readonly property int along: {
        const size = vertical ? fullW : fullH;
        const lo = (vertical ? frameSize : barHeight) + cornerGap;
        const hi = (vertical ? width - frameSize : height - frameSize) - cornerGap - size;
        let p;
        if (align === "start")
            p = lo;
        else if (align === "end")
            p = hi;
        else if (align === "anchor")
            p = latchedAnchor - size / 2;
        else
            p = vertical ? (width - size) / 2 : (barHeight + height - frameSize - size) / 2;
        return Math.round(Math.max(lo, Math.min(hi, p)));
    }

    // The visible surface rectangle inside the frame.
    readonly property rect area: {
        const f = frameSize, W = width, H = height, e = extent;
        switch (edge) {
        case "top":
            return Qt.rect(along, barHeight, fullW, e);
        case "bottom":
            return Qt.rect(along, H - f - e, fullW, e);
        case "left":
            return Qt.rect(f, along, e, fullH);
        case "right":
            return Qt.rect(W - f - e, along, e, fullH);
        case "topRight":
            return Qt.rect(W - f - fullW, barHeight, fullW, e);
        }
        return Qt.rect(0, 0, 0, 0);
    }

    // Content offset inside `area`: "grow" keeps the content where it ends up
    // (revealed by the growing shape); "slide" moves it with the leading edge.
    readonly property bool contentAtFar: (edge === "bottom" || edge === "right") === (motion === "grow")
    readonly property real contentX: standalone ? 0 : vertical ? 0 : (contentAtFar ? extent - fullW : 0)
    readonly property real contentY: standalone ? 0 : vertical ? (contentAtFar ? extent - fullH : 0) : 0

    // Standalone: the whole card (rigid; it may stick out of the window while
    // it slides) and the part of it that is inside the window.
    readonly property rect card: edge === "left" ? Qt.rect(frameSize + extent - fullW, area.y, fullW, fullH) : Qt.rect(width - frameSize - extent, area.y, fullW, fullH)
    readonly property rect visibleRect: standalone ? Qt.rect(Math.max(0, card.x), card.y, Math.min(width, card.x + card.width) - Math.max(0, card.x), card.height) : area
    readonly property int cardRadius: Math.min(Theme.size.panelRadius, Math.floor(fullW / 2), Math.floor(fullH / 2))

    focus: open && takesFocus

    function animate(): void {
        if (suspended)
            return;
        anim.stop();
        anim.from = progress;
        anim.to = open ? 1 : 0;
        anim.duration = Math.round((open ? openDuration : closeDuration) * Math.abs(anim.to - progress));
        anim.easing.type = open ? Theme.anim.easeOpen : Theme.anim.easeClose;
        anim.start();
    }

    onOpenChanged: animate()
    onSuspendedChanged: {
        if (suspended) {
            anim.stop();
            progress = 0;
        } else if (open) {
            animate();
        }
    }
    Component.onCompleted: if (open)
        animate()

    NumberAnimation {
        id: anim
        target: root
        property: "progress"
    }

    // Background: extends under the frame on the frame side(s) so it joins
    // the frame without a seam.
    Rectangle {
        visible: root.shown && !root.standalone
        color: Theme.frame
        antialiasing: true
        x: root.edge === "left" ? 0 : root.area.x
        y: root.edge === "top" || root.edge === "topRight" ? 0 : root.area.y
        width: root.edge === "left" || root.edge === "right" || root.edge === "topRight" ? root.area.width + root.frameSize : root.area.width
        height: {
            if (root.edge === "top" || root.edge === "topRight")
                return root.barHeight + root.extent;
            if (root.edge === "bottom")
                return root.extent + root.frameSize;
            return root.area.height;
        }
        topLeftRadius: root.edge === "bottom" || root.edge === "right" ? root.radius : 0
        topRightRadius: root.edge === "bottom" || root.edge === "left" ? root.radius : 0
        bottomLeftRadius: root.edge === "top" || root.edge === "right" || root.edge === "topRight" ? root.radius : 0
        bottomRightRadius: root.edge === "top" || root.edge === "left" ? root.radius : 0
    }

    // Standalone: a rounded card with a faint outline, so it reads on any
    // window behind it.
    Rectangle {
        visible: root.shown && root.standalone
        color: Theme.frame
        antialiasing: true
        x: root.card.x
        y: root.card.y
        width: root.card.width
        height: root.card.height
        radius: root.cardRadius
        border.width: Theme.toast.cardBorder
        border.color: Theme.outline
    }

    // The two fillets where the surface meets the frame.
    Fillet {
        visible: root.shown && radius > 0 && !root.standalone
        radius: root.filletRadius
        corner: {
            switch (root.edge) {
            case "bottom":
            case "right":
                return "bottomRight";
            case "left":
                return "bottomLeft";
            }
            return "topRight";
        }
        x: {
            switch (root.edge) {
            case "left":
                return root.frameSize;
            case "right":
                return root.width - root.frameSize - radius;
            }
            return root.area.x - radius;
        }
        y: {
            switch (root.edge) {
            case "bottom":
                return root.height - root.frameSize - radius;
            case "left":
            case "right":
                return root.area.y - radius;
            }
            return root.barHeight;
        }
    }
    Fillet {
        visible: root.shown && radius > 0 && !root.standalone
        radius: root.filletRadius
        corner: {
            switch (root.edge) {
            case "top":
            case "left":
                return "topLeft";
            case "bottom":
                return "bottomLeft";
            }
            return "topRight";
        }
        x: {
            switch (root.edge) {
            case "left":
                return root.frameSize;
            case "right":
            case "topRight":
                return root.width - root.frameSize - radius;
            }
            return root.area.x + root.area.width;
        }
        y: {
            switch (root.edge) {
            case "top":
                return root.barHeight;
            case "bottom":
                return root.height - root.frameSize - radius;
            case "topRight":
                return root.barHeight + root.extent;
            }
            return root.area.y + root.area.height;
        }
    }

    // Takes clicks on the surface so they never reach the overlay's
    // click-outside catcher underneath.
    MouseArea {
        id: hit
        x: root.visibleRect.x
        y: root.visibleRect.y
        width: root.shown ? root.visibleRect.width : 0
        height: root.shown ? root.visibleRect.height : 0
        acceptedButtons: Qt.AllButtons
    }

    Item {
        x: root.standalone ? root.card.x : root.area.x
        y: root.standalone ? root.card.y : root.area.y
        width: root.standalone ? root.card.width : root.area.width
        height: root.standalone ? root.card.height : root.area.height
        clip: true
        visible: root.shown

        Loader {
            id: loader
            x: root.contentX
            y: root.contentY
            width: root.fullW
            height: root.fullH
            focus: true
            active: !root.suspended && (root.keepLoaded || root.open || root.progress > 0)
            sourceComponent: root.content
            opacity: root.motion === "slide" || (root.open && root.progress >= 1) ? 1 : 0

            Behavior on opacity {
                enabled: root.motion === "grow"

                NumberAnimation {
                    duration: Theme.contentFade
                }
            }
        }
    }
}
