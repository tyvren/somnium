import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Components
import qs.Modules.Menus
import qs.Services
import qs.Themes

Variants {
    model: Quickshell.screens

    delegate: Item {
        id: root
        required property var modelData

        PanelWindow {
            id: backgroundLayer
            color: "transparent"
            screen: root.modelData

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Bottom

            Image {
                id: wallpaper
                anchors.fill: parent
                source: Theme.wallpaperPath
                mipmap: true
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton

                onPressed: mouse => {
                    if (mouse.button === Qt.RightButton)
                        desktopMenu.showAt(mouse.x, mouse.y)
                    else
                        desktopMenu.shown = false
                }
            }

            Rectangle {
                id: desktopMenu

                property bool shown: false

                width: editEntry.width + 16
                height: editEntry.height + 16
                color: Theme.colBg
                border.color: Theme.colMuted
                border.width: Config.data.borderSize
                radius: Config.data.rounding
                opacity: shown ? 1 : 0
                scale: shown ? 1 : 0.92
                transformOrigin: Item.TopLeft
                visible: opacity > 0

                function showAt(posX, posY) {
                    x = Math.min(posX, backgroundLayer.width - width - 8)
                    y = Math.min(posY, backgroundLayer.height - height - 8)
                    shown = true
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.OutCubic
                    }
                }

                StyledButton {
                    id: editEntry
                    anchors.centerIn: parent
                    text: "Edit Desktop"
                    buttonWidth: 160
                    buttonHeight: 34

                    onClicked: {
                        desktopMenu.shown = false
                        desktopEditor.openEditor()
                    }
                }
            }
        }

        DesktopEditor {
            id: desktopEditor
            screen: root.modelData
        }
    }
}
