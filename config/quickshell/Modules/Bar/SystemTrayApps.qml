import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.Components
import qs.Services

RowLayout {
    id: trayRow
    spacing: 15

    TrayMenuPopup {
        id: trayMenu
    }

    Repeater {
        model: SystemTray.items

        delegate: MouseArea {
            id: trayItemArea
            required property var modelData

            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

            IconImage {
                anchors.fill: parent
                source: trayItemArea.modelData.icon ?? ""
            }

            onClicked: mouse => {
                if (mouse.button === Qt.LeftButton) {
                    trayMenu.closeMenu();
                    SystemTray.triggerItem(trayItemArea.modelData);
                } else if (mouse.button === Qt.RightButton) {
                    trayMenu.openFor(
                        trayItemArea.modelData.menu,
                        trayItemArea,
                        trayRow.QsWindow.window
                    );
                } else if (mouse.button === Qt.MiddleButton) {
                    trayMenu.closeMenu();
                    SystemTray.triggerSecondary(trayItemArea.modelData);
                }
            }
        }
    }
}
