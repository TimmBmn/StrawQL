import os
import re
import sqlite3
import sys
from pathlib import Path

import sqlparse
from PySide6.QtCore import (
    Property,
    QAbstractListModel,
    QAbstractTableModel,
    QModelIndex,
    QObject,
    QPersistentModelIndex,
    Qt,
    QUrl,
    Signal,
    Slot,
)
from PySide6.QtGui import QFont, QFontDatabase, QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine

import resources_qrc


def internal_format_sql(query: str):
    return sqlparse.format(query, reindent=True, keyword_case="upper")


class Database:
    def __init__(self, database_name: str = ":memory:") -> None:
        self.connection = sqlite3.connect(database_name)
        self.connection.execute("PRAGMA foreign_keys = 1;")

    def __del__(self):
        self.connection.close()


class HistoryModel(QAbstractListModel):
    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)

        self.MAX_NUMBER_OF_ENTRIES: int = 3
        self.m_data: list[str] = []

    def data(
        self,
        index: QModelIndex | QPersistentModelIndex,
        role: int = Qt.ItemDataRole.DisplayRole,
    ):
        return self.m_data[index.row()]

    def rowCount(
        self, parent: QModelIndex | QPersistentModelIndex = QModelIndex()
    ) -> int:
        return len(self.m_data)

    def append(self, data: str):
        data = data.replace("\n", " ")
        data = re.sub(" +", " ", data)

        self.beginResetModel()

        if data in self.m_data:
            self.m_data.remove(data)

        self.m_data.insert(0, data)
        while len(self.m_data) > self.MAX_NUMBER_OF_ENTRIES:
            self.m_data.pop()

        self.endResetModel()

    @Slot(int)
    def remove(self, index: int):
        self.beginResetModel()
        self.m_data.pop(index)
        self.endResetModel()

    @Slot(int)
    def copy_to_clipboard(self, index: int):
        QGuiApplication.clipboard().setText(internal_format_sql(self.m_data[index]))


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
        data = self.m_data[index.row()][index.column()]
        return data if data is not None else ""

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

    def rowCount(
        self, parent: QModelIndex | QPersistentModelIndex = QModelIndex()
    ) -> int:
        return len(self.m_data)

    def columnCount(
        self, parent: QModelIndex | QPersistentModelIndex = QModelIndex()
    ) -> int:
        return len(self.m_header_data)


class Backend(QObject):
    filepath_changed = Signal()
    table_schemas_changed = Signal()

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)

        self.database: Database = Database()
        self.m_table_model: TableModel = TableModel()
        self.m_history_model: HistoryModel = HistoryModel()
        self.m_filepath: str = ""
        self.m_table_schemas: str = ""

    @property
    def file_loaded(self) -> bool:
        return self.m_filepath != ""

    def internal_load_file(self, filepath) -> bool:
        original_database = Database(filepath)
        original_cursor = original_database.connection.cursor()
        try:
            original_cursor.execute("PRAGMA integrity_check")
        except sqlite3.DatabaseError:
            return False
        finally:
            original_cursor.close()

        self.database = Database()
        original_database.connection.backup(self.database.connection)

        self.m_filepath = filepath
        self.filepath_changed.emit()
        return True

    @Slot(str, result=str)
    def format_sql(self, query: str):
        return internal_format_sql(query)

    @Slot(QUrl, result=dict)
    def load_file(self, path: QUrl):

        filepath = path.toLocalFile()
        if not os.path.exists(filepath):
            return {"type": "error", "message": "Angewählte Datei exestiert nicht"}

        return (
            {"type": "success", "message": "Datenbank geladen"}
            if self.internal_load_file(filepath)
            else {"type": "error", "message": "Datenbank konnte nicht geladen werden"}
        )

    @Slot(str, result=dict)
    def save_file(self, path: str):

        if self.file_loaded:
            filepath = self.m_filepath
        else:
            filepath = QUrl(path).toLocalFile()

        save_database = Database(filepath)
        self.database.connection.backup(save_database.connection)

        if not self.file_loaded:
            self.m_filepath = filepath
            self.filepath_changed.emit()
        return {"type": "success", "message": "Datenbank gespeichert"}

    @Slot(result=dict)
    def remove_file(self):
        self.m_filepath = ""
        self.filepath_changed.emit()
        return {
            "type": "success",
            "message": "Geladene Datei entfernt.\nTipp: Datenbank zurücksetzen um alle alten Daten zu löschen",
        }

    @Slot(result=dict)
    def reset_database(self):
        if self.file_loaded:
            return (
                {"type": "success", "message": "Datenbank zur geladenen zurückgesetzt"}
                if self.internal_load_file(self.m_filepath)
                else {
                    "type": "error",
                    "message": "Fehler beim zurücksetzen zur geladenen Datenbank. Geladene Datenbank konnte nicht geladen werden",
                }
            )
        else:
            self.database = Database()
            return {"type": "success", "message": "Datenbank zurückgesetzt"}

    @Slot(str, result=dict)
    def do_query(self, query: str):
        # remove the currently shown table
        self.m_table_model.update([], [])

        cursor = self.database.connection.cursor()

        if query == "":
            return {"type": "error", "message": "Leere Abfrage"}

        try:
            cursor.execute(query)
            query_data = cursor.fetchall()
        except Exception as e:
            self.database.connection.rollback()
            return {"type": "error", "message": f"Error: {e}"}
        finally:
            cursor.close()
        self.database.connection.commit()

        message = "Erfolg!"
        data = [x for x in query_data]
        header_data = (
            []
            if cursor.description is None
            else [description[0] for description in cursor.description]
        )
        self.m_table_model.update(header_data, data)
        self.m_history_model.append(query)

        if cursor.rowcount != -1:
            message += f" Veränderte Zeilen: {cursor.rowcount}"

        return {
            "type": "success",
            "message": message,
        }

    @Slot()
    def refresh_table_schemas(self):
        cursor = self.database.connection.cursor()
        cursor.execute("SELECT name FROM sqlite_master WHERE type='table';")
        tables = cursor.fetchall()

        output = ""

        for table in tables:
            table_name = table[0]
            output += f"Table: {table_name}\n"
            cursor.execute(f"PRAGMA table_info('{table_name}');")
            columns = cursor.fetchall()
            for column in columns:
                output += f" - Spalte: {column[1]} (Typ: {column[2]})\n"

            output += "\n"

        self.m_table_schemas = output
        self.table_schemas_changed.emit()

    filepath = Property(str, lambda s: s.m_filepath, notify=filepath_changed)
    table_schemas = Property(
        str, lambda s: s.m_table_schemas, notify=table_schemas_changed
    )


if __name__ == "__main__":
    CURRENT_DIRECTORY: Path = Path(__file__).parent

    app = QGuiApplication()
    app.setWindowIcon(QIcon(":/icons/favicon.ico"))

    QFontDatabase.addApplicationFont(":/fonts/Cousine/CousineNerdFontMono-Regular.ttf")
    app.setFont(QFont("Cousine Nerd Font Mono"))

    backend = Backend()
    engine = QQmlApplicationEngine()

    engine.rootContext().setContextProperty("backend", backend)
    engine.rootContext().setContextProperty("table_model", backend.m_table_model)
    engine.rootContext().setContextProperty("history_model", backend.m_history_model)

    engine.addImportPath(CURRENT_DIRECTORY / "../libraries")
    engine.load(QUrl.fromLocalFile(CURRENT_DIRECTORY / "main.qml"))
    if not engine.rootObjects():
        sys.exit(-1)
    exit_code = app.exec()
    del engine
    sys.exit(exit_code)
