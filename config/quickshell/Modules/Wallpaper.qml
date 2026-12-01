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
                        radialMenu.showAt(mouse.x, mouse.y)
                    else
                        radialMenu.setShown(false)
                }
            }

            RadialMenu {
                id: radialMenu

                entries: [
                    { id: "edit", label: "Edit Desktop", icon: "✎" }
                ]

                onEntryTriggered: entryId => {
                    if (entryId === "edit")
                        desktopEditor.openEditor()
                }
            }
        }

        DesktopEditor {
            id: desktopEditor
            screen: root.modelData
        }
    }
}
