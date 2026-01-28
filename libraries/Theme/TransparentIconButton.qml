import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts

import Theme

Rectangle {
    id: root

    property alias icon: image.source
    signal clicked

    radius: 5
    color: mouseHandler.containsMouse ? Color.bg_light : "transparent"
    width: image.implicitWidth
    height: image.implicitHeight


    Image {
        anchors.fill:parent
        anchors.margins: 2

        sourceSize.width: 24
        sourceSize.height: 24

        id: image
    }

    MouseArea {
        id: mouseHandler
        anchors.fill: parent
        hoverEnabled: true

        onClicked: root.clicked()
    }
}
