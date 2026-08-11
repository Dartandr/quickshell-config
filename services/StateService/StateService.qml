pragma Singleton

import QtQuick

QtObject {
    id: state

    property bool openMenu: false
    property bool bluetoothOpen: false
    property bool networkOpen: false
}
