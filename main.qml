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
                    backend.save_file("")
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


    Rectangle {
        id: mainWindow
        color: "red"

        anchors.top: topRow.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 5

        // columns: 2
        // columnSpacing: 5



    }
}
