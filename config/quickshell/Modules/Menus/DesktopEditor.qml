import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Components
import qs.Services
import qs.Themes

PanelWindow {
    id: editor

    property bool editing: false
    property real progress: 0
    property int tab: 0
    property string draftWallpaper: ""
    property string draftTheme: ""
    property var wallpaperList: []
    property var themeWallpaperList: []

    readonly property string effectiveThemeId: draftTheme !== "" ? draftTheme : Theme.activeId
    readonly property var effectiveThemeData: Theme.themes[effectiveThemeId] || Theme.active

    readonly property color previewBg: effectiveThemeData.colBg
    readonly property color previewText: effectiveThemeData.colText
    readonly property color previewHilight: effectiveThemeData.colHilight
    readonly property color previewSelect: effectiveThemeData.colSelect
    readonly property color previewAccent: effectiveThemeData.colAccent
    readonly property color previewMuted: effectiveThemeData.colMuted

    readonly property var themeKeys: Object.keys(Theme.themes)

    readonly property string wallpaperDir: Config.data.wallpaperDir.startsWith("file://")
        ? Config.data.wallpaperDir.slice(7)
        : Config.data.wallpaperDir
    readonly property string folderName: effectiveThemeId.charAt(0).toUpperCase() + effectiveThemeId.slice(1)
    readonly property string themeWallpaperDir: Config.installDir + "/wallpapers/" + folderName
    readonly property string selectedWallpaper: draftWallpaper !== "" ? draftWallpaper : Config.data.wallpaper
    readonly property string previewSource: {
        if (draftWallpaper !== "")
            return "file://" + draftWallpaper
        if (draftTheme !== "" && effectiveThemeData.wall)
            return "file://" + Config.installDir + "/wallpapers/" + folderName + "/" + effectiveThemeData.wall
        return Theme.wallpaperPath
    }

    readonly property bool wallpaperChanged: draftWallpaper !== "" && draftWallpaper !== Config.data.wallpaper
    readonly property bool themeChanged: draftTheme !== "" && draftTheme !== Theme.activeId
    readonly property bool hasChanges: wallpaperChanged || themeChanged

    readonly property real outerMargin: 32
    readonly property real sideColumnWidth: Math.max(276, Math.min(310, width * 0.21))
    readonly property real columnGap: 20
    readonly property real topBarHeight: 44
    readonly property real availableWidth: Math.max(240, width - outerMargin * 2 - (sideColumnWidth + columnGap) * 2)
    readonly property real availableHeight: Math.max(180, height - outerMargin * 2 - topBarHeight - 16)
    readonly property real previewScale: width > 0 && height > 0 ? Math.min(availableWidth / width, availableHeight / height) : 1
    readonly property real previewCenterY: outerMargin + topBarHeight + 16 + availableHeight / 2
    readonly property real previewCenterX: width / 2

    function pt(x: real, y: real): string {
        return x.toFixed(2) + " " + y.toFixed(2)
    }

    function moveCmd(x: real, y: real): string {
        return "M " + pt(x, y) + " "
    }

    function lineCmd(x: real, y: real): string {
        return "L " + pt(x, y) + " "
    }

    function quadCmd(cx: real, cy: real, x: real, y: real): string {
        return "Q " + pt(cx, cy) + " " + pt(x, y) + " "
    }

    function curveCmd(c1x: real, c1y: real, c2x: real, c2y: real, x: real, y: real): string {
        return "C " + pt(c1x, c1y) + " " + pt(c2x, c2y) + " " + pt(x, y) + " "
    }

    function shoulderCmd(wallX: real, wallY: real, cornerX: real, cornerY: real, towardCorner: bool): string {
        const verticalSpan = cornerY - wallY
        const nearWallY = wallY + verticalSpan * 0.3
        const nearCornerX = cornerX + (wallX - cornerX) * 0.02
        const nearCornerY = wallY + verticalSpan * 0.4

        if (towardCorner)
            return curveCmd(wallX, nearWallY, nearCornerX, nearCornerY, cornerX, cornerY)
        return curveCmd(nearCornerX, nearCornerY, wallX, nearWallY, wallX, wallY)
    }

    function buildInnerContourPath(w: real, h: real, rim: real, shoulderLen: real, notchDrop: real, notchFlare: real, notchWidth: real, cornerRadius: real, withSidebars: bool): string {
        if (w <= 0 || h <= 0)
            return ""

        const left = rim
        const right = Math.max(left + 1, w - rim)
        const top = rim
        const bottom = Math.max(top + 1, h - rim)

        const sLen = Math.min(shoulderLen, (bottom - top) * 0.25)
        const shoulderTopY = top + sLen
        const shoulderBottomY = bottom - sLen

        const wallInset = withSidebars ? Math.min(Math.max(rim * 2.5, 12), (right - left) * 0.14) : 0
        const leftWallX = left + wallInset
        const rightWallX = right - wallInset

        const dropY = Math.min(top + Math.max(notchDrop, 0), bottom - 4)
        const halfSpan = Math.min(notchWidth * 0.5, (right - left) * 0.42)
        const centerX = (left + right) * 0.5
        const notchLeft = centerX - halfSpan
        const notchRight = centerX + halfSpan
        const flare = Math.min(notchFlare, halfSpan * 0.65)

        const maxRadius = Math.max(0, Math.min(
            withSidebars ? sLen : (bottom - top) * 0.5,
            notchLeft - left,
            right - notchRight
        ) * 0.5)
        const r = Math.max(0, Math.min(cornerRadius, maxRadius))

        if (!withSidebars) {
            return moveCmd(left + r, top)
                + lineCmd(notchLeft, top)
                + curveCmd(notchLeft + flare * 0.6, top + (dropY - top) * 0.18,
                           notchLeft + flare * 0.7, dropY,
                           notchLeft + flare, dropY)
                + lineCmd(notchRight - flare, dropY)
                + curveCmd(notchRight - flare * 0.7, dropY,
                           notchRight - flare * 0.6, top + (dropY - top) * 0.18,
                           notchRight, top)
                + lineCmd(right - r, top)
                + quadCmd(right, top, right, top + r)
                + lineCmd(right, bottom - r)
                + quadCmd(right, bottom, right - r, bottom)
                + lineCmd(left + r, bottom)
                + quadCmd(left, bottom, left, bottom - r)
                + lineCmd(left, top + r)
                + quadCmd(left, top, left + r, top)
                + "Z "
        }

        return moveCmd(left + r, top)
            + lineCmd(notchLeft, top)
            + curveCmd(notchLeft + flare * 0.6, top + (dropY - top) * 0.18,
                       notchLeft + flare * 0.7, dropY,
                       notchLeft + flare, dropY)
            + lineCmd(notchRight - flare, dropY)
            + curveCmd(notchRight - flare * 0.7, dropY,
                       notchRight - flare * 0.6, top + (dropY - top) * 0.18,
                       notchRight, top)
            + lineCmd(right - r, top)
            + quadCmd(right, top, right, top + r)
            + shoulderCmd(rightWallX, shoulderTopY, right, top + r, false)
            + lineCmd(rightWallX, shoulderBottomY)
            + shoulderCmd(rightWallX, shoulderBottomY, right, bottom - r, true)
            + quadCmd(right, bottom, right - r, bottom)
            + lineCmd(left + r, bottom)
            + quadCmd(left, bottom, left, bottom - r)
            + shoulderCmd(leftWallX, shoulderBottomY, left, bottom - r, false)
            + lineCmd(leftWallX, shoulderTopY)
            + shoulderCmd(leftWallX, shoulderTopY, left, top + r, true)
            + quadCmd(left, top, left + r, top)
            + "Z "
    }

    function buildWrappedFramePath(w: real, h: real, rim: real, shoulderLen: real, notchDrop: real, notchFlare: real, notchWidth: real, cornerRadius: real, withSidebars: bool): string {
        if (w <= 0 || h <= 0)
            return ""
        return moveCmd(0, 0)
            + lineCmd(0, h)
            + lineCmd(w, h)
            + lineCmd(w, 0)
            + "Z "
            + buildInnerContourPath(w, h, rim, shoulderLen, notchDrop, notchFlare, notchWidth, cornerRadius, withSidebars)
    }

    function openEditor() {
        draftWallpaper = ""
        draftTheme = ""
        tab = 0
        editing = true
        progressAnimation.to = 1
        progressAnimation.restart()
    }

    function cancel() {
        folderPicker.closePicker()
        draftWallpaper = ""
        draftTheme = ""
        editing = false
        progressAnimation.to = 0
        progressAnimation.restart()
    }

    function save() {
        if (themeChanged) {
            Config.updateTheme(draftTheme, folderName)

            if (!wallpaperChanged)
                Config.updateWallpaper("")
        }

        if (wallpaperChanged) {
            Config.updateWallpaper(draftWallpaper)
            Quickshell.execDetached([
                Config.installDir + "/modules/style/wallpaper_changer.sh",
                draftWallpaper
            ])
        }

        folderPicker.closePicker()
        draftWallpaper = ""
        draftTheme = ""
        editing = false
        progressAnimation.to = 0
        progressAnimation.restart()
    }

    color: "transparent"
    visible: editing || progress > 0
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: editing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    NumberAnimation {
        id: progressAnimation
        target: editor
        property: "progress"
        duration: 450
        easing.type: Easing.InOutCubic
    }

    Shortcut {
        sequence: "Escape"
        enabled: editor.editing
        onActivated: {
            if (folderPicker.open)
                folderPicker.closePicker()
            else
                editor.cancel()
        }
    }

    Process {
        id: scanWallpapers
        command: ["find", "-L", editor.wallpaperDir, "-type", "f", "!", "-name", ".*"]
        running: editor.editing
        stdout: StdioCollector {
            onStreamFinished: editor.wallpaperList = text.trim().split("\n").filter(p => p.length > 0)
        }
    }

    Process {
        id: scanThemeWallpapers
        command: ["find", "-L", editor.themeWallpaperDir, "-type", "f", "!", "-name", ".*"]
        running: editor.editing
        stdout: StdioCollector {
            onStreamFinished: editor.themeWallpaperList = text.trim().split("\n").filter(p => p.length > 0)
        }
    }

    Rectangle {
        anchors.fill: parent
        color: editor.previewBg
    }

    Item {
        id: topBar
        height: editor.topBarHeight
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: screen.height / 6
        opacity: editor.progress
        y: (editor.outerMargin * 0.65) + (1 - editor.progress) * -30

        RowLayout {
            anchors.centerIn: parent
            spacing: 14

            Rectangle {
                width: 100
                height: 36
                radius: 6
                color: cancelMouse.containsMouse ? editor.previewSelect : editor.previewBg
                border.color: cancelMouse.containsMouse ? editor.previewAccent : editor.previewMuted
                border.width: 1

                StyledText {
                    anchors.centerIn: parent
                    text: "Cancel"
                    color: editor.previewText
                    size: 13
                }

                MouseArea {
                    id: cancelMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: editor.cancel()
                }
            }

            Rectangle {
                width: 100
                height: 36
                radius: 6
                color: editor.hasChanges
                    ? (saveMouse.containsMouse ? editor.previewHilight : editor.previewAccent)
                    : editor.previewBg
                border.color: editor.hasChanges ? editor.previewAccent : editor.previewMuted
                border.width: 1

                StyledText {
                    anchors.centerIn: parent
                    text: "Save"
                    color: editor.hasChanges ? editor.previewBg : editor.previewMuted
                    size: 13
                }

                MouseArea {
                    id: saveMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: editor.hasChanges
                    cursorShape: editor.hasChanges ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: editor.save()
                }
            }
        }
    }

    Item {
        id: leftThemeColumn
        width: editor.sideColumnWidth
        height: editor.availableHeight
        x: editor.outerMargin - (1 - editor.progress) * (editor.sideColumnWidth + editor.outerMargin)
        y: editor.outerMargin + editor.topBarHeight + 16
        opacity: editor.progress

        Shape {
            anchors.fill: parent
            layer.enabled: true
            layer.samples: 5
            preferredRendererType: Shape.CurveRenderer

            readonly property real cornerR: Config.data.frameRadius || 0
            readonly property string innerPath: editor.buildInnerContourPath(width, height, 6, 32, 16, 22, Math.min(width * 0.55, 120), cornerR, true)
            readonly property string wrappedPath: editor.buildWrappedFramePath(width, height, 6, 32, 16, 22, Math.min(width * 0.55, 120), cornerR, true)

            ShapePath {
                fillRule: ShapePath.WindingFill
                fillColor: editor.previewBg
                strokeWidth: -1

                PathSvg {
                    path: parent.wrappedPath
                }
            }

            ShapePath {
                strokeColor: editor.previewAccent
                strokeWidth: Config.data.borderSize || 1.5
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathSvg {
                    path: parent.innerPath
                }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: 24
            anchors.bottomMargin: 22
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            spacing: 10

            StyledText {
                Layout.fillWidth: true
                text: "Themes"
                color: editor.previewAccent
                size: 13
            }

            DividerLine {
                Layout.fillWidth: true
            }

            ListView {
                id: themeList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                model: editor.themeKeys

                delegate: Item {
                    id: themeRow
                    required property string modelData
                    readonly property var entry: Theme.themes[modelData]
                    readonly property bool activeTheme: editor.effectiveThemeId === modelData

                    width: themeList.width
                    height: 54

                    Rectangle {
                        anchors.fill: parent
                        radius: Math.max(8, Config.data.rounding)
                        color: themeRow.activeTheme
                            ? themeRow.entry.colSelect
                            : (themeMouse.containsMouse ? themeRow.entry.colBg : "transparent")
                        border.color: themeRow.activeTheme || themeMouse.containsMouse
                            ? themeRow.entry.colAccent
                            : editor.previewMuted
                        border.width: themeRow.activeTheme ? 2 : 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            Image {
                                Layout.preferredWidth: 22
                                Layout.preferredHeight: 22
                                source: themeRow.entry ? (Config.installDir + "/config/quickshell/Assets/" + themeRow.entry.logo) : ""
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                StyledText {
                                    Layout.fillWidth: true
                                    text: themeRow.modelData
                                    color: themeRow.activeTheme ? themeRow.entry.colHilight : editor.previewText
                                    size: 12
                                    elide: Text.ElideRight
                                }

                                Row {
                                    spacing: 4

                                    Rectangle {
                                        width: 10
                                        height: 10
                                        radius: 5
                                        color: themeRow.entry ? themeRow.entry.colBg : "#000000"
                                        border.color: themeRow.entry ? themeRow.entry.colMuted : "#444444"
                                        border.width: 1
                                    }
                                    Rectangle {
                                        width: 10
                                        height: 10
                                        radius: 5
                                        color: themeRow.entry ? themeRow.entry.colAccent : "#ffffff"
                                    }
                                    Rectangle {
                                        width: 10
                                        height: 10
                                        radius: 5
                                        color: themeRow.entry ? themeRow.entry.colHilight : "#ffffff"
                                    }
                                    Rectangle {
                                        width: 10
                                        height: 10
                                        radius: 5
                                        color: themeRow.entry ? themeRow.entry.colSelect : "#222222"
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: themeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: editor.draftTheme = themeRow.modelData
                        }
                    }
                }
            }
        }
    }

    Item {
        id: previewStage
        width: editor.width
        height: editor.height
        x: (editor.previewCenterX - editor.width / 2) * editor.progress
        y: (editor.previewCenterY - editor.height / 2) * editor.progress
        scale: 1 + (editor.previewScale - 1) * editor.progress
        transformOrigin: Item.Center

        ClippingRectangle {
            id: previewFrame
            anchors.fill: parent
            radius: Math.max(12, Config.data.rounding * 2) * editor.progress / Math.max(0.01, previewStage.scale)
            color: "transparent"
            border.color: "transparent"
            border.width: 0

            Image {
                anchors.fill: parent
                source: editor.previewSource
                sourceSize: Qt.size(480, 270)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            Image {
                anchors.fill: parent
                source: editor.previewSource
                mipmap: true
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        Shape {
            id: previewContour
            anchors.fill: parent
            opacity: editor.progress
            layer.enabled: true
            layer.samples: 5
            preferredRendererType: Shape.CurveRenderer

            readonly property real invScale: 1 / Math.max(0.01, previewStage.scale)
            readonly property real rim: Math.max(6, 10 * invScale)
            readonly property real shoulder: 40 * invScale
            readonly property real drop: 26 * invScale
            readonly property real flare: 42 * invScale
            readonly property real notchW: Math.min(width * 0.34, 420 * invScale)
            readonly property real cornerR: (Config.data.frameRadius || 0) * invScale
            readonly property string innerPath: editor.buildInnerContourPath(width, height, rim, shoulder, drop, flare, notchW, cornerR, false)
            readonly property string wrappedPath: editor.buildWrappedFramePath(width, height, rim, shoulder, drop, flare, notchW, cornerR, false)

            ShapePath {
                fillRule: ShapePath.WindingFill
                fillColor: editor.previewBg
                strokeWidth: -1

                PathSvg {
                    path: previewContour.wrappedPath
                }
            }

            ShapePath {
                strokeColor: editor.previewAccent
                strokeWidth: Math.max(1.5, (Config.data.borderSize || 1.5) * previewContour.invScale)
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathSvg {
                    path: previewContour.innerPath
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: editor.editing
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: editor.cancel()
        }
    }

    Item {
        id: rightWallpaperColumn
        width: editor.sideColumnWidth
        height: editor.availableHeight
        x: editor.width - editor.outerMargin - width + (1 - editor.progress) * (editor.sideColumnWidth + editor.outerMargin)
        y: editor.outerMargin + editor.topBarHeight + 16
        opacity: editor.progress

        Shape {
            anchors.fill: parent
            layer.enabled: true
            layer.samples: 5
            preferredRendererType: Shape.CurveRenderer
            transform: Scale {
                origin.x: width / 2
                xScale: -1
            }

            readonly property real cornerR: Config.data.frameRadius || 0
            readonly property string innerPath: editor.buildInnerContourPath(width, height, 6, 32, 16, 22, Math.min(width * 0.55, 120), cornerR, true)
            readonly property string wrappedPath: editor.buildWrappedFramePath(width, height, 6, 32, 16, 22, Math.min(width * 0.55, 120), cornerR, true)

            ShapePath {
                fillRule: ShapePath.WindingFill
                fillColor: editor.previewBg
                strokeWidth: -1

                PathSvg {
                    path: parent.wrappedPath
                }
            }

            ShapePath {
                strokeColor: editor.previewAccent
                strokeWidth: Config.data.borderSize || 1.5
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathSvg {
                    path: parent.innerPath
                }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: 24
            anchors.bottomMargin: 22
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                StyledText {
                    Layout.fillWidth: true
                    text: "Wallpapers"
                    color: editor.previewAccent
                    size: 13
                    elide: Text.ElideRight
                }

                Rectangle {
                    width: 30
                    height: 28
                    radius: 5
                    color: dirBtnMouse.containsMouse ? editor.previewSelect : editor.previewBg
                    border.color: dirBtnMouse.containsMouse ? editor.previewAccent : editor.previewMuted
                    border.width: 1

                    StyledText {
                        anchors.centerIn: parent
                        text: ""
                        color: editor.previewAccent
                        size: 11
                    }

                    MouseArea {
                        id: dirBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: folderPicker.openPicker(editor.wallpaperDir)
                    }
                }
            }

            RowLayout {
                id: sourceBtnRow
                Layout.alignment: Qt.AlignHCenter
                spacing: 8

                Rectangle {
                    width: 110
                    height: 28
                    radius: 6
                    color: editor.tab === 0
                        ? editor.previewAccent
                        : (customTabMouse.containsMouse ? editor.previewSelect : editor.previewBg)
                    border.color: editor.tab === 0 || customTabMouse.containsMouse ? editor.previewAccent : editor.previewMuted
                    border.width: 1

                    StyledText {
                        anchors.centerIn: parent
                        text: "Custom"
                        color: editor.tab === 0 ? editor.previewBg : editor.previewText
                        size: 11
                    }

                    MouseArea {
                        id: customTabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: editor.tab = 0
                    }
                }

                Rectangle {
                    width: 110
                    height: 28
                    radius: 6
                    color: editor.tab === 1
                        ? editor.previewAccent
                        : (themeTabMouse.containsMouse ? editor.previewSelect : editor.previewBg)
                    border.color: editor.tab === 1 || themeTabMouse.containsMouse ? editor.previewAccent : editor.previewMuted
                    border.width: 1

                    StyledText {
                        anchors.centerIn: parent
                        text: "Theme"
                        color: editor.tab === 1 ? editor.previewBg : editor.previewText
                        size: 11
                    }

                    MouseArea {
                        id: themeTabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: editor.tab = 1
                    }
                }
            }

            DividerLine {
                Layout.fillWidth: true
            }

            ListView {
                id: wallpaperListView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 10
                boundsBehavior: Flickable.StopAtBounds
                model: editor.tab === 0 ? editor.wallpaperList : editor.themeWallpaperList

                StyledText {
                    anchors.centerIn: parent
                    visible: wallpaperListView.count === 0
                    text: "No wallpapers found"
                    color: editor.previewMuted
                    size: 11
                }

                delegate: Item {
                    id: wallCell
                    required property string modelData
                    readonly property bool isSelected: editor.selectedWallpaper === modelData

                    width: wallpaperListView.width
                    height: Math.round(width * 9 / 16)

                    Rectangle {
                        anchors.fill: parent
                        radius: Math.max(8, Config.data.rounding)
                        color: "transparent"
                        border.color: wallCell.isSelected || wallMouse.containsMouse ? editor.previewAccent : editor.previewMuted
                        border.width: wallCell.isSelected ? 2 : 1

                        ClippingRectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: Math.max(6, Config.data.rounding)
                            color: "transparent"

                            Image {
                                anchors.fill: parent
                                source: "file://" + wallCell.modelData
                                fillMode: Image.PreserveAspectCrop
                                sourceSize.width: 480
                                sourceSize.height: 270
                                asynchronous: true
                            }
                        }

                        MouseArea {
                            id: wallMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: editor.draftWallpaper = wallCell.modelData
                        }
                    }
                }
            }
        }
    }

    FolderPicker {
        id: folderPicker
        panelBg: editor.previewBg
        panelText: editor.previewText
        panelHilight: editor.previewHilight
        panelSelect: editor.previewSelect
        panelAccent: editor.previewAccent
        panelMuted: editor.previewMuted
        onFolderSelected: folderPath => {
            if (typeof Config.updateWallpaperDir === "function")
                Config.updateWallpaperDir("file://" + folderPath)
            else
                Config.data.wallpaperDir = "file://" + folderPath
            scanWallpapers.running = false
            scanWallpapers.running = true
        }
    }
}
