"""The ledger as CSV, for the finance team's spreadsheet. Every amount is in pence."""
import csv
import io

COLUMNS = ("number", "issued", "currency", "total", "paid", "status")
STATUS_LABELS = {"draft": "Draft", "issued": "Issued", "paid": "Paid", "void": "Void"}


def write_csv(ledger):
    """Return the ledger's rows as CSV text, with a header line."""
    out = io.StringIO()
    writer = csv.writer(out)
    writer.writerow(COLUMNS)
    writer.writerows(csv_values(row) for row in ledger["rows"])
    return out.getvalue()


def csv_values(row):
    """Return the row's values in COLUMNS order, with the status as its label.

    Each value goes through safe_cell, so no cell runs as a formula.
    """
    values = []
    for column in COLUMNS:
        value = STATUS_LABELS[row["status"]] if column == "status" else row[column]
        values.append(safe_cell(value))
    return values


def safe_cell(value):
    """Return the value with a quote in front when a spreadsheet would read it as a formula.

    Numbers stay as they are, so a total below zero is still a number.
    """
    if isinstance(value, str) and value[:1] in ("=", "+", "-", "@", "\t", "\r"):
        return "'" + value
    return value
