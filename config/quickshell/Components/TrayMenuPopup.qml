import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Components
import qs.Themes

PopupWindow {
    id: root

    property var menu: null
    property Item targetItem: null
    property var parentWindow: null

    visible: false
    color: "transparent"
    implicitWidth: Math.max(180, menuColumn.implicitWidth + 12)
    implicitHeight: menuColumn.implicitHeight + 12

    anchor.window: parentWindow
    anchor.rect: {
        if (!targetItem || !parentWindow || !parentWindow.contentItem) {
            return Qt.rect(0, 0, 0, 0);
        }
        const pos = targetItem.mapToItem(parentWindow.contentItem, 0, 0);
        return Qt.rect(pos.x, pos.y + targetItem.height + 4, targetItem.width, 0);
    }
    anchor.edges: Edges.Bottom | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right

    function openFor(itemMenu, item, window) {
        if (!itemMenu || !item || !window) {
            return;
        }
        if (root.visible && root.targetItem === item) {
            closeMenu();
            return;
        }
        menu = itemMenu;
        targetItem = item;
        parentWindow = window;
        visible = true;
        anchor.updateAnchor();
        menuScope.forceActiveFocus();
    }

    function closeMenu() {
        visible = false;
        targetItem = null;
        menu = null;
    }

    QsMenuOpener {
        id: menuOpener
        menu: root.menu
    }

    StyledRect {
        anchors.fill: parent

        FocusScope {
            id: menuScope
            anchors.fill: parent
            focus: true

            onActiveFocusChanged: {
                if (!activeFocus && root.visible) {
                    closeTimer.restart();
                } else {
                    closeTimer.stop();
                }
            }

            Timer {
                id: closeTimer
                interval: 50
                onTriggered: {
                    if (!menuScope.activeFocus && root.visible) {
                        root.closeMenu();
                    }
                }
            }

            ColumnLayout {
                id: menuColumn
                anchors.fill: parent
                anchors.margins: 6
                spacing: 2

                Repeater {
                    model: menuOpener.children

                    delegate: Rectangle {
                        required property var modelData

                        Layout.fillWidth: true
                        Layout.preferredHeight: modelData.isSeparator ? 1 : 28
                        radius: modelData.isSeparator ? 0 : Math.min(6, Math.max(0, Config.data.rounding - 4))
                        color: modelData.isSeparator
                            ? Theme.colAccent
                            : (entryArea.containsMouse ? Theme.colAccent : "transparent")
                        opacity: modelData.enabled || modelData.isSeparator ? 1 : 0.45

                        MouseArea {
                            id: entryArea
                            anchors.fill: parent
                            enabled: !modelData.isSeparator && modelData.enabled
                            hoverEnabled: true

                            onClicked: {
                                modelData.triggered();
                                root.closeMenu();
                            }
                        }

                        Text {
                            visible: !modelData.isSeparator
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            text: modelData.text + (modelData.hasChildren ? " >" : "")
                            color: entryArea.containsMouse ? Theme.colBg : Theme.colText
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
