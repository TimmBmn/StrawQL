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
    readonly property color bg: dark ? Qt.hsla(0, 0, 0.10, 1) : Qt.hsla(0, 0, 0.95, 1)
    readonly property color bg_light: dark ? Qt.hsla(0, 0, 0.15, 1) : Qt.hsla(0, 0, 1, 1)

    readonly property color text: dark ? Qt.hsla(0, 0, 0.95, 1) : Qt.hsla(0, 0, 0.05, 1)
    readonly property color text_muted: dark ? Qt.hsla(0, 0, 0.70, 1) : Qt.hsla(0, 0, 0.30, 1)

    readonly property color border: dark ? Qt.hsla(0, 0, 0.30, 1) : Qt.hsla(0, 0, 0.70, 1)

    readonly property color primary: dark ? Qt.hsla(320, 0.50, 0.73, 1) : Qt.hsla(318, 0.38, 0.30, 1)
    readonly property color secondary: dark ? Qt.hsla(149, 0.41, 0.62, 1) : Qt.hsla(160, 1, 0.13, 1)


    // dark
    // --danger: hsl(9 26% 64%);
    // --warning: hsl(52 19% 57%);
    // --success: hsl(146 17% 59%);
    // --info: hsl(217 28% 65%);
    // light
    // --danger: hsl(9 21% 41%);
    // --warning: hsl(52 23% 34%);
    // --success: hsl(147 19% 36%);
    // --info: hsl(217 22% 41%);
}
