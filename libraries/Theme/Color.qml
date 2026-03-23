pragma Singleton

import QtQuick

Item {
    id: root

    property bool dark: true
    readonly property string currentMode: dark ? "dark" : "light"
    function toggle() {
        dark = !dark
    }

    readonly property color bg_dark: dark ? Qt.hsla(0, 0, 0.05, 1) : Qt.hsla(0, 0, 0.90, 1)
    readonly property color bg: dark ? Qt.hsla(0, 0, 0.15, 1) : Qt.hsla(0, 0, 0.95, 1)
    readonly property color bg_light: dark ? Qt.hsla(0, 0, 0.20, 1) : Qt.hsla(0, 0, 1, 1)

    readonly property color text: dark ? Qt.hsla(0, 0, 0.95, 1) : Qt.hsla(0, 0, 0.05, 1)
    readonly property color text_muted: dark ? Qt.hsla(0, 0, 0.70, 1) : Qt.hsla(0, 0, 0.30, 1)

    readonly property color border: dark ? Qt.hsla(0, 0, 0.30, 1) : Qt.hsla(0, 0, 0.70, 1)

    readonly property color primary: dark ? "#43b377" : "#62d98a"
}
