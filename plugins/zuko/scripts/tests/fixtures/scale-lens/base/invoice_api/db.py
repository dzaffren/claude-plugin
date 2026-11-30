"""Every query goes through run(), which passes values as parameters."""
import psycopg
from psycopg.rows import dict_row

from .settings import DATABASE_URL

DatabaseError = psycopg.Error


def run(sql, params=()):
    """Return the rows as dicts, or the row count when the statement returns no rows."""
    with psycopg.connect(DATABASE_URL, row_factory=dict_row) as conn, conn.cursor() as cursor:
        cursor.execute(sql, params)
        return cursor.fetchall() if cursor.description else cursor.rowcount
