import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import Theme
import Toastify

ApplicationWindow {
    id: root

    width: 1024
    height: 600
    visible: true

    title: "StrawQL"

    color: Color.bg_dark

    Toastify {
        id: toastManager

        function simple_toast(type, message) {
            toastManager.createMessage(message, {
                type: type,
                position: Qt.BottomRightCorner,
                theme: Color.dark ? "Dark" : "Light",
                closeOnClick: true,
                autoClose: 5000,
                hideProgressBar: false
            });
        }
    }

    RowLayout {
        id: topRow

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 5

        uniformCellSizes: false
        clip: true

        IconTextButton {
            text: "Datenbank zurücksetzen"
            icon: `qrc:/icons/reset_${Color.currentMode}.svg`

            onClicked: {
                var response = backend.reset_database();
                toastManager.simple_toast(response["type"], response["message"]);
            }
        }

        IconTextButton {
            text: "Datenbank speichern"
            icon: `qrc:/icons/save_${Color.currentMode}.svg`

            onClicked: {
                if (backend.filepath == "") {
                    saveDialog.open()
                } else {
                    var response = backend.save_file("");
                    toastManager.simple_toast(response["type"], response["message"]);
                }

            }

            FileDialog {
                id: saveDialog

                fileMode: FileDialog.SaveFile
                defaultSuffix: ".db"

                onAccepted: {
                    var response = backend.save_file(selectedFile);
                    toastManager.simple_toast(response["type"], response["message"]);
                }
            }
        }

        IconTextButton {
            visible: backend.filepath === ""

            text: "Datenbank laden"
            icon: `qrc:/icons/load_${Color.currentMode}.svg`

            onClicked: loadDialog.open()

            FileDialog {
                id: loadDialog

                fileMode: FileDialog.OpenFile
                nameFilters: ["Database (*.db)"]

                onAccepted: {
                    var response = backend.load_file(selectedFile);
                    toastManager.simple_toast(response["type"], response["message"]);
                }
            }
        }

        IconTextButton {
            visible: backend.filepath !== ""

            text: "Datenbank entladen"
            icon: `qrc:/icons/load_${Color.currentMode}.svg`

            onClicked: {
                var response = backend.remove_file();
                toastManager.simple_toast(response["type"], response["message"]);
            }
        }

        Text {
            Layout.fillWidth: true
            color: Color.text
            elide: Text.ElideRight

            text: backend.filepath !== "" ? "Geladene Datenkbank: " + backend.filepath : ""
        }

        TransparentIconButton {
            icon: `qrc:/icons/mode_${Color.currentMode}.svg`

            onClicked: Color.toggle()
        }
    }


    GridLayout {
        id: mainWindow

        anchors.top: topRow.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 5

        columns: 2
        columnSpacing: 5
        rowSpacing: 10

        TextArea {
            id: query

            Layout.fillWidth: true
            Layout.maximumHeight: implicitHeight * 2

            tabStopDistance: 30

            color: Color.text
            placeholderText: "Query"
            placeholderTextColor: Color.text_muted
            background: Rectangle {
                color: Color.bg
                radius: 5

            }
        }

        IconTextButton {
            Layout.preferredHeight: query.height

            text: "Send Query"
            icon: `qrc:/icons/send_${Color.currentMode}.svg`

            onClicked: {
                var response = backend.do_query(query.text);
                toastManager.simple_toast(response["type"], response["message"]);
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.columnSpan: 2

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

                    implicitHeight: headerText.implicitHeight

                    topLeftRadius: column === 0 ? 5 : 0
                    bottomLeftRadius: topLeftRadius
                    topRightRadius: column === tableView.columns - 1 ? 5 : 0
                    bottomRightRadius: topRightRadius

                    clip: true

                    Text {
                        id: headerText

                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter

                        color: Color.text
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

                property size dimensions: Qt.size(width, height)
                onDimensionsChanged: {
                    // console.log("Dimension changed")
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
    }
}
