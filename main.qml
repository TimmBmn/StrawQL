import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

ApplicationWindow {
    id: root

    width: 1024
    height: 600
    visible: true

    color: "gray"


    GridLayout {
        anchors.fill: parent
        anchors.margins: 10

        property int top_bar_height: 50
        property int side_bar_width: 150

        columns: 2
        columnSpacing: 10
        rowSpacing: 10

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
                filedialog.open()
            }

            FileDialog {
                id: filedialog

                // fileMode: FileDialog.SaveFile

                onAccepted: {
                    backend.load_file(selectedFile);
                }
            }
        }

        TableView {
            Layout.fillWidth: true
            Layout.fillHeight: true

            model: backend.fortnite
            columnSpacing: 5
            rowSpacing: 5

            delegate: Rectangle {
                color: "red"

            }
        }

        Column {
            Layout.fillHeight: true
            Layout.preferredWidth: parent.side_bar_width

            spacing: 5

            Button {
                text: "Datenbank Laden"
            }

            Button {
                text: "Datenbank Zurücksetzen"
            }

            Button {
                text: "Datenbank Exportieren"
            }


        }
    }
}
