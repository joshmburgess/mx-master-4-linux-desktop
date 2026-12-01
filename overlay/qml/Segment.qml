import QtQuick
import QtQuick.Shapes

// One ring segment: a hairline annular wedge. The wedge is transparent at rest
// and fills with a low-alpha accent only when highlighted, so the ring reads as
// thin geometry rather than a stack of dark slabs. Icon and label sit at the
// angular centre, brightening on highlight.
Item {
    id: seg
    anchors.fill: parent

    // --- inputs -----------------------------------------------------------
    property real centerX: width / 2
    property real centerY: height / 2
    property real innerRadius: 70
    property real outerRadius: 230
    property real startAngle: 0   // degrees, 0 = 3 o'clock (Qt convention)
    property real sweep: 60        // degrees
    property bool highlighted: false
    property string label: ""
    property string iconName: ""

    // Accent (single colour) plus neutral fills. Everything else is alpha on
    // top of the backdrop disc drawn by RadialMenu.
    readonly property color accent: Qt.rgba(0.35, 0.65, 1.0, 1.0)
    readonly property color restFill: "transparent"
    readonly property color hiFill: Qt.rgba(0.35, 0.65, 1.0, 0.13)

    // Mid-angle of this wedge, used to place the icon/label.
    readonly property real midDeg: startAngle + sweep / 2
    readonly property real midRad: midDeg * Math.PI / 180.0
    readonly property real labelRadius: (innerRadius + outerRadius) / 2 - 6

    // --- wedge body -------------------------------------------------------
    Shape {
        anchors.fill: parent
        asynchronous: false

        ShapePath {
            id: wedge
            fillColor: seg.highlighted ? seg.hiFill : seg.restFill
            strokeColor: Qt.rgba(1, 1, 1, 0.05)
            strokeWidth: 1
            joinStyle: ShapePath.RoundJoin

            startX: seg.centerX + seg.outerRadius * Math.cos(seg.startAngle * Math.PI / 180)
            startY: seg.centerY + seg.outerRadius * Math.sin(seg.startAngle * Math.PI / 180)

            PathAngleArc {
                centerX: seg.centerX
                centerY: seg.centerY
                radiusX: seg.outerRadius
                radiusY: seg.outerRadius
                startAngle: seg.startAngle
                sweepAngle: seg.sweep
            }
            PathLine {
                x: seg.centerX + seg.innerRadius * Math.cos((seg.startAngle + seg.sweep) * Math.PI / 180)
                y: seg.centerY + seg.innerRadius * Math.sin((seg.startAngle + seg.sweep) * Math.PI / 180)
            }
            PathAngleArc {
                centerX: seg.centerX
                centerY: seg.centerY
                radiusX: seg.innerRadius
                radiusY: seg.innerRadius
                startAngle: seg.startAngle + seg.sweep
                sweepAngle: -seg.sweep
            }
            PathLine {
                x: seg.centerX + seg.outerRadius * Math.cos(seg.startAngle * Math.PI / 180)
                y: seg.centerY + seg.outerRadius * Math.sin(seg.startAngle * Math.PI / 180)
            }

            Behavior on fillColor { ColorAnimation { duration: 110 } }
        }
    }

    // --- accent outer arc (highlight only) --------------------------------
    Shape {
        anchors.fill: parent
        asynchronous: false
        visible: seg.highlighted
        opacity: seg.highlighted ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 110 } }

        ShapePath {
            fillColor: "transparent"
            strokeColor: seg.accent
            strokeWidth: 3
            capStyle: ShapePath.RoundCap

            startX: seg.centerX + seg.outerRadius * Math.cos((seg.startAngle + 2) * Math.PI / 180)
            startY: seg.centerY + seg.outerRadius * Math.sin((seg.startAngle + 2) * Math.PI / 180)

            PathAngleArc {
                centerX: seg.centerX
                centerY: seg.centerY
                radiusX: seg.outerRadius
                radiusY: seg.outerRadius
                startAngle: seg.startAngle + 2
                sweepAngle: seg.sweep - 4
            }
        }
    }

    // --- icon + label -----------------------------------------------------
    Column {
        spacing: 8
        width: 104
        x: seg.centerX + seg.labelRadius * Math.cos(seg.midRad) - width / 2
        y: seg.centerY + seg.labelRadius * Math.sin(seg.midRad) - height / 2

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 30
            height: 30
            fillMode: Image.PreserveAspectFit
            smooth: true
            opacity: seg.highlighted ? 1.0 : 0.78
            source: seg.iconName.length ? ("image://theme/" + seg.iconName) : ""
            visible: status === Image.Ready
            scale: seg.highlighted ? 1.08 : 1.0
            Behavior on opacity { NumberAnimation { duration: 110 } }
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 104
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: seg.label
            color: seg.highlighted ? "#ffffff" : Qt.rgba(1, 1, 1, 0.62)
            font.pixelSize: 11
            font.weight: Font.Medium
            font.letterSpacing: 0.6
            Behavior on color { ColorAnimation { duration: 110 } }
        }
    }
}
