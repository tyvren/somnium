import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import qs.Components
import qs.Modules.Menus
import qs.Services
import qs.Themes

Item {
    id: radialMenu

    property var screen: null

    property bool shown: false
    property real progress: 0
    property int hoveredIndex: -1

    property real ringRadius: 74
    property real itemSize: 46
    property real hubSize: 40

    property real flash: 0
    property real cometT: 0
    property real spin: 0
    property real sonarT: 0

    readonly property int count: Math.max(1, entries.length)
    readonly property real reach: ringRadius + itemSize / 2 + 28
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real clamped: Math.max(0, Math.min(1, progress))
    readonly property real baseStroke: Math.max(1, Config.data.borderSize)
    readonly property real flashStroke: baseStroke * (1 + flash * 0.7)

    signal entryTriggered(string entryId)

    property var entries: [
        { id: "edit", label: "Edit Desktop", icon: "✎" },
        { id: "files", label: "File Explorer", icon: "" },
        { id: "terminal", label: "Open Terminal", icon: "" }
    ]

    onEntryTriggered: entryId => {
        if (entryId === "edit")
            desktopEditor.openEditor()
        if (entryId === "files")
            Quickshell.execDetached({ command: ["thunar"] })
        if (entryId === "terminal")
            Quickshell.execDetached({ command: ["ghostty"] })
    }

    width: reach * 2
    height: reach * 2
    visible: progress > 0.001

    function mix(a, b, t) {
        const k = Math.max(0, Math.min(1, t))
        return Qt.rgba(a.r + (b.r - a.r) * k,
                       a.g + (b.g - a.g) * k,
                       a.b + (b.b - a.b) * k,
                       a.a + (b.a - a.a) * k)
    }

    function slotProgress(i) {
        const start = Math.min(0.6, i * 0.1)
        return Math.max(0, (progress - start) / (1 - start))
    }

    function setShown(value) {
        shown = value
        if (!value)
            hoveredIndex = -1

        openAnimation.stop()
        openAnimation.easing.type = value ? Easing.OutBack : Easing.InCubic
        openAnimation.duration = value ? 560 : 240
        openAnimation.to = value ? 1 : 0
        openAnimation.restart()

        flashAnimation.stop()
        cometAnimation.stop()
        flash = 0
        cometT = 0
        if (value) {
            flashAnimation.restart()
            cometAnimation.restart()
        }
    }

    function showAt(posX, posY) {
        const boundsW = parent ? parent.width : width
        const boundsH = parent ? parent.height : height
        const clampedX = Math.max(reach, Math.min(posX, boundsW - reach))
        const clampedY = Math.max(reach, Math.min(posY, boundsH - reach))
        x = clampedX - width / 2
        y = clampedY - height / 2
        setShown(true)
    }

    function trigger(entryId) {
        setShown(false)
        entryTriggered(entryId)
    }

    DesktopEditor {
        id: desktopEditor
        screen: radialMenu.screen
    }

    NumberAnimation {
        id: openAnimation
        target: radialMenu
        property: "progress"
    }

    SequentialAnimation {
        id: flashAnimation

        NumberAnimation {
            target: radialMenu
            property: "flash"
            from: 0
            to: 1
            duration: 130
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: radialMenu
            property: "flash"
            to: 0.25
            duration: 220
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: radialMenu
            property: "flash"
            to: 0
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    SequentialAnimation {
        id: cometAnimation

        PauseAnimation {
            duration: 100
        }

        NumberAnimation {
            target: radialMenu
            property: "cometT"
            from: 0
            to: 1
            duration: 950
            easing.type: Easing.InOutCubic
        }
    }

    NumberAnimation {
        target: radialMenu
        property: "spin"
        from: 0
        to: 360
        duration: 30000
        loops: Animation.Infinite
        running: radialMenu.visible
    }

    SequentialAnimation {
        id: sonarAnimation
        running: radialMenu.shown && radialMenu.progress > 0.9
        loops: Animation.Infinite

        NumberAnimation {
            target: radialMenu
            property: "sonarT"
            from: 0
            to: 1
            duration: 1700
            easing.type: Easing.OutCubic
        }

        PauseAnimation {
            duration: 600
        }
    }

    Item {
        id: stage
        anchors.fill: parent
        rotation: (1 - radialMenu.clamped) * -28

        Shape {
            anchors.fill: parent

            ShapePath {
                strokeWidth: -1

                fillGradient: RadialGradient {
                    centerX: radialMenu.cx
                    centerY: radialMenu.cy
                    centerRadius: Math.max(1, radialMenu.reach * radialMenu.clamped)
                    focalX: radialMenu.cx
                    focalY: radialMenu.cy

                    GradientStop {
                        position: 0.0
                        color: Qt.alpha(Theme.colBg, 0.85)
                    }

                    GradientStop {
                        position: 0.65
                        color: Qt.alpha(Theme.colBg, 0.6)
                    }

                    GradientStop {
                        position: 1.0
                        color: Qt.alpha(Theme.colBg, 0)
                    }
                }

                PathAngleArc {
                    centerX: radialMenu.cx
                    centerY: radialMenu.cy
                    radiusX: radialMenu.reach
                    radiusY: radialMenu.reach
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }

        Repeater {
            model: 48

            delegate: Item {
                id: tick
                required property int index

                readonly property real deg: index * 7.5
                readonly property bool major: index % 12 === 0
                readonly property real reveal: Math.max(0, Math.min(1, (radialMenu.progress * 1.5 - index / 48 * 0.9) * 6))

                property real prox: {
                    if (radialMenu.hoveredIndex < 0)
                        return 0
                    const h = radialMenu.hoveredIndex * 360 / radialMenu.count
                    const d = Math.abs(((deg - h + 540) % 360) - 180)
                    return Math.max(0, 1 - d / 28)
                }

                Behavior on prox {
                    NumberAnimation {
                        duration: 160
                        easing.type: Easing.OutCubic
                    }
                }

                x: radialMenu.cx
                y: radialMenu.cy
                width: 0
                height: 0
                rotation: deg
                opacity: reveal * ((major ? 0.55 : 0.28) + 0.72 * prox)

                Rectangle {
                    width: tick.major ? 2 : 1
                    height: (tick.major ? 9 : 4) + tick.prox * 4
                    x: -width / 2
                    y: -(radialMenu.ringRadius + radialMenu.itemSize / 2 + 10) - height
                    radius: width / 2
                    color: radialMenu.mix(Theme.colMuted, Theme.colHilight, tick.prox)
                }
            }
        }

        Repeater {
            model: radialMenu.entries

            delegate: Shape {
                id: spoke
                required property int index

                readonly property real ang: (-90 + index * 360 / radialMenu.count) * Math.PI / 180
                readonly property real r1: radialMenu.hubSize / 2 + 8
                readonly property real r2: radialMenu.ringRadius - radialMenu.itemSize / 2 - 6
                readonly property real len: Math.max(1, r2 - r1)
                readonly property real sw: 1.5
                readonly property real ip: Math.min(1, radialMenu.slotProgress(index))
                property real litT: radialMenu.hoveredIndex === index ? 1 : 0

                Behavior on litT {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    startX: radialMenu.cx + Math.cos(spoke.ang) * spoke.r1
                    startY: radialMenu.cy + Math.sin(spoke.ang) * spoke.r1
                    strokeWidth: spoke.sw
                    strokeColor: radialMenu.mix(Theme.colMuted, Theme.colHilight, spoke.litT)
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [
                        Math.max(0.01, spoke.ip * spoke.len / spoke.sw),
                        Math.max(1, spoke.len * 2 / spoke.sw)
                    ]

                    PathLine {
                        x: radialMenu.cx + Math.cos(spoke.ang) * spoke.r2
                        y: radialMenu.cy + Math.sin(spoke.ang) * spoke.r2
                    }
                }
            }
        }

        Shape {
            id: outerRingShape
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            readonly property real sw: radialMenu.flashStroke
            readonly property real circ: 2 * Math.PI * radialMenu.ringRadius

            ShapePath {
                strokeWidth: outerRingShape.sw
                strokeColor: Qt.tint(
                    radialMenu.mix(Theme.colMuted, Theme.colAccent, radialMenu.flash),
                    Qt.rgba(1, 1, 1, radialMenu.flash * 0.6))
                fillColor: "transparent"
                capStyle: ShapePath.FlatCap
                strokeStyle: ShapePath.DashLine
                dashPattern: [
                    Math.max(0.01, radialMenu.clamped * outerRingShape.circ / outerRingShape.sw),
                    Math.max(1, outerRingShape.circ * 2 / outerRingShape.sw)
                ]

                PathAngleArc {
                    centerX: radialMenu.cx
                    centerY: radialMenu.cy
                    radiusX: radialMenu.ringRadius
                    radiusY: radialMenu.ringRadius
                    startAngle: -90
                    sweepAngle: 360
                }
            }
        }

        MultiEffect {
            anchors.fill: outerRingShape
            source: outerRingShape
            visible: radialMenu.visible
            shadowEnabled: true
            shadowColor: Theme.colAccent
            shadowBlur: 0.7
            shadowOpacity: 0.12 + radialMenu.flash * 0.8
            shadowScale: 1.02
        }

        Item {
            anchors.fill: parent
            rotation: radialMenu.spin + (1 - radialMenu.clamped) * 120
            scale: radialMenu.clamped
            opacity: 0.4 * radialMenu.clamped

            Shape {
                id: innerRingShape
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: 1
                    strokeColor: Theme.colAccent
                    fillColor: "transparent"
                    capStyle: ShapePath.FlatCap
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [3, 6]

                    PathAngleArc {
                        centerX: radialMenu.cx
                        centerY: radialMenu.cy
                        radiusX: radialMenu.ringRadius - radialMenu.itemSize / 2 - 9
                        radiusY: radialMenu.ringRadius - radialMenu.itemSize / 2 - 9
                        startAngle: -90
                        sweepAngle: 360
                    }
                }
            }
        }

        Shape {
            id: cometShape
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: radialMenu.cometT > 0 && radialMenu.cometT < 1
            opacity: Math.sin(Math.PI * radialMenu.cometT)

            readonly property real sw: radialMenu.baseStroke * 1.8
            readonly property real circ: 2 * Math.PI * radialMenu.ringRadius

            ShapePath {
                strokeWidth: cometShape.sw
                strokeColor: Theme.colHilight
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                strokeStyle: ShapePath.DashLine
                dashPattern: [
                    0.14 * cometShape.circ / cometShape.sw,
                    2 * cometShape.circ / cometShape.sw
                ]
                dashOffset: -radialMenu.cometT * cometShape.circ / cometShape.sw

                PathAngleArc {
                    centerX: radialMenu.cx
                    centerY: radialMenu.cy
                    radiusX: radialMenu.ringRadius
                    radiusY: radialMenu.ringRadius
                    startAngle: -90
                    sweepAngle: 360
                }
            }
        }

        MultiEffect {
            anchors.fill: cometShape
            source: cometShape
            visible: cometShape.visible
            opacity: cometShape.opacity
            shadowEnabled: true
            shadowColor: Theme.colHilight
            shadowBlur: 0.8
            shadowOpacity: 0.9
        }

        Rectangle {
            id: sonar
            anchors.centerIn: parent
            width: radialMenu.hubSize
            height: width
            radius: width / 2
            color: "transparent"
            border.color: Theme.colAccent
            border.width: 1
            visible: sonarAnimation.running
            scale: 1 + 1.2 * radialMenu.sonarT
            opacity: 0.45 * (1 - radialMenu.sonarT)
        }

        Item {
            anchors.fill: parent
            rotation: -radialMenu.spin * 3
            scale: radialMenu.clamped
            opacity: 0.55 * radialMenu.clamped

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: 1
                    strokeColor: Theme.colAccent
                    fillColor: "transparent"
                    capStyle: ShapePath.FlatCap
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [2, 4]

                    PathAngleArc {
                        centerX: radialMenu.cx
                        centerY: radialMenu.cy
                        radiusX: radialMenu.hubSize / 2 + 6
                        radiusY: radialMenu.hubSize / 2 + 6
                        startAngle: -90
                        sweepAngle: 360
                    }
                }
            }
        }

        Rectangle {
            id: hub
            anchors.centerIn: parent
            width: radialMenu.hubSize
            height: width
            radius: width / 2
            color: hubMouse.containsMouse ? Theme.colSelect : Theme.colBg
            border.color: hubMouse.containsMouse ? Theme.colHilight : Theme.colAccent
            border.width: Math.max(1, Config.data.borderSize)
            scale: Math.max(0, radialMenu.progress) * (hubMouse.containsMouse ? 1.08 : 1)
            opacity: Math.min(1, radialMenu.progress * 1.5)

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }

            Behavior on border.color {
                ColorAnimation {
                    duration: 120
                }
            }

            Behavior on scale {
                enabled: !openAnimation.running
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.6
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: 8
                height: 8
                radius: 4
                color: hubMouse.containsMouse ? Theme.colHilight : Theme.colAccent
                scale: (hubMouse.containsMouse ? 1.4 : 1) * (1 + 0.12 * Math.sin(radialMenu.spin * Math.PI / 30))

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }
            }

            MouseArea {
                id: hubMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: radialMenu.setShown(false)
            }
        }

        Repeater {
            model: radialMenu.entries

            delegate: Item {
                id: slot
                required property var modelData
                required property int index

                readonly property real ip: radialMenu.slotProgress(index)
                readonly property real ipc: Math.min(1, ip)
                readonly property real angle: (-90 + index * 360 / radialMenu.count) * Math.PI / 180
                readonly property bool hovered: slotMouse.containsMouse

                property real hoverT: hovered ? 1 : 0
                readonly property real ht: Math.max(0, Math.min(1, hoverT))

                Behavior on hoverT {
                    NumberAnimation {
                        duration: 340
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.6
                    }
                }

                onHoveredChanged: {
                    if (hovered)
                        radialMenu.hoveredIndex = index
                    else if (radialMenu.hoveredIndex === index)
                        radialMenu.hoveredIndex = -1
                }

                width: radialMenu.itemSize
                height: radialMenu.itemSize
                x: radialMenu.width / 2 + Math.cos(angle) * radialMenu.ringRadius * ip - width / 2
                y: radialMenu.height / 2 + Math.sin(angle) * radialMenu.ringRadius * ip - height / 2
                opacity: Math.min(1, ip * 1.4)
                scale: ip * (1 + 0.12 * hoverT)

                Shape {
                    id: bubbleShape
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    readonly property real sw: radialMenu.baseStroke
                    readonly property real r: slot.width / 2 - sw / 2

                    ShapePath {
                        strokeWidth: bubbleShape.sw
                        strokeColor: radialMenu.mix(
                            Qt.tint(Theme.colAccent, Qt.rgba(1, 1, 1, radialMenu.flash * 0.6)),
                            Theme.colHilight,
                            slot.ht)
                        fillColor: radialMenu.mix(Theme.colBg, Theme.colSelect, slot.ht)
                        capStyle: ShapePath.FlatCap
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [
                            Math.max(0.01, slot.ipc * 2 * Math.PI * bubbleShape.r / bubbleShape.sw),
                            1000
                        ]

                        PathAngleArc {
                            centerX: slot.width / 2
                            centerY: slot.height / 2
                            radiusX: bubbleShape.r
                            radiusY: bubbleShape.r
                            startAngle: -90
                            sweepAngle: 360
                        }
                    }
                }

                Shape {
                    id: hoverRing
                    anchors.centerIn: parent
                    width: slot.width + 18
                    height: width
                    visible: slot.ht > 0.001
                    rotation: -70 * (1 - slot.ht)
                    preferredRendererType: Shape.CurveRenderer

                    readonly property real sw: radialMenu.baseStroke * 1.2
                    readonly property real r: (width - sw) / 2

                    ShapePath {
                        strokeWidth: hoverRing.sw
                        strokeColor: Theme.colHilight
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [
                            Math.max(0.01, slot.ht * 2 * Math.PI * hoverRing.r / hoverRing.sw),
                            1000
                        ]

                        PathAngleArc {
                            centerX: hoverRing.width / 2
                            centerY: hoverRing.height / 2
                            radiusX: hoverRing.r
                            radiusY: hoverRing.r
                            startAngle: -90
                            sweepAngle: 360
                        }
                    }
                }

                MultiEffect {
                    anchors.fill: hoverRing
                    source: hoverRing
                    visible: slot.ht > 0.01
                    shadowEnabled: true
                    shadowColor: Theme.colHilight
                    shadowBlur: 0.8
                    shadowOpacity: slot.ht * 0.85
                }

                StyledText {
                    anchors.centerIn: parent
                    text: slot.modelData.icon
                    color: radialMenu.mix(Theme.colAccent, Theme.colHilight, slot.ht)
                    size: 20
                    scale: 1 + 0.15 * slot.hoverT
                }

                Rectangle {
                    id: labelPill
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.bottom
                    anchors.topMargin: 14
                    width: labelText.implicitWidth + 20
                    height: labelText.implicitHeight + 10
                    radius: Config.data.rounding
                    color: Theme.colBg
                    border.color: Theme.colAccent
                    border.width: 1
                    opacity: slot.ht
                    scale: 0.8 + 0.2 * slot.hoverT
                    transformOrigin: Item.Top

                    Row {
                        x: -width - 6 + (1 - slot.ht) * 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Rectangle {
                            width: 5
                            height: 5
                            radius: 2.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.colAccent
                        }

                        Rectangle {
                            width: 14
                            height: 2
                            radius: 1
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.colAccent
                        }
                    }

                    Row {
                        x: labelPill.width + 6 - (1 - slot.ht) * 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Rectangle {
                            width: 14
                            height: 2
                            radius: 1
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.colAccent
                        }

                        Rectangle {
                            width: 5
                            height: 5
                            radius: 2.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.colAccent
                        }
                    }

                    StyledText {
                        id: labelText
                        anchors.centerIn: parent
                        text: slot.modelData.label
                        color: Theme.colText
                        size: 12
                    }
                }

                MouseArea {
                    id: slotMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: radialMenu.trigger(slot.modelData.id)
                }
            }
        }
    }
}
