import QtQuick
import QtQuick.Controls

import Theme

Item {
    id: root

    HorizontalHeaderView {
        id: horizontalHeader

        anchors.left: tableView.left
        anchors.top: parent.top
        clip: true

        syncView: tableView
        boundsMovement: Flickable.StopAtBounds
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            color: Color.primary

            implicitWidth: 1 // silence warning
            implicitHeight: headerText.implicitHeight

            topLeftRadius: column === 0 ? 5 : 0
            bottomLeftRadius: topLeftRadius
            topRightRadius: column === tableView.columns - 1 ? 5 : 0
            bottomRightRadius: topRightRadius

            clip: true

            Text {
                id: headerText

                anchors.fill: parent
                anchors.leftMargin: 5
                anchors.rightMargin: 5
                horizontalAlignment: Text.AlignHCenter

                color: Color.text
                elide: Text.ElideRight
                font.pixelSize: 20

                text: display
            }
        }
    }

    TableView {
        id: tableView

        anchors.left: parent.left
        anchors.top: horizontalHeader.bottom
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.topMargin: 5
        clip: true

        model: table
        rowSpacing: 5

        boundsMovement: Flickable.StopAtBounds
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {
            policy: tableView.contentHeight > tableView.height
                    ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
        }
        ScrollBar.horizontal: ScrollBar {
            policy: tableView.contentWidth > tableView.width
                    ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
        }

        columnWidthProvider: (column) => {
            return (width - columnSpacing * (columns - 1)) / columns
        }

        delegate: Rectangle {

            color: Color.bg_light
            clip: true

            implicitHeight: tableText.implicitHeight + tableText.anchors.margins * 2

            topLeftRadius: column === 0 ? 5 : 0
            bottomLeftRadius: topLeftRadius
            topRightRadius: column === tableView.columns - 1 ? 5 : 0
            bottomRightRadius: topRightRadius

            Rectangle {
                id: border
                visible: column !== 0
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                width: 1

                color: Color.border
            }


            Text {
                id: tableText

                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: border.right
                anchors.right: parent.right
                anchors.margins: 5

                text: display
                color: Color.text
                elide: Text.ElideRight
            }
        }
    }
}
