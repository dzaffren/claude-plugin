"""The ledger as a PDF of plain text pages, written without a PDF library.

Every amount is in pence. Each page is A4 and holds LINES_PER_PAGE lines.
"""
LINES_PER_PAGE = 50
STATUS_TEXT = {"draft": "DRAFT", "issued": "ISSUED", "paid": "PAID", "void": "VOID"}


def escape(text):
    """Escape the backslashes and brackets that would end a PDF string early."""
    return text.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)")


def page_stream(lines):
    """Return the content stream that prints the lines down one A4 page, in 10 point Courier.

    A character that Latin-1 does not have prints as a question mark.
    """
    parts = ["BT", "/F1 10 Tf", "14 TL", "50 800 Td"]
    for line in lines:
        parts.append(f"({escape(line)}) Tj T*")
    parts.append("ET")
    return "\n".join(parts).encode("latin-1", "replace")


def build_pdf(streams):
    """Return a PDF file with one page for each content stream, in order."""
    count = len(streams)
    kids = " ".join(f"{4 + 2 * n} 0 R" for n in range(count))
    objects = [b"<< /Type /Catalog /Pages 2 0 R >>"]
    objects.append(f"<< /Type /Pages /Kids [{kids}] /Count {count} >>".encode())
    objects.append(b"<< /Type /Font /Subtype /Type1 /BaseFont /Courier >>")
    for n, stream in enumerate(streams):
        page = f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents {5 + 2 * n} 0 R"
        objects.append(page.encode() + b" /Resources << /Font << /F1 3 0 R >> >> >>")
        objects.append(b"<< /Length %d >>\nstream\n" % len(stream) + stream + b"\nendstream")
    out = bytearray(b"%PDF-1.4\n")
    offsets = []
    for number, body in enumerate(objects, start=1):
        offsets.append(len(out))
        out += b"%d 0 obj\n" % number + body + b"\nendobj\n"
    xref = len(out)
    out += b"xref\n0 %d\n0000000000 65535 f \n" % (len(objects) + 1)
    out += b"".join(b"%010d 00000 n \n" % offset for offset in offsets)
    out += b"trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % (len(objects) + 1, xref)
    return bytes(out)


def render_pdf(ledger):
    """Return the ledger as a PDF: a title, a header, then one line for each invoice."""
    lines = [f"Ledger for {ledger['customer']}, {ledger['month']}", "", "Number        Issued      Currency     Total      Paid  Status"]
    for row in ledger["rows"]:
        lines.append(f"{row['number']:<12}  {row['issued']}  {row['currency']:<8} {row['total']:>9} {row['paid']:>9}  {STATUS_TEXT[row['status']]}")
    pages = [lines[start:start + LINES_PER_PAGE] for start in range(0, len(lines), LINES_PER_PAGE)]
    return build_pdf([page_stream(page) for page in pages])
