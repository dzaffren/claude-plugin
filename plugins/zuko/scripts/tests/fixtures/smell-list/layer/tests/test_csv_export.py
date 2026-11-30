from exporters import csv_export

ROW = {"number": "INV-7", "issued": "2026-11-03", "currency": "GBP", "total": 30000, "paid": 0, "status": "issued"}


def test_write_csv_writes_a_header_then_each_row():
    text = csv_export.write_csv({"customer": "ACME-01", "month": "2026-11", "rows": [ROW]})
    assert text.splitlines() == ["number,issued,currency,total,paid,status", "INV-7,2026-11-03,GBP,30000,0,Issued"]


def test_write_csv_of_no_rows_is_the_header():
    assert csv_export.write_csv({"customer": "ACME-01", "month": "2026-11", "rows": []}).splitlines() == ["number,issued,currency,total,paid,status"]


def test_safe_cell_stops_a_cell_running_as_a_formula():
    assert csv_export.safe_cell("=SUM(A1:A9)") == "'=SUM(A1:A9)"
    assert csv_export.safe_cell("-2+3") == "'-2+3"
    assert csv_export.safe_cell("INV-7") == "INV-7"
    assert csv_export.safe_cell(-500) == -500
