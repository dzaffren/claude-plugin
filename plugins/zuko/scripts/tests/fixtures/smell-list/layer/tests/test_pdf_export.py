from exporters import pdf_export

ROW = {"number": "INV-7", "issued": "2026-11-03", "currency": "GBP", "total": 30000, "paid": 0, "status": "issued"}


def test_escape_keeps_the_string_open():
    assert pdf_export.escape("a (b) \\ c") == "a \\(b\\) \\\\ c"


def test_page_stream_prints_each_line():
    stream = pdf_export.page_stream(["one", "Café €5"])
    assert stream.startswith(b"BT\n/F1 10 Tf")
    assert b"(one) Tj T*" in stream
    assert b"(Caf\xe9 ?5) Tj T*" in stream


def test_build_pdf_has_a_page_for_each_stream():
    pdf = pdf_export.build_pdf([b"BT ET", b"BT ET"])
    assert pdf.startswith(b"%PDF-1.4\n")
    assert pdf.endswith(b"%%EOF\n")
    assert b"/Count 2" in pdf
    assert pdf.count(b"/Type /Page ") == 2


def test_build_pdf_xref_points_at_each_object():
    pdf = pdf_export.build_pdf([b"BT ET"])
    xref = int(pdf.split(b"startxref\n")[1].split(b"\n")[0])
    offsets = pdf[xref:].split(b"\n")[3:8]
    for number, entry in enumerate(offsets, start=1):
        assert pdf[int(entry[:10]):].startswith(b"%d 0 obj" % number)


def test_render_pdf_puts_50_lines_on_each_page():
    ledger = {"customer": "ACME-01", "month": "2026-11", "rows": [ROW] * 120}
    pdf = pdf_export.render_pdf(ledger)
    assert b"/Count 3" in pdf
    assert b"(Ledger for ACME-01, 2026-11) Tj T*" in pdf
    assert pdf.count(b"(INV-7 ") == 120
