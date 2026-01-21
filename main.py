import os
import sqlite3
import sys
from pathlib import Path

from PySide6.QtCore import (
    Property,
    QAbstractTableModel,
    QDir,
    QFile,
    QModelIndex,
    QObject,
    QPersistentModelIndex,
    Qt,
    QUrl,
    Signal,
    Slot,
)
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine


class TableModel(QAbstractTableModel):
    # TODO

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)

        self.m_data: list[list] = []
        self.m_header_data: list[str] = []

    def data(
        self,
        index: QModelIndex | QPersistentModelIndex,
        role: int = Qt.ItemDataRole.DisplayRole,
    ):
        return self.m_data[index.row()][index.column()]

    def headerData(
        self,
        section: int,
        orientation: Qt.Orientation,
        role: int = Qt.ItemDataRole.DisplayRole,
    ):
        if orientation == Qt.Orientation.Horizontal:
            return self.m_header_data[section]
        else:
            return "not implemented"

    def update(self, header_data, data):

        self.beginResetModel()

        self.m_data = data
        self.m_header_data = header_data

        self.endResetModel()

        column_num = len(data[0]) - 1 if len(data) != 0 else 0
        top_left = self.createIndex(0, 0)
        bottom_right = self.createIndex(len(data), column_num)

        self.dataChanged.emit(top_left, bottom_right)
        self.headerDataChanged.emit(Qt.Orientation.Horizontal, 0, column_num)

    def rowCount(
        self, parent: QModelIndex | QPersistentModelIndex = QModelIndex()
    ) -> int:
        return len(self.m_data)

    def columnCount(
        self, parent: QModelIndex | QPersistentModelIndex = QModelIndex()
    ) -> int:
        return len(self.m_data[0]) if len(self.m_data) != 0 else 0


class Backend(QObject):

    file_loaded_changed = Signal()
    info_text_changed = Signal()

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)

        # Qt variables
        self.m_file_loaded = False
        self.m_info_text = ""
        self.m_table_model = TableModel()

        # Database variables
        self.orignal_file_path = ""
        self.connection = sqlite3.connect(":memory:")
        self.connection.execute("PRAGMA foreign_keys = 1;")

    @Slot(str)
    def load_file(self, path: str):

        file_path = QUrl(path).toLocalFile()
        if not os.path.exists(file_path):
            self.m_info_text = "Selected File does not exist"
            self.info_text_changed.emit()
            return

        original_connection = sqlite3.connect(file_path)
        original_cursor = original_connection.cursor()
        try:
            original_cursor.execute("PRAGMA integrity_check")
        except sqlite3.DatabaseError:
            self.m_info_text = "Selected File wasn't a database"
            self.info_text_changed.emit()
            return

        original_connection.backup(self.connection)

        self.orignal_file_path = file_path
        self.m_file_loaded = True
        self.file_loaded_changed.emit()

    @Slot(str)
    def save_file(self, path: str):

        if self.m_file_loaded:
            file_path = self.orignal_file_path
        else:
            temp_mach_mich_nach_test_weg = QDir(path)
            print(temp_mach_mich_nach_test_weg.absolutePath())
            if not temp_mach_mich_nach_test_weg.exists():
                self.m_info_text = "Selected directory does not exist"
                self.info_text_changed.emit()
                return

            file_path = QUrl(path).toLocalFile()

        original_connection = sqlite3.connect(file_path)
        self.connection.backup(original_connection)

        if not self.m_file_loaded:
            self.orignal_file_path = file_path
            self.file_loaded = True
            self.file_loaded_changed.emit()

    @Slot()
    def remove_file(self):
        self.orignal_file_path = ""
        self.m_file_loaded = False
        self.file_loaded_changed.emit()

    @Slot()
    def reset_database(self):
        if self.m_file_loaded:
            self.load_file(self.orignal_file_path)
        else:
            self.connection.close()
            self.connection = sqlite3.connect(":memory:")
            self.connection.execute("PRAGMA foreign_keys = 1;")

    @Slot(str)
    def do_query(self, query: str):
        cursor = self.connection.cursor()

        # TODO error handling and showing
        try:
            cursor.execute(query)
            query_data = cursor.fetchall()
        except sqlite3.OperationalError as e:
            print(e)
            self.m_info_text = f"Error: {e}"
            self.info_text_changed.emit()
            return

        # UPDATE INSERT DELETE etc.
        if len(query_data) == 0:
            self.m_info_text = "Success"
            if cursor.rowcount != 0:
                self.m_info_text += f" affected rows: {cursor.rowcount}"

            self.info_text_changed.emit()
        # SELECT
        else:
            self.m_table_model.update(
                [description[0] for description in cursor.description],
                [x for x in query_data],
            )

    file_loaded = Property(bool, lambda s: s.m_file_loaded, notify=file_loaded_changed)
    info_text = Property(str, lambda s: s.m_info_text, notify=info_text_changed)


if __name__ == "__main__":
    app = QGuiApplication()

    backend = Backend()
    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty("backend", backend)
    engine.rootContext().setContextProperty("table", backend.m_table_model)

    qml_file = Path(__file__).parent / "main.qml"
    engine.load(QUrl.fromLocalFile(qml_file))
    if not engine.rootObjects():
        sys.exit(-1)
    exit_code = app.exec()
    del engine
    sys.exit(exit_code)
