import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import QtQuick
import QtQuick.Controls
import "../services/Colors"
import "../services/StateService"

Loader {
    active: StateService.networkOpen

    sourceComponent: PanelWindow {
        id: networkPanel

        property var wifiDevice: {
            const devices = Networking.devices.values
            for (let device of devices) {
                if (device.type === DeviceType.Wifi)
                    return device
            }
            return null
        }
        property var wiredDevice: {
            const devices = Networking.devices.values
            for (let device of devices) {
                if (device.type === DeviceType.Wired)
                    return device
            }
            return null
        }
        property var pendingNetwork: null
        property string statusMessage: ""
        property bool statusIsError: false

        function securityLabel(network) {
            if (!network)
                return ""

            switch (network.security) {
            case WifiSecurityType.Open:
                return "Open"
            case WifiSecurityType.Owe:
                return "Enhanced open"
            case WifiSecurityType.Sae:
                return "WPA3"
            case WifiSecurityType.Wpa2Psk:
                return "WPA2"
            case WifiSecurityType.WpaPsk:
                return "WPA"
            case WifiSecurityType.Wpa2Eap:
            case WifiSecurityType.WpaEap:
            case WifiSecurityType.Wpa3SuiteB192:
                return "Enterprise"
            case WifiSecurityType.StaticWep:
            case WifiSecurityType.DynamicWep:
                return "WEP"
            default:
                return WifiSecurityType.toString(network.security)
            }
        }

        function supportsPassword(network) {
            return network.security === WifiSecurityType.Sae
                || network.security === WifiSecurityType.Wpa2Psk
                || network.security === WifiSecurityType.WpaPsk
        }

        function beginConnect(network) {
            statusMessage = ""

            if (network.connected) {
                network.disconnect()
            } else if (network.known || network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe) {
                network.connect()
            } else if (supportsPassword(network)) {
                pendingNetwork = network
                passwordInput.text = ""
                passwordInput.forceActiveFocus()
            } else {
                showStatus("This security type is not supported yet", true)
            }
        }

        function showStatus(message, isError) {
            statusMessage = message
            statusIsError = isError
            statusTimer.restart()
        }

        exclusiveZone: 0
        anchors.right: true
        anchors.top: true
        implicitWidth: 620
        implicitHeight: 500
        color: "transparent"

        Component.onCompleted: {
            if (wifiDevice)
                wifiDevice.scannerEnabled = true
        }

        onWifiDeviceChanged: {
            if (wifiDevice && StateService.networkOpen)
                wifiDevice.scannerEnabled = true
        }

        Component.onDestruction: {
            if (wifiDevice)
                wifiDevice.scannerEnabled = false
        }

        HyprlandFocusGrab {
            active: true
            windows: [networkPanel]
            onCleared: StateService.networkOpen = false
        }

        Timer {
            id: statusTimer
            interval: 3500
            onTriggered: networkPanel.statusMessage = ""
        }

        Rectangle {
            id: networkWindow
            anchors {
                fill: parent
                leftMargin: 20
                topMargin: 20
            }
            radius: 20
            color: Colors.main

            Text {
                id: title
                anchors {
                    left: parent.left
                    top: parent.top
                    leftMargin: 20
                    topMargin: 20
                }
                text: "Network"
                color: Colors.foreground
                font.pixelSize: 20
                font.weight: 700
            }

            Text {
                anchors {
                    left: title.right
                    verticalCenter: title.verticalCenter
                    leftMargin: 12
                }
                visible: networkPanel.statusMessage !== ""
                width: Math.max(0, wifiToggle.x - x - 16)
                text: networkPanel.statusMessage
                color: networkPanel.statusIsError ? Colors.warning : Colors.accent
                font.pixelSize: 13
                elide: Text.ElideRight
            }

            Rectangle {
                id: wifiToggle
                anchors {
                    right: parent.right
                    top: parent.top
                    rightMargin: 20
                    topMargin: 16
                }
                width: 116
                height: 34
                radius: 8
                color: Networking.wifiEnabled ? Colors.accent : Colors.background
                border.color: Networking.wifiEnabled ? Colors.foreground : Colors.foregroundDark
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: Networking.wifiEnabled ? "Wi-Fi on" : "Wi-Fi off"
                    color: Colors.foreground
                    font.pixelSize: 14
                    font.weight: 700
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                }
            }

            ScrollView {
                id: networksScroll
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    bottom: parent.bottom
                    leftMargin: 20
                    rightMargin: 20
                    topMargin: 62
                    bottomMargin: passwordPrompt.visible ? 136 : 20
                }
                clip: true

                Column {
                    width: networksScroll.availableWidth
                    spacing: 10

                    Rectangle {
                        width: parent.width
                        height: 48
                        radius: 8
                        color: Colors.background
                        visible: networkPanel.wiredDevice !== null

                        Column {
                            anchors {
                                left: parent.left
                                verticalCenter: parent.verticalCenter
                                leftMargin: 12
                            }
                            spacing: 2

                            Text {
                                text: networkPanel.wiredDevice ? networkPanel.wiredDevice.name : "Wired"
                                color: Colors.foreground
                                font.pixelSize: 14
                                font.weight: 700
                            }

                            Text {
                                text: {
                                    if (!networkPanel.wiredDevice)
                                        return ""
                                    if (!networkPanel.wiredDevice.hasLink)
                                        return "Cable disconnected"
                                    return networkPanel.wiredDevice.connected
                                        ? `Connected · ${networkPanel.wiredDevice.linkSpeed} Mb/s`
                                        : "Cable connected"
                                }
                                color: networkPanel.wiredDevice && networkPanel.wiredDevice.connected ? Colors.accent : Colors.foregroundDark
                                font.pixelSize: 12
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        height: 30

                        Text {
                            width: parent.width - scanButton.width
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Wi-Fi networks"
                            color: Colors.foregroundDark
                            font.pixelSize: 16
                            font.weight: 700
                        }

                        Rectangle {
                            id: scanButton
                            width: 92
                            height: 30
                            radius: 7
                            color: Colors.background
                            border.color: Colors.accent
                            border.width: 1
                            opacity: networkPanel.wifiDevice && Networking.wifiEnabled ? 1 : 0.45

                            Text {
                                anchors.centerIn: parent
                                text: networkPanel.wifiDevice && networkPanel.wifiDevice.scannerEnabled ? "Scanning" : "Scan"
                                color: Colors.foreground
                                font.pixelSize: 12
                                font.weight: 700
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: networkPanel.wifiDevice && Networking.wifiEnabled
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: networkPanel.wifiDevice.scannerEnabled = !networkPanel.wifiDevice.scannerEnabled
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        visible: !networkPanel.wifiDevice || !Networking.wifiEnabled
                        text: networkPanel.wifiDevice ? "Wi-Fi is disabled" : "No Wi-Fi adapter found"
                        color: Colors.foregroundDark
                        font.pixelSize: 14
                        horizontalAlignment: Text.AlignHCenter
                        topPadding: 30
                    }

                    Repeater {
                        model: networkPanel.wifiDevice && Networking.wifiEnabled ? networkPanel.wifiDevice.networks : null

                        delegate: Rectangle {
                            id: networkRow
                            required property var modelData
                            property var network: modelData

                            width: parent.width
                            height: 54
                            radius: 8
                            color: Colors.background
                            border.color: network.connected ? Colors.accent : "transparent"
                            border.width: 1

                            Row {
                                id: signalBars
                                anchors {
                                    left: parent.left
                                    verticalCenter: parent.verticalCenter
                                    leftMargin: 12
                                }
                                height: 26
                                spacing: 3

                                Repeater {
                                    model: 4

                                    Rectangle {
                                        required property int index
                                        anchors.bottom: parent.bottom
                                        width: 4
                                        height: 7 + index * 5
                                        radius: 2
                                        color: networkRow.network.signalStrength >= (index + 1) * 0.22
                                            ? Colors.accent : Colors.foregroundDark
                                        opacity: networkRow.network.signalStrength >= (index + 1) * 0.22 ? 1 : 0.35
                                    }
                                }
                            }

                            Column {
                                anchors {
                                    left: signalBars.right
                                    right: actions.left
                                    verticalCenter: parent.verticalCenter
                                    leftMargin: 12
                                    rightMargin: 12
                                }
                                spacing: 3

                                Text {
                                    width: parent.width
                                    text: networkRow.network.name || "Hidden network"
                                    color: Colors.foreground
                                    font.pixelSize: 14
                                    font.weight: 700
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: {
                                        if (networkRow.network.stateChanging)
                                            return ConnectionState.toString(networkRow.network.state)
                                        if (networkRow.network.connected)
                                            return "Connected"
                                        const saved = networkRow.network.known ? " · saved" : ""
                                        return `${networkPanel.securityLabel(networkRow.network)}${saved}`
                                    }
                                    color: networkRow.network.connected ? Colors.accent : Colors.foregroundDark
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                            }

                            Row {
                                id: actions
                                anchors {
                                    right: parent.right
                                    verticalCenter: parent.verticalCenter
                                    rightMargin: 10
                                }
                                spacing: 7

                                Rectangle {
                                    width: 92
                                    height: 30
                                    radius: 7
                                    color: networkRow.network.connected ? Colors.warning : Colors.accent
                                    opacity: networkRow.network.stateChanging ? 0.5 : 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: networkRow.network.connected ? "Disconnect"
                                            : networkRow.network.stateChanging ? "Working..." : "Connect"
                                        color: Colors.foreground
                                        font.pixelSize: 12
                                        font.weight: 700
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !networkRow.network.stateChanging
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: networkPanel.beginConnect(networkRow.network)
                                    }
                                }

                                Rectangle {
                                    visible: networkRow.network.known
                                    width: visible ? 58 : 0
                                    height: 30
                                    radius: 7
                                    color: Colors.main
                                    border.color: Colors.warning
                                    border.width: 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: "Forget"
                                        color: Colors.warning
                                        font.pixelSize: 12
                                        font.weight: 700
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: networkRow.network.forget()
                                    }
                                }
                            }

                            Connections {
                                target: networkRow.network

                                function onConnectionFailed(reason) {
                                    networkPanel.showStatus(`Connection failed: ${ConnectionFailReason.toString(reason)}`, true)
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                id: passwordPrompt
                visible: networkPanel.pendingNetwork !== null
                z: 10
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    margins: 20
                }
                height: 104
                radius: 12
                color: Colors.background
                border.color: Colors.accent
                border.width: 1

                Column {
                    anchors {
                        left: parent.left
                        right: promptActions.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: 16
                        rightMargin: 16
                    }
                    spacing: 7

                    Text {
                        width: parent.width
                        text: networkPanel.pendingNetwork ? `Password for ${networkPanel.pendingNetwork.name}` : ""
                        color: Colors.foreground
                        font.pixelSize: 14
                        font.weight: 700
                        elide: Text.ElideRight
                    }

                    TextField {
                        id: passwordInput
                        width: Math.min(parent.width, 280)
                        height: 34
                        placeholderText: "Wi-Fi password"
                        color: Colors.foreground
                        echoMode: TextInput.Password
                        selectByMouse: true
                        onAccepted: connectButton.doConnect()
                    }
                }

                Row {
                    id: promptActions
                    anchors {
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        rightMargin: 16
                    }
                    spacing: 8

                    Rectangle {
                        width: 76
                        height: 34
                        radius: 8
                        color: Colors.main

                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            color: Colors.foreground
                            font.weight: 700
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: networkPanel.pendingNetwork = null
                        }
                    }

                    Rectangle {
                        id: connectButton
                        width: 86
                        height: 34
                        radius: 8
                        color: Colors.accent

                        function doConnect() {
                            if (!networkPanel.pendingNetwork || passwordInput.text.length < 8)
                                return

                            networkPanel.pendingNetwork.connectWithPsk(passwordInput.text)
                            networkPanel.pendingNetwork = null
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "Connect"
                            color: Colors.foreground
                            font.weight: 700
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: connectButton.doConnect()
                        }
                    }
                }
            }
        }
    }
}
