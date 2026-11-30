# Exporter totals

**Version:** v1 · **Status:** Built · **Type:** Enhancement · **Project type:** API

**Depends on:** ledger-export

Before the exporters get their totals, a refund that is too large says how much is left on the payment. A refund of an invoice with no payment says that there is no payment.

## Problem

Finance staff check the ledger against each refund at month end. When a refund is too large, `refund_invoice` fails, but the message does not say how much is left. Finance staff then look up the payment by hand. A refund of an invoice with no payment fails with the same message, so they cannot tell the two cases apart.

## Acceptance criteria

```gherkin
Scenario: a refund that is too large says how much is left
  Given the payment of the invoice with the id 7 has 10000 pence left to refund
  When refund_invoice(7, 15000) runs
  Then it raises ValueError, and the message says that 10000 pence is left
  And no refund is added

Scenario: a refund of an invoice with no payment
  Given the invoice with the id 7 has no payment
  When refund_invoice(7, 15000) runs
  Then it raises LookupError, and the message says that invoice 7 has no payment
```

## Technical plan

### Approach

`refund_invoice` in `invoice_api/payments.py` keeps its one refund statement. When that statement refunds nothing, a second query reads what is left on the invoice's payment. No row means no payment, and the function raises LookupError. Otherwise it raises ValueError with the amount left. The second query only reads, so it adds no race.

### Changes

Each branch of this slice changes these files and no others.

| File                      | Change                                                                 |
| ------------------------- | ---------------------------------------------------------------------- |
| `invoice_api/payments.py` | `refund_invoice` says how much is left, or that there is no payment.  |
| `tests/test_payments.py`  | A test for each of the two messages.                                   |

### Non-functionals

|                      |                                                                                                                                |
| -------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| **Load**             | about 300 invoices a month for each customer, and 12 customers, so about 3,600 new invoices a month; about 200 refunds a month |
| **Breaks first**     | Nothing here grows with the data. A failed refund makes one more query, on one row.                                            |
| **Security surface** | Finance staff only, behind the company proxy. No new input.                                                                    |
| **Proof it works**   | The next refund that is too large shows the amount left in the message.                                                        |
| **Rollout**          | No flag. To roll back, revert the slice and deploy.                                                                            |
