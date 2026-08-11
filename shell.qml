
//@ pragma UseQApplication
import Quickshell
import "services/BluetoothAgentService"
import "components"

ShellRoot {
    property bool bluetoothAgentReady: BluetoothAgentService.ready

    Notifications {}
    ScreenOverlay {}
    Menu {}
    BluetoothMenu {}
    NetworkMenu {}

    VolumeWrapper {}
}
