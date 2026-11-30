import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Components
import qs.Themes

PanelWindow {
    id: picker

    property bool open: false
    property string initialDir: ""
    property string currentDir: ""
    property var dirs: []
    property string errorText: ""

    property color panelBg: Theme.colBg
    property color panelText: Theme.colText
    property color panelHilight: Theme.colHilight
    property color panelSelect: Theme.colSelect
    property color panelAccent: Theme.colAccent
    property color panelMuted: Theme.colMuted
    property real borderSize: Config.data.borderSize || 1.5
    property real rounding: Config.data.rounding || 10

    signal folderSelected(string folderPath)

    function normalizeDir(path: string): string {
        if (!path || path.trim() === "")
            return Quickshell.env("HOME") || "/"
        let clean = path.trim()
        if (clean.startsWith("file://"))
            clean = clean.slice(7)
        if (clean.startsWith("~/")) {
            const home = Quickshell.env("HOME") || ""
            clean = home + clean.slice(1)
        } else if (clean === "~") {
            clean = Quickshell.env("HOME") || "/"
        }
        if (clean.length > 1 && clean.endsWith("/"))
            clean = clean.slice(0, -1)
        return clean.length > 0 ? clean : "/"
    }

    function navigateTo(targetPath: string) {
        errorText = ""
        currentDir = normalizeDir(targetPath)
        scanDirs.running = false
        scanDirs.running = true
    }

    function openPicker(startDir: string) {
        const start = startDir && startDir.length > 0 ? startDir : initialDir
        navigateTo(start)
        open = true
    }

    function closePicker() {
        open = false
    }

    function parseDirs(rawOutput: string): var {
        const lines = rawOutput.split("\n").map(line => line.trim()).filter(line => line.length > 0)
        const filtered = lines.filter(fullPath => {
            if (fullPath === picker.currentDir)
                return false
            const slashIdx = fullPath.lastIndexOf("/")
            const name = slashIdx >= 0 ? fullPath.slice(slashIdx + 1) : fullPath
            return name.length > 0 && !name.startsWith(".")
        })
        filtered.sort((a, b) => {
            const nameA = a.slice(a.lastIndexOf("/") + 1).toLowerCase()
            const nameB = b.slice(b.lastIndexOf("/") + 1).toLowerCase()
            return nameA.localeCompare(nameB)
        })
        return filtered
    }

    visible: open
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    implicitWidth: 480
    implicitHeight: 440

    onOpenChanged: {
        if (open && (!currentDir || currentDir.length === 0)) {
            navigateTo(initialDir)
        }
    }

    Process {
        id: scanDirs
        command: ["find", "-L", picker.currentDir, "-mindepth", "1", "-maxdepth", "1", "-type", "d"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: picker.dirs = picker.parseDirs(text)
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    picker.errorText = text.trim()
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.max(10, picker.rounding)
        color: picker.panelBg
        border.color: picker.panelAccent
        border.width: picker.borderSize

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                StyledText {
                    Layout.fillWidth: true
                    text: "Select Folder"
                    color: picker.panelAccent
                    size: 13
                }

                Rectangle {
                    width: 48
                    height: 24
                    radius: 5
                    color: homeMouse.containsMouse ? picker.panelSelect : picker.panelBg
                    border.color: homeMouse.containsMouse ? picker.panelAccent : picker.panelMuted
                    border.width: 1

                    StyledText {
                        anchors.centerIn: parent
                        text: "Home"
                        color: picker.panelText
                        size: 10
                    }

                    MouseArea {
                        id: homeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: picker.navigateTo(Quickshell.env("HOME") || "/")
                    }
                }

                Rectangle {
                    width: 28
                    height: 24
                    radius: 5
                    color: closeMouse.containsMouse ? picker.panelSelect : picker.panelBg
                    border.color: closeMouse.containsMouse ? picker.panelAccent : picker.panelMuted
                    border.width: 1

                    StyledText {
                        anchors.centerIn: parent
                        text: "×"
                        color: picker.panelText
                        size: 13
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: picker.closePicker()
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    height: 28
                    radius: 5
                    color: picker.panelBg
                    border.color: pathInput.activeFocus ? picker.panelAccent : picker.panelMuted
                    border.width: 1

                    TextInput {
                        id: pathInput
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        verticalAlignment: TextInput.AlignVCenter
                        color: picker.panelText
                        selectedTextColor: picker.panelBg
                        selectionColor: picker.panelAccent
                        font.pixelSize: 11
                        clip: true
                        text: picker.currentDir
                        onAccepted: picker.navigateTo(text)
                    }
                }

                Rectangle {
                    width: 44
                    height: 28
                    radius: 5
                    color: goMouse.containsMouse ? picker.panelSelect : picker.panelBg
                    border.color: goMouse.containsMouse ? picker.panelAccent : picker.panelMuted
                    border.width: 1

                    StyledText {
                        anchors.centerIn: parent
                        text: "Go"
                        color: picker.panelAccent
                        size: 11
                    }

                    MouseArea {
                        id: goMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: picker.navigateTo(pathInput.text)
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                visible: picker.errorText.length > 0
                text: picker.errorText
                color: picker.panelHilight
                size: 10
                elide: Text.ElideRight
            }

            DividerLine {
                Layout.fillWidth: true
            }

            ListView {
                id: dirList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: picker.dirs

                StyledText {
                    anchors.centerIn: parent
                    visible: dirList.count === 0
                    text: "No subfolders"
                    color: picker.panelMuted
                    size: 11
                }

                delegate: Item {
                    required property string modelData
                    readonly property string baseName: {
                        const idx = modelData.lastIndexOf("/")
                        return idx >= 0 ? modelData.slice(idx + 1) : modelData
                    }

                    width: dirList.width
                    height: 34

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: rowMouse.containsMouse ? picker.panelSelect : "transparent"
                        border.color: rowMouse.containsMouse ? picker.panelAccent : picker.panelMuted
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            StyledText {
                                text: ""
                                color: picker.panelAccent
                                size: 12
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: baseName
                                color: picker.panelText
                                size: 12
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: picker.navigateTo(modelData)
                        }
                    }
                }
            }

            DividerLine {
                Layout.fillWidth: true
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Item {
                    Layout.fillWidth: true
                }

                Rectangle {
                    width: 120
                    height: 30
                    radius: 6
                    color: selectMouse.containsMouse ? picker.panelHilight : picker.panelAccent

                    StyledText {
                        anchors.centerIn: parent
                        text: "Use This Folder"
                        color: picker.panelBg
                        size: 11
                    }

                    MouseArea {
                        id: selectMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            picker.folderSelected(picker.currentDir)
                            picker.closePicker()
                        }
                    }
                }
            }
        }
    }
}
