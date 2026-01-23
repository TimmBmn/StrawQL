pragma Singleton

import QtQuick

Item {
    id: root

    property bool dark_mode: true

    readonly property color bg: Qt.hsla(0, 0, 1, 1)
}
