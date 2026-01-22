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
    QTimer,
    QUrl,
    Signal,
    Slot,
)
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine


class TableModel(QAbstractTableModel):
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


class Database:
    def __init__(self, database_name: str = ":memory:") -> None:
        self.connection = sqlite3.connect(database_name)
        self.connection.row_factory = sqlite3.Row
        self.connection.execute("PRAGMA foreign_keys = 1;")

    def __del__(self):
        print("database garbage collected")
        self.connection.close()


class Backend(QObject):
    filepath_changed = Signal()

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)

        self.m_table_model = TableModel()
        self.m_filepath = ""
        self.database = Database()

    @property
    def file_loaded(self) -> bool:
        return self.m_filepath != ""

    @Slot(str, result=dict)
    def load_file(self, path: str):

        filepath = QUrl(path).toLocalFile()
        if not os.path.exists(filepath):
            return {"type": "error", "message": "Selected File does not exist"}

        original_connection = sqlite3.connect(filepath)
        original_cursor = original_connection.cursor()
        try:
            original_cursor.execute("PRAGMA integrity_check")
        except sqlite3.DatabaseError:
            return {"type": "error", "message": "Selected File wasn't a database"}

        self.database = Database()
        original_connection.backup(self.database.connection)

        self.m_filepath = filepath
        self.filepath_changed.emit()
        return {"type": "success", "message": "Database loaded"}

    @Slot(str, result=dict)
    def save_file(self, path: str):

        if self.file_loaded:
            filepath = self.m_filepath
        else:
            filepath = QUrl(path).toLocalFile()

        self.database.connection.backup(Database(filepath).connection)

        if not self.file_loaded:
            self.m_filepath = filepath
            self.filepath_changed.emit()
        return {"type": "success", "message": "Database saved"}

    @Slot(result=dict)
    def remove_file(self):
        self.m_filepath = ""
        self.filepath_changed.emit()
        return {
            "type": "success",
            "message": "Loaded file removed. Reset database to clear all data",
        }

    @Slot(result=dict)
    def reset_database(self):
        if self.file_loaded:
            self.load_file(self.m_filepath)
            return {"type": "success", "message": "Restored to loaded database"}
        else:
            self.database = Database()
            return {"type": "success", "message": "Reset Database"}

    @Slot(str, result=dict)
    def do_query(self, query: str):
        cursor = self.database.connection.cursor()

        try:
            cursor.execute(query)
            query_data = cursor.fetchall()
        except sqlite3.OperationalError as e:
            return {"type": "error", "message": f"Error: {e}"}
        finally:
            cursor.close()
            self.database.connection.rollback()
        self.database.connection.commit()

        # SELECT
        if len(query_data) != 0:
            self.m_table_model.update(
                [description[0] for description in cursor.description],
                [x for x in query_data],
            )

        message = "Success!"
        if cursor.rowcount != -1:
            message += f" Affected rows: {cursor.rowcount}"

        return {
            "type": "success",
            "message": message,
        }

    filepath = Property(str, lambda s: s.m_filepath, notify=filepath_changed)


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
