import Quickshell
import QtQuick
import Quickshell.Bluetooth
import "../services/Colors"
import "../services/StateService"
import "../services/BluetoothService"
import QtQuick.Controls
   

Loader {
    active: StateService.bluetoothOpen
    sourceComponent: PanelWindow {
        exclusiveZone: 0
        anchors.right: true
        anchors.top: true
        implicitHeight: 370
        implicitWidth: 720
        color: "transparent"
        
        
        Component.onDestruction: {
            Bluetooth.defaultAdapter.discovering = false
        }

        Rectangle {
            id: bluetoothWindow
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

            Rectangle{
                height: 30
                width: 30
                color: Bluetooth.defaultAdapter.discovering ? "white" : "black"
                MouseArea{
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: () => {
                        Bluetooth.defaultAdapter.discovering = !Bluetooth.defaultAdapter.discovering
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
                    spacing: 5
                    Text {
                        text: "Paired"
                        color: Colors.foregroundDark
                        font.pixelSize: 16
                        font.weight: 400
                    }
                
                
                    Column {
                        width: parent.width - 20
                        anchors{
                            right: parent.right
                            rightMargin: 10
                        }
                        spacing: 10
                        Repeater {
                            model: Bluetooth.defaultAdapter.devices

                            delegate: Rectangle {
                                id: deviceRow
                                required property var modelData
                                width: parent.width
                                height: 20
                                color: "transparent"
                                
                                Text{
                                    text: `${deviceRow.modelData.name} ${deviceRow.modelData.address}`
                                    color: Colors.foreground
                                    font.pixelSize: 16
                                    font.weight: 400
                                }

                                Rectangle{
                                    width: 20
                                    height: 20
                                    color: modelData.paired ? Colors.warning : "green"
                                    radius: 4
                                    anchors{
                                        right: parent.right
                                        top: parent.top
                                    }
                                    MouseArea{
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: () => {
                                            if(modelData.paired){
                                                modelData.forget()
                                            }else{
                                                modelData.pair()
                                            }
                                            
                                        }
                                    }
                                }

                                Rectangle{
                                    width: 20
                                    height: 20
                                    color: modelData.connected ? Colors.foreground : Colors.accent
                                    radius: 4
                                    anchors{
                                        right: parent.right
                                        top: parent.top
                                        rightMargin: 25
                                    }

                                    MouseArea{
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: () => {
                                            if(modelData.connected){
                                                modelData.disconnect()
                                            }else{
                                                modelData.connect()
                                            }
                                        }
                                    }
                                }
                                
                                
                            }
                        }
                    }
                }
            }
            
        }

    }
}   



