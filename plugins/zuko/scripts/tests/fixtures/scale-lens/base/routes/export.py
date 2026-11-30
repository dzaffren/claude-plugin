"""Ledger export: one customer's invoices for one month."""
import re

from flask import Blueprint, abort, request

from invoice_api import db

bp = Blueprint("export", __name__)
CUSTOMER = re.compile(r"^[A-Z0-9-]{1,12}$")
MONTH = re.compile(r"^\d{4}-(0[1-9]|1[0-2])$")


@bp.get("/export")
def export_ledger():
    customer, month = request.args.get("customer", ""), request.args.get("month", "")
    if not CUSTOMER.match(customer) or not MONTH.match(month):
        abort(400)
    invoices = db.run("SELECT * FROM invoices WHERE customer = %s AND date_trunc('month', issued) = %s::date", (customer, month + "-01"))
    rows = []
    for invoice in invoices:
        row = {"number": invoice["number"], "issued": invoice["issued"].isoformat(), "currency": invoice["currency"], "total": invoice["total"]}
        rows.append(row)
    return {"customer": customer, "month": month, "rows": rows}
