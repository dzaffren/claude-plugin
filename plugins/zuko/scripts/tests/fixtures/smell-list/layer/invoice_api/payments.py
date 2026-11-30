"""Payments against invoices, and refunds of them. Every amount is in pence."""
from invoice_api import db

# One statement: the UPDATE locks the payment row and checks what is left on
# it, so two refunds at the same moment cannot both pass. The INSERT runs only
# when the UPDATE changed the row.
REFUND = """
WITH payment AS (
    UPDATE payments SET refunded = refunded + %(amount)s
    WHERE invoice_id = %(invoice_id)s AND refunded + %(amount)s <= amount
    RETURNING id
)
INSERT INTO refunds (payment_id, amount) SELECT id, %(amount)s FROM payment RETURNING id
"""


def payments_for(invoice_ids):
    """Return the payments of the invoices, with one query for all of them.

    Each payment has its id, its invoice_id, the amount paid and the amount
    refunded. An invoice with no payment has no entry.
    """
    if not invoice_ids:
        return []
    return db.run(
        "SELECT id, invoice_id, amount, refunded FROM payments WHERE invoice_id = ANY(%s) ORDER BY id",
        (list(invoice_ids),),
    )


def record_payment(payment_id, invoice_id, amount):
    """Add the invoice's one payment, of amount pence.

    Raise ValueError for an amount of 0 or less, or when the invoice has a payment or the id is taken."""
    if type(amount) is not int or amount <= 0:
        raise ValueError("a payment is a whole number of pence, more than zero")
    added = db.run(
        "INSERT INTO payments (id, invoice_id, amount) VALUES (%s, %s, %s) ON CONFLICT DO NOTHING",
        (payment_id, invoice_id, amount),
    )
    if added != 1:
        raise ValueError(f"invoice {invoice_id} already has a payment, or {payment_id} is taken")


def refund_invoice(invoice_id, amount):
    """Refund amount pence of the invoice's payment, and return the refund's id.

    Raise ValueError for an amount of 0 or less, or more than is left to refund."""
    if type(amount) is not int or amount <= 0:
        raise ValueError("a refund is a whole number of pence, more than zero")
    refunds = db.run(REFUND, {"invoice_id": invoice_id, "amount": amount})
    if not refunds:
        raise ValueError(f"the payment of invoice {invoice_id} has less than {amount} pence left to refund")
    return refunds[0]["id"]


def move_payment(payment_id, invoice_id):
    """Move a payment that was put against the wrong invoice to the right one.

    Only a payment with no refund can move, and only to an invoice with no
    payment. Raise ValueError when the payment cannot move.
    """
    moved = db.run(
        "UPDATE payments SET invoice_id = %s WHERE id = %s AND refunded = 0"
        " AND NOT EXISTS (SELECT 1 FROM payments WHERE invoice_id = %s)",
        (invoice_id, payment_id, invoice_id),
    )
    if moved != 1:
        raise ValueError(f"{payment_id} does not exist, has a refund, or invoice {invoice_id} already has a payment")
