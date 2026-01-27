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

    color: Color.bg_dark

    Toastify {
        id: toast_manager

        function simple_toast(type, message) {
            toast_manager.createMessage(message, {
                type: type,
                position: Qt.BottomRightCorner,
                theme: Color.dark ? "Dark" : "Light",
                closeOnClick: true,
                autoClose: 5000,
                hideProgressBar: false
            });
        }
    }

    Row {
        id: topbar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right

        Button {
            text: "Speichern"

            onClicked: {
                if (backend.filepath == "") {
                    save_dialog.open()
                } else {
                    backend.save_file("")
                }
            }

            FileDialog {
                id: save_dialog

                fileMode: FileDialog.SaveFile
                defaultSuffix: ".db"

                onAccepted: {
                    var response = backend.save_file(selectedFile);
                    toast_manager.simple_toast(response["type"], response["message"]);
                }
            }
        }
        TButton {
            icon: "qrc:/icons/load_dark.svg"
            text: "test"
        }
        // Button {
        //     text: "Zurücksetzen"
        //
        //     onClicked: {
        //         var response = backend.reset_database();
        //         toast_manager.simple_toast(response["type"], response["message"]);
        //     }
        // }
        Button {
            visible: backend.filepath == ""
            text: "Laden"

            onClicked: load_dialog.open()

            FileDialog {
                id: load_dialog

                fileMode: FileDialog.OpenFile
                nameFilters: ["Database (*.db)"]

                onAccepted: {
                    var response = backend.load_file(selectedFile);
                    toast_manager.simple_toast(response["type"], response["message"]);
                }
            }
        }

        Button {
            visible: backend.filepath != ""

            text: "Entladen"

            onClicked: {
                var response = backend.remove_file();
                toast_manager.simple_toast(response["type"], response["message"]);
            }
        }

        Text {
            visible: backend.filepath != ""

            text: backend.filepath
        }
    }

    GridLayout {
        property int top_bar_height: 50
        property int side_bar_width: 150

        anchors.top: topbar.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 10

        columns: 2
        columnSpacing: 10

        TextArea {
            id: query
            Layout.fillWidth: true
            Layout.preferredHeight: parent.top_bar_height
        }

        Button {
            Layout.preferredWidth: parent.side_bar_width
            Layout.preferredHeight: parent.top_bar_height

            text:"Send Query"

            onClicked: {
                var response = backend.do_query(query.text);
                toast_manager.simple_toast(response["type"], response["message"]);
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.columnSpan: 2

            HorizontalHeaderView {
                id: horizontal_header
                anchors.left: table_view.left
                anchors.top: parent.top
                syncView: table_view
                clip: true

                delegate: Text {
                    text: display
                }
            }

            TableView {
                id: table_view

                // Layout.fillWidth: true
                // Layout.fillHeight: true
                // Layout.columnSpan: 2

                anchors.left: parent.left
                anchors.top: horizontal_header.bottom
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                clip: true

                model: table
                columnSpacing: 5
                rowSpacing: 5

                delegate: Text {
                    width: 100
                    height: 100
                    text: display
                }
            }
        }
    }
}
