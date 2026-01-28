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


    GridLayout {
        id: mainWindow

        anchors.top: topRow.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 5

        columns: 2
        columnSpacing: 5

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
                    color: Color.secondary

                    implicitHeight: asdf.implicitHeight
                    implicitWidth: asdf.implicitWidth

                    clip: true

                    Text {
                        id: asdf
                        text: display
                        color: Color.text
                    }
                }
            }

            TableView {
                id: tableView

                anchors.left: parent.left
                anchors.top: horizontalHeader.bottom
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                clip: true

                model: table
                columnSpacing: 0
                rowSpacing: 5

                boundsMovement: Flickable.StopAtBounds
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {
                    policy: tableView.contentHeight > tableView.height
                            ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff

                    onPositionChanged: tableView.wichtig()
                }
                ScrollBar.horizontal: ScrollBar {
                    policy: tableView.contentWidth > tableView.width
                            ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                }


                property list<var> currentColumnWidths: []
                function recalculateColumnWidths() {

                    let columnData = [];
                    for (let i = 0; i < columns; i++) {
                        // not yet finished loading all colums -> return
                        if (!tableView.isColumnLoaded(i) || !horizontalHeader.isColumnLoaded(i)) {
                            return
                        }
                        columnData.push({
                            "column": i,
                            "toWide": false,
                            "width": Math.max(horizontalHeader.implicitColumnWidth(i), tableView.implicitColumnWidth(i))
                        });
                    }


                    let finish = false;
                    let remainingWidth = width - (tableView.columnSpacing * (columns - 1));
                    let columnsToCheck = columns;

                    while (!finish) {
                        finish = true;
                        let perColumnWidth = remainingWidth / columnsToCheck;

                        for (let i = 0; i < columnData.length; i++) {

                            // skip already checked columns
                            if (columnData[i].toWide) {
                                continue;
                            }

                            if (perColumnWidth < columnData[i].width) {
                                columnData[i].toWide = true;
                                remainingWidth -= columnData[i].width;
                                columnsToCheck--;
                                finish = false;
                            }
                        }
                    }

                    let newColumnWidths = [];
                    let perColumnWidth = remainingWidth / columnsToCheck;
                    for (let i = 0; i < columnData.length; i++) {
                        newColumnWidths.push({
                            "autoSize": !columnData[i].toWide,
                            "width": columnData[i].toWide ? columnData[i].width : perColumnWidth
                        });
                    }

                    for (let i = 0; i < currentColumnWidths.length; i++) {
                        if (currentColumnWidths[i].autoSize) {
                            currentColumnWidths[i] = newColumnWidths[i];

                        } else {
                            if (currentColumnWidths[i].width < newColumnWidths[i].width) {
                                currentColumnWidths[i] = newColumnWidths[i];
                            }
                        }
                    }

                    layoutChanged();
                }

                function wichtig() {
                    for (let i = 0; i < columns; i++) {
                        let newColumnMaxWidth = Math.max(horizontalHeader.implicitColumnWidth(i), tableView.implicitColumnWidth(i));

                        // not initilazed
                        if (currentColumnWidths.length == 0) {
                            currentColumnWidths = new Array(columns).fill({"autoSize": true, "width": 1});
                        }

                        if (newColumnMaxWidth > currentColumnWidths[i].width) { // new size
                            recalculateColumnWidths();
                            break;
                        }
                    }
                }

                columnWidthProvider: (column) => {
                    tableView.wichtig();

                    return currentColumnWidths[column].width
                }

                property size dimensions: Qt.size(width, height)
                onDimensionsChanged: {
                    tableView.recalculateColumnWidths()
                    // console.log("Dimension changed")
                }


                delegate: Rectangle {

                    color: Color.primary
                    implicitWidth: temp.implicitWidth
                    implicitHeight: temp.implicitHeight

                    Text {
                        id: temp

                        text: display
                        color: Color.text
                    }


                }
            }
        }
    }
}



                // columnWidthProvider: function(asdf){
                //     console.log("---")
                //
                //     // {
                //     //     "columnsToCheck": 1 // every column which isn't know to be to wide
                //     //     "remainingWidth": width - 22.338 // total with minus each to wide column
                //     //     "columns": [
                //     //         {
                //     //             "column": 1
                //     //             "implicitWidth": 18.338,
                //     //             "toWide": false
                //     //         },
                //     //         {
                //     //             "column": 2
                //     //             "implicitWidth": 22.338,
                //     //             "toWide": true
                //     //         },
                //     //     ]
                //     // }
                //
                //     let columnData = {
                //         "columnsToCheck": columns,
                //         "remainingWidth": width,
                //         "columns": []
                //
                //     };
                //     for (let i = 0; i < columns; i++) {
                //         let x = implicitColumnWidth(i);
                //
                //         // if a column is not loaded then return really small value
                //         // to be able to get all implicitWidths
                //         // if (x == -1) {
                //         //     return 1
                //         // }
                //
                //         columnData.columns.push({
                //             "column": i,
                //             "implicitWidth": x,
                //             "toWide": false
                //         });
                //     }
                //
                //     console.log(JSON.stringify(columnData))
                //
                //     let finish = false;
                //     while (!finish) {
                //
                //         finish = true;
                //
                //         let maxColumnSize = columnData.remainingWidth / columnData.columnsToCheck;
                //
                //         for (let i = 0; i < columnData.columns.length; i++) {
                //             let currentColumn = columnData.columns[i];
                //             if (currentColumn.toWide) {
                //                 continue;
                //             }
                //
                //             if (currentColumn.implicitWidth > maxColumnSize) {
                //                 columnData.columns[i].toWide = true;
                //                 columnData.remainingWidth - currentColumn.implicitWidth;
                //                 columnData.columnsToCheck--;
                //                 finish = false;
                //             }
                //         }
                //     }
                //
                //
                //     console.log("---")
                //     if (columnData.columns[asdf].toWide) {
                //         console.log("fort")
                //         return columnData.columns[asdf].implicitWidth
                //     } else {
                //         console.log("hi")
                //
                //         return columnData.remainingWidth / columnData.columnsToCheck
                //     }
                //
                // }
