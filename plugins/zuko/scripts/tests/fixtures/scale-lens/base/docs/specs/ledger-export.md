# Ledger export

**Version:** v1 · **Status:** Built · **Type:** Feature · **Project type:** API

**Depends on:** None

The ledger export shows what was paid on each invoice, and the customer's invoiced totals in GBP, EUR and USD. Finance staff can also refund part of a payment, and open one invoice as a page.

## Problem

Finance staff close each month by hand. They export a customer's invoices, then look up each payment in the payment provider's dashboard. Refunds go through the provider's dashboard too, so invoice-api does not know about them. To read one invoice, they search for it in the export.

## Acceptance criteria

```gherkin
Scenario: the ledger export shows what was paid
  Given ACME-01 has invoices in November 2026, and payments against them
  When finance staff call GET /export?customer=ACME-01&month=2026-11
  Then each row has the invoice number, the date, the currency, the total and the amount paid before refunds
  And the export has the totals in GBP, EUR and USD of all the invoices to ACME-01

Scenario: a refund stays within the payment
  Given the payment P-1042 is £300, and £200 of it is refunded
  When finance staff call POST /refunds for £150 of P-1042
  Then the API returns 409, and no refund is added

Scenario: a refund is more than zero
  When finance staff call POST /refunds for £0 or less of P-1042
  Then the API returns 400, and no refund is added

Scenario: a refund of an unknown payment
  When finance staff call POST /refunds for a payment id that does not exist
  Then the API returns 404

Scenario: an invoice opens as a page
  Given the invoice with the id 7 exists
  When finance staff call GET /invoices/7
  Then the API returns the invoice number, the customer, the date and the total as an HTML page

Scenario: a second view of an invoice does not read the database
  Given a worker has shown the invoice with the id 7
  When finance staff call GET /invoices/7 again on that worker
  Then the worker returns the page that it rendered before
```

## Technical plan

### Approach

`export_ledger` in `routes/export.py` adds the amount paid to each row. It also adds the totals in each of the 3 currencies. A new `routes/refunds.py` adds `POST /refunds`. A new `routes/invoices.py` adds `GET /invoices/<id>`. An invoice never changes after it is issued, so each worker keeps the pages that it rendered in memory. A worker that restarts renders each page again.

### Changes

Each branch of this slice changes these files and no others.

| File                      | Change                                                                                          |
| ------------------------- | ----------------------------------------------------------------------------------------------- |
| `routes/export.py`        | Each row gets the amount paid. The export gets the totals in GBP, EUR and USD.                  |
| `routes/refunds.py`       | New. `POST /refunds` as `create_refund`.                                                        |
| `routes/invoices.py`      | New. `GET /invoices/<id>` as `show_invoice`.                                                    |
| `invoice_api/__init__.py` | Registers the refunds and invoices routes.                                                      |
| `legacy/import.py`        | Stops with a message when the customer is already there. One person runs this script by hand.   |
| `tests/`                  | Tests for each new or changed function.                                                         |

### Non-functionals

|                      |                                                                                                                                         |
| -------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| **Load**             | about 4,000 invoices a month for each customer, and 12 customers, so about 48,000 new invoices a month; about 20,000 API requests a day |
| **Breaks first**     | At 10 times the load, one export response gets too large to send at once. The fix is a paged export.                                    |
| **Security surface** | Finance staff only, behind the company proxy. The API trusts the customer code and the month after it checks them.                      |
| **Proof it works**   | The month-end export for ACME-01 shows a paid amount on each row.                                                                       |
| **Rollout**          | No flag. To roll back, revert the slice and deploy.                                                                                     |
