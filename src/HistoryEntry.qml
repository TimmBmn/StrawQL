import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Theme

RowLayout {
    TransparentIconButton {
        icon: `qrc:/icons/delete_${Color.currentMode}.svg`
        onClicked: history_model.remove(index)
    }

    TransparentIconButton {
        icon: `qrc:/icons/send_${Color.currentMode}.svg`
        onClicked: root.doQuery(display)
    }

    TransparentIconButton {
        icon: `qrc:/icons/copy_${Color.currentMode}.svg`
        onClicked: {
            history_model.copy_to_clipboard(index)
            toastManager.simple_toast("info", "Text in die Zwischenablage kopiert!");
        }
    }

    Text {
        Layout.fillWidth: true

        text: display
        color: Color.text
        elide: Text.ElideRight
    }
}

