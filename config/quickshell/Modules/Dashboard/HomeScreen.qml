import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.Components
import qs.Services
import qs.Themes

Rectangle {
    id: dashHomeScreen
    anchors.fill: parent
    color: "transparent"
    opacity: States.dashboardOpen && States.currentView === "home" ? 1 : 0
    visible: opacity > 0 && dashboard.monitorFocused

    property string selectedMenu: "calendar"
    property string displayedMenu: "calendar"
    property real menuOpacity: 1

    function selectMenu(name) {
        if (name === selectedMenu)
            return
        selectedMenu = name
        menuSwitch.restart()
    }

    SequentialAnimation {
        id: menuSwitch

        NumberAnimation {
            target: dashHomeScreen
            property: "menuOpacity"
            to: 0
            duration: 250
            easing.type: Easing.InOutCubic
        }

        ScriptAction {
            script: dashHomeScreen.displayedMenu = dashHomeScreen.selectedMenu
        }

        NumberAnimation {
            target: dashHomeScreen
            property: "menuOpacity"
            to: 1
            duration: 100
            easing.type: Easing.InOutCubic
        }
    }

    ColumnLayout {
        id: homeScreenColumn
        anchors.fill: parent
        visible: States.dashboardOpen && dashboard.monitorFocused

        RowLayout {
            id: buttonRow
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            spacing: 10

            StyledButton {
                id: calendarBtn
                icon: ""
                buttonWidth: 50
                buttonHeight: 35
                active: dashHomeScreen.selectedMenu === "calendar"
                onClicked: dashHomeScreen.selectMenu("calendar")
            }

            StyledButton {
                id: controlsBtn
                icon: ""
                buttonWidth: 50
                buttonHeight: 35
                active: dashHomeScreen.selectedMenu === "controls"
                onClicked: dashHomeScreen.selectMenu("controls")
            }

            StyledButton {
                id: systemStatsBtn
                icon: "󰊚"
                buttonWidth: 50
                buttonHeight: 35
                active: dashHomeScreen.selectedMenu === "performance"
                onClicked: dashHomeScreen.selectMenu("performance")
            }

            StyledButton {
                id: mediaBtn
                icon: "󰝚"
                buttonWidth: 50
                buttonHeight: 35
                active: dashHomeScreen.selectedMenu === "media"
                onClicked: dashHomeScreen.selectMenu("media")
            }

            StyledButton {
                id: notificationsBtn
                icon: ""
                buttonWidth: 50
                buttonHeight: 35
                active: dashHomeScreen.selectedMenu === "notifications"
                onClicked: dashHomeScreen.selectMenu("notifications")
            }
        }

        StyledRect {
            id: menuWindow
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 10
            color: "transparent"
            border.color: "transparent"
            opacity: dashHomeScreen.menuOpacity

            Calendar {
                id: calendar
                visible: dashHomeScreen.displayedMenu === "calendar"
            }

            Controls {
                id: controls
                visible: dashHomeScreen.displayedMenu === "controls"
            }

            Performance {
                id: performance
                visible: dashHomeScreen.displayedMenu === "performance"
            }

            MediaPlayer {
                id: dashboardMedia
                visible: dashHomeScreen.displayedMenu === "media"
            }

            NotificationPane {
                id: notificationPane
                visible: dashHomeScreen.displayedMenu === "notifications"
            }
        }
    }
}
