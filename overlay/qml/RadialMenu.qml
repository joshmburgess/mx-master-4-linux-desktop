import QtQuick
import QtQuick.Shapes

// Root overlay surface. Translucent full-window; the ring is centered. Pointer
// angle drives Radial.highlightFromAngle; release commits; Escape / outside
// click cancels. "Radial" is the RadialController context property from C++.
//
// Visual language: a single soft disc behind hairline geometry, one accent
// colour, generous spacing. No hard-edged slabs, no outlined text.
Rectangle {
    id: root
    color: "transparent"
    focus: true

    readonly property color accent: Qt.rgba(0.35, 0.65, 1.0, 1.0)
    readonly property color surface: Qt.rgba(0.05, 0.06, 0.08, 0.55)

    // Geometry of the ring.
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real innerRadius: 74
    readonly property real outerRadius: Math.min(width, height) / 2 - 26
    // Dead-zone radius: pointer inside this targets the center hub.
    readonly property real deadZone: innerRadius

    // Open animation driver (0 -> 1).
    property real openProgress: 0.0
    NumberAnimation on openProgress {
        running: true
        from: 0.0; to: 1.0
        duration: 170
        easing.type: Easing.OutCubic
    }

    // Barely-there dim: enough to separate the ring from a busy wallpaper
    // without the heavy black vignette. Clicking it cancels.
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.12 * root.openProgress)
    }

    // The whole ring scales/fades in.
    Item {
        id: ring
        anchors.fill: parent
        opacity: root.openProgress
        scale: 0.92 + 0.08 * root.openProgress
        transformOrigin: Item.Center

        // Soft disc behind the geometry, with a hairline rim.
        Rectangle {
            width: (root.outerRadius + 14) * 2
            height: width
            radius: width / 2
            x: root.cx - width / 2
            y: root.cy - height / 2
            color: root.surface
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.07)
        }

        // --- segments -----------------------------------------------------
        Repeater {
            id: rep
            model: Radial.segments
            delegate: Segment {
                required property int index
                required property var modelData

                centerX: root.cx
                centerY: root.cy
                innerRadius: root.innerRadius
                outerRadius: root.outerRadius
                // Evenly spaced; segment 0 centered at 12 o'clock. Qt angles
                // are 0 deg = 3 o'clock, CW positive in screen space, so we
                // rotate by -90 and leave a generous gap for the hairline look.
                property real n: rep.count
                property real gap: 6
                startAngle: (-90 - (360 / n) / 2) + index * (360 / n) + gap / 2
                sweep: (360 / n) - gap
                label: modelData.label
                iconName: modelData.icon
                highlighted: Radial.highlightedIndex === index
            }
        }

        // --- center hub ---------------------------------------------------
        Rectangle {
            id: hub
            width: root.innerRadius * 2 - 18
            height: width
            radius: width / 2
            x: root.cx - width / 2
            y: root.cy - height / 2
            color: Radial.centerHighlighted
                   ? Qt.rgba(0.35, 0.65, 1.0, 0.16)
                   : Qt.rgba(0.09, 0.10, 0.13, 0.85)
            border.color: Radial.centerHighlighted
                          ? Qt.rgba(0.45, 0.72, 1.0, 0.9)
                          : Qt.rgba(1, 1, 1, 0.12)
            border.width: Radial.centerHighlighted ? 1.5 : 1.0
            Behavior on color { ColorAnimation { duration: 110 } }
            Behavior on border.color { ColorAnimation { duration: 110 } }

            Column {
                anchors.centerIn: parent
                spacing: 5
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 30
                    height: 30
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    opacity: Radial.centerHighlighted ? 1.0 : 0.8
                    source: Radial.centerIcon.length
                            ? ("image://theme/" + Radial.centerIcon) : ""
                    visible: status === Image.Ready
                    Behavior on opacity { NumberAnimation { duration: 110 } }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: root.innerRadius * 2 - 30
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: Radial.centerLabel
                    color: Radial.centerHighlighted ? "#ffffff" : Qt.rgba(1, 1, 1, 0.72)
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.6
                    Behavior on color { ColorAnimation { duration: 110 } }
                }
            }
        }
    }

    // Flick-mode hint: shown only when the ring is steered by a thumb-slide.
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 54
        visible: Radial.flickMode
        opacity: root.openProgress * 0.55
        text: "slide to aim · release to pick"
        color: "#ffffff"
        font.pixelSize: 11
        font.letterSpacing: 0.8
    }

    // --- pointer tracking -------------------------------------------------
    MouseArea {
        id: tracker
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        function feed(px, py) {
            const dx = px - root.cx;
            const dy = py - root.cy;
            const radius = Math.sqrt(dx * dx + dy * dy);
            // Angle measured CW from 12 o'clock, in [0,360).
            let deg = Math.atan2(dx, -dy) * 180 / Math.PI;
            if (deg < 0) deg += 360;
            Radial.highlightFromAngle(deg, radius, root.deadZone);
        }

        onPositionChanged: (mouse) => feed(mouse.x, mouse.y)

        onReleased: (mouse) => {
            // A click outside the ring cancels; otherwise commit the highlight.
            const dx = mouse.x - root.cx;
            const dy = mouse.y - root.cy;
            const radius = Math.sqrt(dx * dx + dy * dy);
            if (radius > root.outerRadius + 20) {
                Radial.cancel();
            } else {
                Radial.commit();
            }
        }
    }

    // --- keyboard ---------------------------------------------------------
    Keys.onPressed: (event) => {
        switch (event.key) {
        case Qt.Key_Escape:
            Radial.cancel();
            event.accepted = true;
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            Radial.commit();
            event.accepted = true;
            break;
        case Qt.Key_Right:
        case Qt.Key_Down:
        case Qt.Key_Tab:
            Radial.highlightNext();
            event.accepted = true;
            break;
        case Qt.Key_Left:
        case Qt.Key_Up:
        case Qt.Key_Backtab:
            Radial.highlightPrev();
            event.accepted = true;
            break;
        }
    }
}
