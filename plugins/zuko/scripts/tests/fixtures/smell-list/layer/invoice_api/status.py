"""The statuses an invoice moves through. A new invoice is a draft."""
from invoice_api import db

STATUSES = ("draft", "issued", "paid", "void")
MOVES = {
    "draft": ("issued", "void"),
    "issued": ("paid", "void"),
    "paid": (),
    "void": (),
}


def can_move(current, new):
    """Return True when an invoice in the current status can move to the new one."""
    return new in MOVES.get(current, ())


def set_status(invoice_id, new):
    """Move the invoice to the new status.

    Raise ValueError for a status that does not exist, and LookupError when the
    invoice does not exist or its status cannot move to the new one.
    """
    if new not in STATUSES:
        raise ValueError(f"{new} is not one of {', '.join(STATUSES)}")
    allowed_from = [current for current in STATUSES if can_move(current, new)]
    moved = db.run("UPDATE invoices SET status = %s WHERE id = %s AND status = ANY(%s)", (new, invoice_id, allowed_from))
    if moved != 1:
        raise LookupError(f"invoice {invoice_id} does not exist, or cannot move to {new}")
