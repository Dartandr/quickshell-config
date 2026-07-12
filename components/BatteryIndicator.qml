import QtQuick
import "../services/Colors"

Item {
    id: battery

    property int percent: 0
    property bool charging: false
    property bool showChargingIcon: false
    property color backgroundColor: Colors.main

    width: showChargingIcon && charging ? 58 : 43
    height: 20

    Rectangle {
        width: 40
        height: 20
        radius: 5
        border.width: 2
        border.color: Colors.foreground
        color: battery.backgroundColor
        anchors.left: parent.left
        anchors.top: parent.top

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.leftMargin: 4
            anchors.topMargin: 4
            width: 32 * Math.max(0, Math.min(100, battery.percent)) / 100
            height: 12
            radius: 2
            color: battery.percent < 21 ? "red" : battery.percent < 41 ? "orange" : "#19530A"
        }

        Text {
            text: battery.percent
            color: Colors.foreground
            anchors.centerIn: parent
            font.pixelSize: 12
            font.weight: 700
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: 40
        anchors.topMargin: 6
        color: Colors.foreground
        width: 3
        height: 8
        topRightRadius: 2
        bottomRightRadius: 2
    }

    Loader {
        active: battery.showChargingIcon && battery.charging
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: Image {
            height: 12
            width: 12
            source: "../assets/icons/thunder.svg"
        }
    }
}
