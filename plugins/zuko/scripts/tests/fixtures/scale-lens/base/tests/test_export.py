import datetime


def test_export_turns_away_a_bad_month(client, fake_db):
    assert client.get("/export?customer=ACME-01&month=2026-13").status_code == 400
    assert fake_db.calls == []


def test_export_lists_the_month_s_invoices(client, fake_db):
    fake_db.results = [[{"id": 7, "number": "INV-7", "issued": datetime.date(2026, 11, 3), "currency": "GBP", "total": 30000}]]
    body = client.get("/export?customer=ACME-01&month=2026-11").get_json()
    assert body["rows"] == [{"number": "INV-7", "issued": "2026-11-03", "currency": "GBP", "total": 30000}]
