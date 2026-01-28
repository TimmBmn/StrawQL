import QtQuick
import QtQuick.Controls

import Theme

Flickable {
    id: root

    clip: true
    boundsMovement: Flickable.StopAtBounds
    boundsBehavior: Flickable.StopAtBounds

    contentWidth: dialog.implicitWidth
    contentHeight: dialog.implicitHeight

    ScrollBar.vertical: ScrollBar {
        policy: root.contentHeight > root.height
                ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
    }

    Text {
        id: dialog
        color: Color.text
        text: backend.table_schemas
    }
}
