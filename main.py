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

        self.m_data = []

    # def rowCount(self, /, parent: QModelIndex | QPersistentModelIndex = ...) -> int:
    #     return super().rowCount(parent)
    #
    # def columnCount(self, /, parent: QModelIndex | QPersistentModelIndex = ...) -> int:
    #     return super().columnCount(parent)
    #
    # def data(self, index: QModelIndex | QPersistentModelIndex, /, role: int = ...):
    #     return super().data(index, role)
    #
    # def headerData(self, section: int, orientation: Qt.Orientation, /, role: int = ...):
    #     return super().headerData(section, orientation, role)
    pass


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

    @Slot()
    def save_file(self):
        # TODO take data and save into original_file_path
        pass

    @Slot()
    def remove_file(self):
        # TODO delete original_file_path

        self.orignal_file_path = ""  # empty
        self.m_file_loaded = False
        self.file_loaded_changed.emit()
        pass

    @Slot()
    def reset_database(self):
        # TODO restore in memory database back to being like orignal_file_path
        pass

    @Slot(str)
    def do_query(self, query: str):
        # Connect to database
        # get cursor
        # execute query
        # populate tablemodel

        pass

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
