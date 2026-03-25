import QtCore
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import Theme
import Toastify

ApplicationWindow {
    id: root

    property bool showSchema: false

    width: 1024
    height: 600
    visible: true
    visibility: Window.Maximized

    title: "StrawQL"

    color: Color.bg_dark

    function doQuery(query_string) {
        showSchema = false

        var response = backend.do_query(query_string);
        toastManager.simple_toast(response["type"], response["message"]);

        query.text = backend.format_sql(query_string)
    }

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
                showSchema = false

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

                currentFolder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)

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

                currentFolder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)

                fileMode: FileDialog.OpenFile
                nameFilters: ["Database (*.db)"]

                onAccepted: {
                    showSchema = false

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
                showSchema = false

                var response = backend.remove_file();
                toastManager.simple_toast(response["type"], response["message"]);
            }
        }

        Text {
            Layout.fillWidth: true
            color: Color.text
            elide: Text.ElideLeft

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
            Layout.minimumHeight: query_buttons.implicitHeight

            color: Color.text
            wrapMode: TextEdit.Wrap
            verticalAlignment: TextEdit.AlignVCenter
            placeholderText: "Query"
            placeholderTextColor: Color.text_muted
            background: Rectangle {
                color: Color.bg
                radius: 5
            }
        }

        ColumnLayout {
            id: query_buttons

            spacing: 5
            Layout.preferredHeight: query.height
            Layout.maximumHeight: query.height
            Layout.maximumWidth: implicitWidth

            IconTextButton {
                Layout.fillHeight: true
                Layout.fillWidth: true

                text: "Abfrage senden"
                icon: `qrc:/icons/send_${Color.currentMode}.svg`

                onClicked: root.doQuery(query.text)
            }

            IconTextButton {
                Layout.fillHeight: true
                Layout.fillWidth: true

                text: "Query Formatieren"
                icon: `qrc:/icons/format_${Color.currentMode}.svg`

                onClicked: {
                    query.text = backend.format_sql(query.text)
                    toastManager.simple_toast("info", "Formatierung durchgeführt!");
                }
            }

            IconTextButton {
                Layout.fillHeight: true
                Layout.fillWidth: true

                text: `Schema ${showSchema ? "verbergen" : "anzeigen"}`
                icon: `qrc:/icons/table_${Color.currentMode}.svg`

                onClicked: {
                    showSchema = !showSchema
                    backend.refresh_table_schemas()
                }
            }
        }

        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.columnSpan: 2

            source: root.showSchema ? "TableSchema.qml" : "TableDisplay.qml"
        }

        Rectangle {
            visible: history_repeater.count !== 0
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.columnSpan: 2

            color: Color.border
        }

        Column {
            Layout.fillWidth: true
            Layout.columnSpan: 2
            spacing: 1

            Repeater {
                id: history_repeater
                model: history_model
                delegate: RowLayout {

                    anchors.left: parent.left
                    anchors.right: parent.right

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
            }
        }
    }
}
