import Quickshell
import Quickshell.Wayland
import QtQuick
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.SystemTray
import "../services/Colors"
import "../services/StateService"
import "../services/HyprlandService"
import "../config/config.js" as Config

PanelWindow {
    id: barPanel
    property var thisScreen
    screen: thisScreen
    WlrLayershell.layer: WlrLayer.Top
    anchors.top: true
    anchors.right: true
    anchors.left: true
    implicitHeight: 40
    color: "transparent"
    Rectangle{
        anchors.fill: parent
        color: Colors.main
        topLeftRadius: 20
        topRightRadius: 20
        height: parent.implicitHeight

        //leftElements
        Row{
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 30
            spacing: 15
            Rectangle{
                anchors.verticalCenter: parent.verticalCenter
                height: 30
                width: 30
                color: "transparent"

                Image{
                    anchors.centerIn: parent
                    source: "../assets/icons/menu.svg"
                }

                MouseArea{
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: () => {
                        StateService.openMenu = !StateService.openMenu
                    }
                }

            }

            Column{
                Text{
                    text: HyprlandService.currentApp ? HyprlandService.currentApp : "Desktop"
                    font.pixelSize: 14
                    color: Colors.foregroundDark
                }
                Text{
                    text: HyprlandService.currentWindowName ? HyprlandService.currentWindowName : `Workspace ${Hyprland.focusedWorkspace.name}`
                    font.pixelSize: 14
                    color: Colors.foreground
                    font.weight: 500
                }
            }
        }

        // center Elements
        Row{
            anchors.centerIn: parent
            spacing: 25

            BarPerformance {}

            Row {
                spacing: 5
                // Workspaces initialization
                Repeater {
                    model: Hyprland.workspaces

                    Rectangle {
                        id: workspace
                        width: 30
                        height: 30
                        color: modelData.urgent ? Colors.warning : modelData.focused ? Colors.accent : Colors.background
                        visible: modelData.monitor.name === barPanel.screen.name && !modelData.name.includes("special")
                        radius: 15
                        Text{
                            anchors.centerIn: parent
                            text: modelData.name
                            color: Colors.foreground
                            font.weight: 700
                        }
                        MouseArea{
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: () => {
                                           Hyprland.dispatch(`hl.dsp.focus({ workspace = "${modelData.name}" })`)
                                       }
                        }
                    }
                }

            }
            BarDate{}
        }

        // right elements
        Row{
            anchors.right: parent.right
            anchors.rightMargin: 30
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            Lang{}

            Rectangle {
                id: networkIconRoot
                height: 30
                width: 25
                color: "transparent"

                Image {
                    anchors.centerIn: parent
                    width: 21
                    height: 21
                    source: "../assets/icons/network.svg"
                    opacity: Networking.wifiEnabled ? 1 : 0.45
                }

                Rectangle {
                    anchors {
                        right: parent.right
                        bottom: parent.bottom
                        rightMargin: 1
                        bottomMargin: 3
                    }
                    width: 7
                    height: 7
                    radius: 4
                    color: Networking.connectivity === NetworkConnectivity.Full ? Colors.accent
                        : Networking.connectivity === NetworkConnectivity.Limited || Networking.connectivity === NetworkConnectivity.Portal ? Colors.warning
                        : Colors.foregroundDark
                    border.color: Colors.main
                    border.width: 1
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const opening = !StateService.networkOpen
                        StateService.networkOpen = opening
                        if (opening)
                            StateService.bluetoothOpen = false
                    }
                }
            }
            
            Rectangle{
                id: bluetoothIconRoot
                height: 30
                width: 25
                color: "transparent"

                Image{
                    anchors.centerIn: parent
                    width: 20
                    height: 30
                    source: "../assets/icons/bluetooth.svg"
                }
                
                MouseArea{
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: () => {
                        const opening = !StateService.bluetoothOpen
                        StateService.bluetoothOpen = opening
                        if (opening)
                            StateService.networkOpen = false
                    }
                }

            }

            Loader {
                anchors.verticalCenter: parent.verticalCenter
                active: Config.config.battery
                sourceComponent: Battery{}
            }

            // Tray Initialization

            Repeater {
                model: SystemTray.items
                TrayElement{
                    parentPanel: barPanel
                    trayElement: modelData
                }
            }
        }

    }

}
