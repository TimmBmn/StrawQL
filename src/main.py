import os
import sqlite3
import sys
from pathlib import Path

from PySide6.QtCore import (
    Property,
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
import sql_formatter.core as sql_formatter

import resources_qrc


class Database:
    def __init__(self, database_name: str = ":memory:") -> None:
        self.connection = sqlite3.connect(database_name)
        self.connection.execute("PRAGMA foreign_keys = 1;")

    def __del__(self):
        self.connection.close()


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

        column_num = len(data[0]) - 1 if len(data) != 0 else 0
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
    filepath_changed = Signal()
    table_schemas_changed = Signal()

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)

        self.database: Database = Database()
        self.m_table_model: TableModel = TableModel()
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
        return sql_formatter.format_sql(query) if query != "" else ""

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
        cursor = self.database.connection.cursor()

        if query is None or query == "":
            return {"type": "error", "message": "Leere Abfrage"}

        try:
            cursor.execute(query)
            query_data = cursor.fetchall()
        except (sqlite3.OperationalError, sqlite3.IntegrityError) as e:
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

    QFontDatabase.addApplicationFont(":/fonts/JetBrainMono/Medium.ttf")
    app.setFont(QFont("JetBrains Mono"))

    backend = Backend()
    engine = QQmlApplicationEngine()

    engine.rootContext().setContextProperty("backend", backend)
    engine.rootContext().setContextProperty("table", backend.m_table_model)

    engine.addImportPath(CURRENT_DIRECTORY / "../libraries")
    engine.load(QUrl.fromLocalFile(CURRENT_DIRECTORY / "main.qml"))
    if not engine.rootObjects():
        sys.exit(-1)
    exit_code = app.exec()
    del engine
    sys.exit(exit_code)
