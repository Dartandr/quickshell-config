import Quickshell
import QtQuick
import Quickshell.Services.UPower

Item{
    id: battery
    property int percent: UPower.displayDevice.percentage * 100

    anchors.verticalCenter: parent.verticalCenter
    width: indicator.width
    height:20
    visible:true

    BatteryIndicator {
        id: indicator
        percent: battery.percent
        charging: !UPower.onBattery
        showChargingIcon: true
    }
}
