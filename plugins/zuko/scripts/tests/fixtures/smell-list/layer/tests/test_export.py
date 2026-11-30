import datetime

INVOICE_7 = {"id": 7, "number": "INV-7", "issued": datetime.date(2026, 11, 3), "currency": "GBP", "total": 30000, "status": "paid"}
INVOICE_8 = {"id": 8, "number": "INV-8", "issued": datetime.date(2026, 11, 9), "currency": "EUR", "total": 5000, "status": "issued"}
PAYMENT_7 = {"id": "P-1042", "invoice_id": 7, "amount": 30000, "refunded": 0}
ROW_7 = {"number": "INV-7", "issued": "2026-11-03", "currency": "GBP", "total": 30000, "paid": 30000, "status": "paid"}
ROW_8 = {"number": "INV-8", "issued": "2026-11-09", "currency": "EUR", "total": 5000, "paid": 0, "status": "issued"}


def test_export_turns_away_a_bad_month(client, fake_db):
    assert client.get("/export?customer=ACME-01&month=2026-13").status_code == 400
    assert fake_db.calls == []


def test_export_turns_away_a_bad_customer(client, fake_db):
    assert client.get("/export?customer=acme&month=2026-11").status_code == 400
    assert client.get("/export?customer=ACME-01%0A&month=2026-11").status_code == 400
    assert fake_db.calls == []


def test_export_turns_away_an_unknown_format(client, fake_db):
    assert client.get("/export?customer=ACME-01&month=2026-11&format=xlsx").status_code == 400
    assert fake_db.calls == []


def test_export_lists_the_month_s_invoices_with_the_amount_paid(client, fake_db):
    fake_db.results = [[INVOICE_7, INVOICE_8], [PAYMENT_7]]
    body = client.get("/export?customer=ACME-01&month=2026-11").get_json()
    assert body == {"customer": "ACME-01", "month": "2026-11", "rows": [ROW_7, ROW_8]}
    assert fake_db.calls[0][1] == ("ACME-01", "2026-11-01", "2026-11-01", ["issued", "paid", "void"])
    assert fake_db.calls[1][1] == ([7, 8],)


def test_export_of_a_month_with_no_invoices_asks_for_no_payments(client, fake_db):
    fake_db.results = [[]]
    body = client.get("/export?customer=ACME-01&month=2026-11").get_json()
    assert body["rows"] == []
    assert len(fake_db.calls) == 1


def test_export_as_csv(client, fake_db):
    fake_db.results = [[INVOICE_7, INVOICE_8], [PAYMENT_7]]
    response = client.get("/export?customer=ACME-01&month=2026-11&format=csv")
    assert response.mimetype == "text/csv"
    assert response.get_data(as_text=True).splitlines() == [
        "number,issued,currency,total,paid,status",
        "INV-7,2026-11-03,GBP,30000,30000,Paid",
        "INV-8,2026-11-09,EUR,5000,0,Issued",
    ]


def test_export_as_pdf(client, fake_db):
    fake_db.results = [[INVOICE_7, INVOICE_8], [PAYMENT_7]]
    response = client.get("/export?customer=ACME-01&month=2026-11&format=pdf")
    assert response.mimetype == "application/pdf"
    assert response.data.startswith(b"%PDF-1.4")
    assert b"(INV-7         2026-11-03  GBP          30000     30000  PAID) Tj" in response.data


def test_months_lists_the_months_with_invoices(client, fake_db):
    fake_db.results = [[{"month": "2026-11"}, {"month": "2026-10"}]]
    body = client.get("/export/months?customer=ACME-01").get_json()
    assert body == {"customer": "ACME-01", "months": ["2026-11", "2026-10"]}
    assert fake_db.calls[0][1] == ("ACME-01", ["issued", "paid", "void"])


def test_months_turns_away_a_bad_customer(client, fake_db):
    assert client.get("/export/months?customer=").status_code == 400
    assert fake_db.calls == []
