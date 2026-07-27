import Quickshell
import Quickshell.Hyprland
import QtQuick
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.UPower
import "../services/Colors"
import "../services/StateService"
import "../services/BluetoothAgentService"
import QtQuick.Controls
   

Loader {
    active: StateService.bluetoothOpen
    sourceComponent: PanelWindow {
        id: bluetoothPanel

        exclusiveZone: 0
        anchors.right: true
        anchors.top: true
        implicitHeight: 370
        implicitWidth: 720
        color: "transparent"

        // not the best (consumes first click to close menu)
        HyprlandFocusGrab {
            active: true
            windows: [bluetoothPanel]
            onCleared: StateService.bluetoothOpen = false
        }
        
        
        Component.onDestruction: {
            Bluetooth.defaultAdapter.discovering = false
        }

        Rectangle {
            id: bluetoothWindow
            property var upowerDevices: UPower.devices.values

            function normalizePercent(value) {
                if (value === undefined || value === null)
                    return -1

                let percent = Number(value)
                if (isNaN(percent))
                    return -1

                if (percent <= 1)
                    percent = percent * 100

                return Math.round(Math.max(0, Math.min(100, percent)))
            }

            function upowerBatteryPercent(device) {
                if (!device || !device.address)
                    return -1

                let address = device.address.toLowerCase()
                for (let upowerDevice of upowerDevices) {
                    if (!upowerDevice || !upowerDevice.nativePath)
                        continue

                    let nativePath = upowerDevice.nativePath.toLowerCase()
                    if (nativePath.includes(address))
                        return normalizePercent(upowerDevice.percentage)
                }

                return -1
            }

            height: parent.height - 20
            width: parent.width - 20
            anchors {
                right: parent.right
                top: parent.top
                margins: 20
            }
            radius: 20
            color: Colors.main

            Text {
                text: "Bluetooth devices"
                color: Colors.foreground
                anchors{
                    left: parent.left
                    top: parent.top
                    margins: 20
                }
                font.pixelSize: 20
                font.weight: 700
            }

            Text {
                text: BluetoothAgentService.ready ? "Agent ready" : `Agent ${BluetoothAgentService.status}`
                color: BluetoothAgentService.ready ? Colors.accent : Colors.warning
                anchors {
                    right: scanButton.left
                    top: parent.top
                    topMargin: 24
                    rightMargin: 12
                }
                font.pixelSize: 14
                font.weight: 600
            }

            Rectangle {
                id: scanButton
                height: 34
                width: 132
                radius: 8
                color: Bluetooth.defaultAdapter.discovering ? Colors.accent : Colors.background
                border.color: Bluetooth.defaultAdapter.discovering ? Colors.foreground : Colors.accent
                border.width: 1
                anchors {
                    right: parent.right
                    top: parent.top
                    margins: 20
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 8

                    Rectangle {
                        width: 8
                        height: 8
                        radius: 4
                        anchors.verticalCenter: parent.verticalCenter
                        color: Bluetooth.defaultAdapter.discovering ? Colors.foreground : Colors.foregroundDark
                    }

                    Text {
                        text: Bluetooth.defaultAdapter.discovering ? "Scanning" : "Scan"
                        color: Colors.foreground
                        font.pixelSize: 14
                        font.weight: 700
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Bluetooth.defaultAdapter.discovering = !Bluetooth.defaultAdapter.discovering
                }
            }

            Rectangle {
                id: pairingPrompt
                visible: BluetoothAgentService.pendingRequest !== null
                z: 10
                width: parent.width - 40
                height: 110
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    margins: 20
                }
                radius: 12
                color: Colors.background
                border.color: Colors.accent
                border.width: 1

                property var request: BluetoothAgentService.pendingRequest

                Column {
                    anchors {
                        left: parent.left
                        right: actions.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: 16
                        rightMargin: 16
                    }
                    spacing: 6

                    Text {
                        text: pairingPrompt.request ? pairingPrompt.request.device.name : ""
                        color: Colors.foreground
                        font.pixelSize: 16
                        font.weight: 700
                        elide: Text.ElideRight
                        width: parent.width
                    }

                    Text {
                        text: {
                            if (!pairingPrompt.request)
                                return ""
                            if (pairingPrompt.request.passkey)
                                return `Confirm passkey ${pairingPrompt.request.passkey}`
                            if (pairingPrompt.request.kind === "request-passkey")
                                return "Enter passkey on the device"
                            if (pairingPrompt.request.kind === "request-pincode")
                                return "Enter PIN code"
                            if (pairingPrompt.request.uuid)
                                return `Authorize service ${pairingPrompt.request.uuid}`
                            return pairingPrompt.request.kind
                        }
                        color: Colors.foregroundDark
                        font.pixelSize: 14
                        elide: Text.ElideRight
                        width: parent.width
                    }

                    TextField {
                        id: pairingInput
                        visible: pairingPrompt.request && (pairingPrompt.request.kind === "request-passkey" || pairingPrompt.request.kind === "request-pincode")
                        width: Math.min(parent.width, 240)
                        height: 32
                        placeholderText: pairingPrompt.request && pairingPrompt.request.kind === "request-passkey" ? "000000" : "PIN"
                        color: Colors.foreground
                        selectByMouse: true
                    }
                }

                Row {
                    id: actions
                    anchors {
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        rightMargin: 16
                    }
                    spacing: 8

                    Rectangle {
                        width: 86
                        height: 34
                        radius: 8
                        color: Colors.warning

                        Text {
                            anchors.centerIn: parent
                            text: "Reject"
                            color: Colors.foreground
                            font.weight: 700
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: BluetoothAgentService.reject()
                        }
                    }

                    Rectangle {
                        width: 86
                        height: 34
                        radius: 8
                        color: Colors.accent

                        Text {
                            anchors.centerIn: parent
                            text: "Accept"
                            color: Colors.foreground
                            font.weight: 700
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: BluetoothAgentService.accept(pairingInput.visible ? pairingInput.text : undefined)
                        }
                    }
                }
            }

            ScrollView {
                id: devicesScroll
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    bottom: parent.bottom
                    topMargin: 56
                    leftMargin: 20
                    rightMargin: 20
                    bottomMargin: 20
                }
                clip: true
                
                Column {
                    width: devicesScroll.availableWidth
                    spacing: 18

                    Component {
                        id: deviceRowComponent

                        Rectangle {
                            id: deviceRow
                            property var device: parent.device
                            property bool pairedSection: parent.pairedSection
                            property int batteryPercent: device.batteryAvailable ? bluetoothWindow.normalizePercent(device.battery) : bluetoothWindow.upowerBatteryPercent(device)
                            property bool hasBattery: batteryPercent >= 0
                            property string copiedField: ""
                            width: parent.width
                            height: 48
                            radius: 8
                            color: Colors.background

                            function copyText(text, field) {
                                if (!text)
                                    return

                                copyProcess.command = ["wl-copy", text]
                                copyProcess.running = true
                                copiedField = field
                                copyFeedbackTimer.restart()
                            }

                            Process {
                                id: copyProcess
                            }

                            Timer {
                                id: copyFeedbackTimer
                                interval: 900
                                repeat: false
                                onTriggered: deviceRow.copiedField = ""
                            }

                            Text {
                                id: deviceName
                                text: device.name || device.address
                                color: deviceRow.copiedField === "name" ? Colors.accent : Colors.foreground
                                anchors {
                                    left: parent.left
                                    top: parent.top
                                    leftMargin: 12
                                    topMargin: 7
                                    right: deviceActions.left
                                    rightMargin: 12
                                }
                                font.pixelSize: 15
                                font.weight: 700
                                elide: Text.ElideRight

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: deviceRow.copyText(device.address, "name")
                                }
                            }

                            Text {
                                id: deviceAddress
                                text: `${device.address}${device.connected ? "  ·  connected" : ""}`
                                color: deviceRow.copiedField === "address" ? Colors.accent : device.connected ? Colors.accent : Colors.foregroundDark
                                anchors {
                                    left: deviceName.left
                                    top: deviceName.bottom
                                    topMargin: 2
                                    right: deviceActions.left
                                    rightMargin: 12
                                }
                                font.pixelSize: 12
                                elide: Text.ElideRight

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: deviceRow.copyText(device.address, "address")
                                }
                            }

                            Row {
                                id: deviceActions
                                anchors {
                                    right: parent.right
                                    verticalCenter: parent.verticalCenter
                                    rightMargin: 10
                                }
                                spacing: 8

                                BatteryIndicator {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: deviceRow.hasBattery
                                    percent: deviceRow.batteryPercent
                                    backgroundColor: Colors.background
                                }

                                Rectangle {
                                    width: 86
                                    height: 30
                                    radius: 7
                                    color: device.connected ? Colors.warning : Colors.accent

                                    Text {
                                        anchors.centerIn: parent
                                        text: device.connected ? "Disconnect" : "Connect"
                                        color: Colors.foreground
                                        font.pixelSize: 12
                                        font.weight: 700
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (device.connected)
                                                device.disconnect()
                                            else
                                                device.connect()
                                        }
                                    }
                                }

                                Rectangle {
                                    width: pairedSection ? 72 : 56
                                    height: 30
                                    radius: 7
                                    color: pairedSection ? Colors.main : Colors.background
                                    border.color: pairedSection ? Colors.warning : Colors.accent
                                    border.width: 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: pairedSection ? "Forget" : "Pair"
                                        color: pairedSection ? Colors.warning : Colors.foreground
                                        font.pixelSize: 12
                                        font.weight: 700
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (pairedSection)
                                                device.forget()
                                            else
                                                device.pair()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        text: "Paired"
                        color: Colors.foregroundDark
                        font.pixelSize: 16
                        font.weight: 700
                    }
                
                    Column {
                        width: parent.width
                        spacing: 8
                        Repeater {
                            model: Bluetooth.defaultAdapter.devices

                            delegate: Loader {
                                width: parent.width
                                height: active && item ? item.height : 0
                                active: modelData.paired
                                sourceComponent: deviceRowComponent

                                property var device: modelData
                                property bool pairedSection: true
                            }
                        }
                    }

                    Text {
                        text: "Available"
                        color: Colors.foregroundDark
                        font.pixelSize: 16
                        font.weight: 700
                    }

                    Column {
                        width: parent.width
                        spacing: 8
                        Repeater {
                            model: Bluetooth.defaultAdapter.devices

                            delegate: Loader {
                                width: parent.width
                                height: active && item ? item.height : 0
                                active: !modelData.paired
                                sourceComponent: deviceRowComponent

                                property var device: modelData
                                property bool pairedSection: false
                            }
                        }
                    }
                }
            }
            
        }

    }
}   
