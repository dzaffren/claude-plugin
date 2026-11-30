"""Ledger export: one customer's invoices for one month, as JSON, CSV or PDF."""
import re

from flask import Blueprint, Response, abort, request

from exporters import csv_export, pdf_export
from invoice_api import db, payments

bp = Blueprint("export", __name__)
CUSTOMER = re.compile(r"[A-Z0-9-]{1,12}")
MONTH = re.compile(r"\d{4}-(0[1-9]|1[0-2])")
EXPORTED_STATUSES = ("issued", "paid", "void")


@bp.get("/export")
def export_ledger():
    """Return one customer's invoices for one month, as JSON, CSV or PDF."""
    customer, month = read_period()
    fmt = request.args.get("format", "json")
    if fmt not in ("json", "csv", "pdf"):
        abort(400, "format must be json, csv or pdf")
    invoices = fetch_invoices(customer, month)
    paid = {payment["invoice_id"]: payment["amount"] for payment in payments.payments_for([invoice["id"] for invoice in invoices])}
    ledger = {"customer": customer, "month": month, "rows": [ledger_row(invoice, paid.get(invoice["id"], 0)) for invoice in invoices]}
    if fmt == "csv":
        return Response(csv_export.write_csv(ledger), mimetype="text/csv")
    if fmt == "pdf":
        return Response(pdf_export.render_pdf(ledger), mimetype="application/pdf")
    return ledger


def read_period():
    """Return the customer code and the month from the query string.

    Stop with 400 when the customer is not 1 to 12 capital letters, digits or
    dashes, or the month is not in the form 2026-11.
    """
    customer = request.args.get("customer", "")
    month = request.args.get("month", "")
    if not CUSTOMER.fullmatch(customer):
        abort(400, "customer must be 1 to 12 capital letters, digits or dashes")
    if not MONTH.fullmatch(month):
        abort(400, "month must look like 2026-11")
    return customer, month


def fetch_invoices(customer, month):
    """Return the customer's invoices issued in the month, oldest first.

    A draft is not on the ledger yet, so only the exported statuses come back.
    """
    return db.run(
        "SELECT id, number, issued, currency, total, status FROM invoices"
        " WHERE customer = %s AND issued >= %s::date AND issued < %s::date + interval '1 month'"
        " AND status = ANY(%s) ORDER BY issued, number",
        (customer, month + "-01", month + "-01", list(EXPORTED_STATUSES)),
    )


def ledger_row(invoice, paid):
    """Return one row of the ledger for the invoice, with the amount paid on it.

    Amounts stay in pence, in the invoice's own currency. The date is an ISO
    string, so JSON, CSV and PDF show it the same way.
    """
    return {
        "number": invoice["number"],
        "issued": invoice["issued"].isoformat(),
        "currency": invoice["currency"],
        "total": invoice["total"],
        "paid": paid,
        "status": invoice["status"],
    }


@bp.get("/export/months")
def export_months():
    """Return the months in which the customer has invoices on the ledger, newest first."""
    customer = request.args.get("customer", "")
    if not CUSTOMER.fullmatch(customer):
        abort(400, "customer must be 1 to 12 capital letters, digits or dashes")
    rows = db.run(
        "SELECT DISTINCT to_char(issued, 'YYYY-MM') AS month FROM invoices"
        " WHERE customer = %s AND status = ANY(%s) ORDER BY month DESC",
        (customer, list(EXPORTED_STATUSES)),
    )
    return {"customer": customer, "months": [row["month"] for row in rows]}
