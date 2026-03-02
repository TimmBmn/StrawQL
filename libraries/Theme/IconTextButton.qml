import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts

import Theme

Rectangle {
    id: root

    property alias text: dialog.text
    property alias icon: image.source
    signal clicked

    radius: 5
    color: mouseHandler.containsMouse ? Color.bg_light : Color.bg
    width: container.implicitWidth
    height: container.implicitHeight
    implicitHeight: container.implicitHeight
    implicitWidth: container.implicitWidth
    border.width: 1
    border.color: Color.border

    RowLayout {
        id: container

        height: parent.height
        spacing: 5

        Image {
            id: image

            Layout.preferredWidth: 24
            Layout.preferredHeight: 24

            Layout.topMargin: parent.spacing
            Layout.bottomMargin: parent.spacing
            Layout.leftMargin: parent.spacing
        }

        Text {
            id: dialog

            Layout.topMargin: parent.spacing
            Layout.bottomMargin: parent.spacing
            Layout.rightMargin: parent.spacing

            color: Color.text
        }
    }

    MouseArea {
        id: mouseHandler
        anchors.fill: parent
        hoverEnabled: true

        onClicked: root.clicked()
    }
}
